extends Node3D
## Talbot Horizonin korjausminipeli (scripts/horizon_korjaus_game.gd, #104): kuvat jokaisesta vaiheesta (alku, kesken,
## virhe, valmis ja loppu "moottori käy") sekä logiikka: botti pelaa läpi ja finished(true) tulee, kolme virhettä
## aloittaa vaiheen alusta, Esc antaa finished(false) ja aloitus = 2 alkaa hihnasta.
## Ajo: tools/testit/aja.sh tscn tools/testit/horizon_korjaus_kuvat.tscn

const Game := preload("res://scripts/horizon_korjaus_game.gd")

var out := "user://horizon_korjaus"
var _fin: Array = []  # finished-signaalin arvot
var _done_stages: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.32, 0.28)  # tallin hämärä
	add_child(env)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("HORIZON_KUVAT kuva " + out + "/" + name + ".png")


func _new(start := 0) -> Node:
	var g := Game.new()
	g.aloitus = start
	_fin.clear()
	_done_stages.clear()
	g.finished.connect(func(ok: bool) -> void: _fin.append(ok))
	g.vaihe_valmis.connect(func(n: int) -> void: _done_stages.append(n))
	add_child(g)
	for i in 4:
		await get_tree().process_frame
	return g


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Odottaa, kunnes ehto on tosi (enintään max_s sekuntia); palauttaa, toteutuiko.
func _until(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > max_s:
			return false
	return true


func _vika(s: String) -> void:
	print("TESTI VIKA " + s)


func _run() -> void:
	await get_tree().process_frame
	# 1) Botti pelaa koko korjauksen läpi.
	var g: Node = await _new(0)
	await _shot("a_alku")
	g.bot = true
	await _until(func() -> bool: return g._akku >= 2, 6.0)
	await _shot("a_kesken_kengat_irti")
	await _until(func() -> bool: return g._drag != "", 4.0)
	await _wait(0.12)
	await _shot("a_kesken_raahaus")
	if not await _until(func() -> bool: return _done_stages.has(0), 12.0):
		_vika("akkuvaihe ei valmistunut botilla (akku %d)" % g._akku)
	await _wait(0.3)
	await _shot("a_valmis")
	await _until(func() -> bool: return g.vaihe == 1, 3.0)
	await _wait(0.2)
	await _shot("b_alku")
	await _until(func() -> bool: return g.edistys() >= 2 and g._drag_tower >= 0, 8.0)
	await _wait(0.1)
	await _shot("b_kesken")
	if not await _until(func() -> bool: return _done_stages.has(1), 12.0):
		_vika("johtovaihe ei valmistunut botilla")
	await _wait(0.3)
	await _shot("b_valmis")
	await _until(func() -> bool: return g.vaihe == 2, 3.0)
	await _until(func() -> bool: return g._holding, 4.0)
	await _wait(0.25)
	await _shot("c_kesken")
	if not await _until(func() -> bool: return _done_stages.has(2), 12.0):
		_vika("hihnavaihe ei valmistunut botilla")
	await _wait(0.2)
	await _shot("c_valmis")
	await _until(func() -> bool: return g.vaihe == 3, 3.0)
	await _wait(0.6)
	await _shot("loppu_kay")
	if not await _until(func() -> bool: return not _fin.is_empty(), 8.0):
		_vika("finished ei tullut botin läpipeluun jälkeen")
	elif _fin[0] != true:
		_vika("botin läpipelu antoi finished(false)")
	else:
		print("HORIZON_KUVAT botti läpi, vaiheet ", _done_stages)
	if _done_stages != [0, 1, 2]:
		_vika("vaihe_valmis-signaalit %s (odotettu [0, 1, 2])" % str(_done_stages))
	await _wait(0.3)
	# 2) Kolme virhettä aloittaa vaiheen alusta (akku), ensin vähän edistystä botilla.
	g = await _new(0)
	g.bot = true
	await _until(func() -> bool: return g.edistys() >= 2, 6.0)
	g.bot = false
	await _wait(0.3)
	var before: int = g.edistys()
	g.testi_virhe()
	await _wait(0.08)
	await _shot("a_virhe")
	g.testi_virhe()
	if g.virheet != 2 or g.edistys() != before:
		_vika("kaksi virhettä: virheet %d, edistys %d -> %d (ei saa nollautua)" % [g.virheet, before, g.edistys()])
	g.testi_virhe()
	await _wait(0.3)
	await _shot("a_kolme_virhetta")
	await _wait(1.3)
	if g.vaihe != 0 or g.virheet != 0 or g.edistys() != 0:
		_vika("kolmas virhe ei aloittanut vaihetta alusta: vaihe %d virheet %d edistys %d (ennen %d)" % [g.vaihe, g.virheet,
			g.edistys(), before])
	else:
		print("HORIZON_KUVAT kolme virhettä: akkuvaihe alusta (edistys %d -> 0)" % before)
	# 3) Esc keskeyttää: finished(false).
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	for i in 3:
		await get_tree().process_frame
	await _wait(0.2)
	if _fin != [false]:
		_vika("Esc ei antanut finished(false): %s" % str(_fin))
	else:
		print("HORIZON_KUVAT Esc -> finished(false)")
	# 4) Johtovaihe: virhe ja kolme virhettä (aloitus = 1).
	g = await _new(1)
	if g.vaihe != 1:
		_vika("aloitus = 1 alkoi vaiheesta %d" % g.vaihe)
	g.bot = true
	await _until(func() -> bool: return g.edistys() >= 1, 6.0)
	g.bot = false
	await _wait(0.2)
	g.testi_virhe()
	await _wait(0.25)
	await _shot("b_virhe")
	g.testi_virhe()
	g.testi_virhe()
	await _wait(1.6)
	if g.vaihe != 1 or g.virheet != 0 or g.edistys() != 0:
		_vika("johtovaihe ei alkanut alusta kolmesta virheestä: vaihe %d virheet %d edistys %d" % [g.vaihe, g.virheet, g.edistys()])
	g.queue_free()
	await _wait(0.2)
	# 5) aloitus = 2 alkaa hihnasta; virhe; botti läpi.
	g = await _new(2)
	await _wait(0.3)
	await _shot("c_alku")
	if g.vaihe != 2:
		_vika("aloitus = 2 alkoi vaiheesta %d" % g.vaihe)
	g.testi_virhe()
	await _wait(0.1)
	await _shot("c_virhe")
	if g.virheet != 1:
		_vika("hihnan virhe ei kirjautunut (%d)" % g.virheet)
	g.bot = true
	if not await _until(func() -> bool: return not _fin.is_empty(), 10.0):
		_vika("aloitus = 2: finished ei tullut")
	elif _fin != [true] or _done_stages != [2]:
		_vika("aloitus = 2: finished %s, vaiheet %s" % [str(_fin), str(_done_stages)])
	else:
		print("HORIZON_KUVAT aloitus 2 -> hihna -> finished(true)")
	await _wait(0.2)
	get_tree().quit()
