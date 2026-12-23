extends Node3D
## 2D-peleistä 3D-lavastuksiksi muutetut minipelit (minilavastus.gd) ilman koko peliä: kuva jokaisesta vaiheesta ja tarkistus,
## että pelin kulku toimii (otteet osuvat, karhu osuu etsimeen, uinti etenee, maali syntyy).
## Lisäksi 2D-pelit, joiden tausta on piirretty uudelleen (vessa ja huussi, pajatso, hedelmäpeli): kuva jokaisesta. Rahapelien voitto:
## jokainen markka asettuu kourun kasaan ja rahat täsmäävät. Tiski: puhdas astia välähtää ja siirtyy kaappiin.
## Ajo: tools/testit/aja.sh tscn tools/testit/minipelit_3d.tscn [--peli=rotko,karhu,uinti,rantapallo,rakaleima,wc,pajatso,hedelma,tiski]

const Pelit := {
	"rotko": preload("res://scripts/rotko_game.gd"), "karhu": preload("res://scripts/karhu_game.gd"),
	"uinti": preload("res://scripts/uinti_game.gd"), "rantapallo": preload("res://scripts/rantapallo_game.gd"),
	"rakaleima": preload("res://scripts/rakaleima_game.gd"), "wc": preload("res://scripts/wc_game.gd"),
	"pajatso": preload("res://scripts/pajatso_game.gd"), "hedelma": preload("res://scripts/hedelmapeli_game.gd"),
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


func _rotko() -> void:
	await _kuva("rotko_0_alku")
	for i in range(1, g._holds.size()):
		var at: Vector2 = g._screen(g._holds[i].p)
		_ok(at.x > 0 and at.x < 1280 and at.y > 0 and at.y < 720, "rotko: ote %d ei ruudulla (%s)" % [i, at])
		g._grab(at)
		if g._fall_t > 0.0:  # satunnainen lipsahdus: jatka samasta kohdasta
			g._fall_t = 0.0
			g._cur = i
		_ok(g._cur == i, "rotko: ote %d ei tarttunut" % i)
		await _wait(0.1)
		if i in [1, 3, 7]:
			await _kuva("rotko_1_ote%d_tartu" % i)
		await _wait(0.6)
		if i in [1, 2, 3, 4, 5, 9]:
			await _kuva("rotko_2_ote%d" % i)
		if i == 8:
			g._fall("Testi.")
			await _wait(0.35)
			await _kuva("rotko_3_putoaa")
			await _wait(1.0)
			g._cur = i
			await _wait(1.0)
	await _wait(1.0)
	await _kuva("rotko_4_huipulla")


func _karhu() -> void:
	g._mouse = Vector2(560, 380)
	for b: Array in [[-1, 0.5, 860.0, 0.0], [1, 1.0, 330.0, 0.0]]:
		g._spawn()
		g._bears[-1].merge({"vx": b[0] * 45.0, "size": b[1], "x": b[2], "stand": 0.0}, true)
	g._next_bear = 99.0
	await _wait(1.0)
	await _kuva("karhu_0_kavelee")
	g._bears[0].stand = 30.0
	g._bears[1].stand = 30.0
	await _wait(1.6)
	for i in 6:
		var b: Dictionary = g._bears[i % 2]
		var c: Vector2 = g._keskus(b)
		var kohta: Vector2 = c if i != 2 else Vector2(640, 250)
		g._mouse = kohta
		g._aim = kohta
		var n: Node3D = g._solmut.filter(func(s: Array) -> bool: return is_same(s[0], b))[0][1]
		var ruudulla: Vector2 = g._lava.ruutu(n.global_position + Vector3(0, 1.6, 0))
		_ok(ruudulla.distance_to(c) < 45.0, "karhu: 3D-karhu %s, pisteytys %s" % [ruudulla, c])
		if i == 0:
			await _kuva("karhu_1_pystyssa")
		g._shoot()
		_ok((g._last > 50) == (i != 2), "karhu: kuva %d sai %d pistettä" % [i, g._last])
		if i < 3:
			await _wait(0.6)
			await _kuva("karhu_2_vedos%d" % i)
		await _wait(1.5)
	await _wait(1.0)
	await _kuva("karhu_3_loppu")


func _uinti() -> void:
	await _wait(0.3)
	await _kuva("uinti_0_laituri")
	g._meter = 0.62
	g._jump()
	await _wait(0.3)
	await _kuva("uinti_1_hyppy")
	await _wait(0.35)
	await _kuva("uinti_2_veteen")
	var side := "L"
	var kuvattu := 0
	for i in 400:
		if g._phase == "done":
			break
		g._pull(side)
		side = "R" if side == "L" else "L"
		await _wait(0.17)
		if kuvattu < 3 and g._x[0] > [12.0, 50.0, 93.0][kuvattu]:
			await _kuva("uinti_3_matka%d" % kuvattu)
			kuvattu += 1
	_ok(g._phase == "done" and g._place > 0, "uinti: ei maalissa (%s, %s)" % [g._phase, g._x])
	await _wait(1.2)
	await _kuva("uinti_4_maali")


func _rantapallo() -> void:
	await _wait(1.6)
	await _kuva("rantapallo_0_alku")
	g._pl.x = 520.0
	g._ball = Vector2(575, 560)
	g._bv = Vector2.ZERO
	g._pl.kick = 0.24
	g._pl.kicked = false
	await _wait(0.12)
	await _kuva("rantapallo_1_potku")
	await _wait(0.5)
	await _kuva("rantapallo_2_lento")
	g._pl.vy = -640.0
	g._pl.y -= 5.0
	await _wait(0.3)
	await _kuva("rantapallo_3_hyppy")
	var ennen: int = g._score[0]
	g._phase = "play"
	g._ball = Vector2(1180, 540)
	g._bv = Vector2(700, 0)
	g._ai.x = 800.0
	await _wait(0.5)
	_ok(g._score[0] == ennen + 1, "rantapallo: maali ei syntynyt %s" % [g._score])
	await _kuva("rantapallo_4_maali")
	g._score = [3, 1]
	await _wait(2.0)
	_ok(g._phase == "over", "rantapallo: ottelu ei päättynyt (%s)" % g._phase)
	await _kuva("rantapallo_5_voitto")
	g.queue_free()
	await _wait(0.1)
	g = Pelit.rantapallo.new()
	g.juhannus = true
	add_child(g)
	await _wait(2.2)
	await _kuva("rantapallo_6_juhannus")


func _rakaleima() -> void:
	g._raw = Vector2(960, 520)
	g._gaze = "away"
	g._gaze_t = 9.0
	await _wait(0.8)
	await _kuva("rakaleima_0_alku")
	g._gaze = "look"
	await _wait(0.6)
	await _kuva("rakaleima_1_katsoo")
	g._gaze = "away"
	g._gaze_t = 9.0
	g._raw = g._stamp_c()
	g.kostuta()
	await _wait(0.3)
	await _kuva("rakaleima_2_ylla")
	g._lmb = true
	await _wait(1.4)
	await _kuva("rakaleima_3_painaa")
	g._lmb = false
	g._release()
	_ok(g._phase == "peili", "rakaleima: kopio ei tarttunut (q %.2f)" % g._q)
	await _wait(0.6)
	await _kuva("rakaleima_4_peili")
	g._flip_marker = 0.5
	g.flip()
	await _wait(0.5)
	await _kuva("rakaleima_5_kaantaa")
	await _wait(1.0)
	await _kuva("rakaleima_6_oikein")


func _wc() -> void:
	await _wait(0.5)
	await _kuva("wc_0_ykkonen")
	for k: Array in [["kakkonen", true], ["ykkonen", false], ["kakkonen", false]]:
		g.queue_free()
		await _wait(0.1)
		g = Pelit.wc.new()
		g.mode = k[0]
		g.flush = k[1]
		add_child(g)
		await _wait(0.6)
		if k[0] == "kakkonen":
			g._pushes = 3
			g._phase = "paper"
			g._sheets = 4
			await _wait(0.2)
		await _kuva("wc_%s_%s" % ["koti" if k[1] else "huussi", k[0]])


func _pajatso() -> void:
	await _wait(0.4)
	await _kuva("pajatso_0")
	g.tubes[1] = 15
	g._pending[1] = 12
	await _voitto("pajatso", 12, g._collect)


func _hedelma() -> void:
	await _wait(0.4)
	await _kuva("hedelma_0")
	g._win = 24.0
	g._phase = "win"
	await _voitto("hedelma", 24, g._collect)


## Voitto kouruun: kolikot putoavat, kasassa on yhtä monta kuin kourussa ja rahat kasvoivat saman verran.
func _voitto(nimi: String, n: int, maksa: Callable) -> void:
	var rahaa: float = g.money
	var kourussa: int = g._tray
	maksa.call()
	await _wait(0.7)
	await _kuva(nimi + "_voitto_putoaa")
	await _wait(n * 0.08 + 2.5)
	await _kuva(nimi + "_voitto_kasa")
	_ok(g._tray - kourussa == n and g._kasa._lepo.size() == g._tray, "%s: kourussa %d, kasassa %d, voitto %d" % [nimi, g._tray, g._kasa._lepo.size(), n])
	_ok(is_equal_approx(g.money - rahaa, n), "%s: rahat kasvoivat %.2f, voitto %d" % [nimi, g.money - rahaa, n])


func _tiski() -> void:
	g.drunk = 0.0
	var n: int = g.dishes_left
	_ok(n > 0, "tiski: ei astioita")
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
	await _wait(0.2)
	await _kuva("tiski_2_nousee")
	await _wait(0.45)
	await _kuva("tiski_3_kaapissa")
	await _wait(1.2)
	_ok(g.washed + g.broken == 1 and g.dishes_left == n - 1, "tiski: pesty %d, rikki %d, jäljellä %d / %d" % [g.washed, g.broken, g.dishes_left, n])


func _ok(ehto: bool, selitys: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA %s" % selitys)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
