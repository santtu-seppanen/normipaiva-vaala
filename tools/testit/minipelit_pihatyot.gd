extends Node3D
## Pihatöiden minipelit (halonhakkuu, sahaus, rännit, ampiaispesä) ilman koko mökkiä: kuva itse osumista ja huteista, joita
## mokkihommat-kohtaus ei näytä (se kuvaa vain alkutilanteen). Tarkistaa, että osumat etenevät; kuvista näkyvät lastut, puru ja lehdet.
## Ajo: tools/testit/aja.sh tscn tools/testit/minipelit_pihatyot.tscn [--peli=halko,saha,ranni,ampiaiset]

const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const ChopGame := preload("res://scripts/chop_game.gd")
const SawGame := preload("res://scripts/saw_game.gd")
const RanniGame := preload("res://scripts/ranni_game.gd")
const AmpiaisGame := preload("res://scripts/ampiais_game.gd")
const Puupinta := preload("res://scripts/puupinta.gd")

var out := "user://minipelit_pihatyot"
var vikoja := 0
var g: Node3D
var isanta: Node3D


class Isanta extends Node3D:
	var hahmo: Node3D
	var kupla: Label3D
	var wasp_nest: Node3D

	func h(_x: float, _z: float) -> float:
		return 0.0

	func watcher_node(_who: String) -> Node3D:
		return hahmo

	func watcher_bubble(_who: String) -> Label3D:
		return kupla

	func watcher_say(_who: String, _text: String, _s: float) -> void:
		pass


func _ready() -> void:
	var pelit := ["halko", "saha", "ranni", "ampiaiset"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			pelit = Array(a.trim_prefix("--peli=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	_ymparisto()
	for p: String in pelit:
		isanta = Isanta.new()
		add_child(isanta)
		isanta.hahmo = Looks.make(isanta, Looks.player())
		isanta.kupla = Label3D.new()
		isanta.add_child(isanta.kupla)
		await call("_" + p)
		if is_instance_valid(g):
			g._quit()
		isanta.queue_free()
		await _frames(3)
	print("PIHATYOT %d vikaa" % vikoja)
	get_tree().quit()


func _halko() -> void:
	var kanto := B.mesh(isanta, B.cyl(ChopGame.BLOCK_R, ChopGame.BLOCK_R, ChopGame.BLOCK_TOP, 24), Vector3(0, ChopGame.BLOCK_TOP / 2.0, 0), Color.WHITE)
	kanto.material_override = Puupinta.manty(ChopGame.BLOCK_R)
	g = ChopGame.new()
	g.polkyt = 3
	await _aloita({"santtu": Vector3(1.75, 0, 2.2)}, ChopGame.LINES)
	for isku in ["taysi", "kiinni", "ohi"]:
		_katso(ChopGame.PILE + Vector3(0, 0.18, 0))
		await _frames(3)
		g._action()
		_ok(g._phase == "hold", "%s: pölkky ei noussut (%s)" % [isku, g._phase])
		if not g._flat_down:
			g._alt_action()
		_katso(Vector3(0, ChopGame.BLOCK_TOP, 0))
		await _wait(0.6)
		g._action()
		await _wait(0.3)
		var top: Vector3 = g._log_pos + Vector3(0, ChopGame.LOG_L, 0)
		if isku == "taysi":
			await _kuva("halko_0_pystyssa")
		_katso(top + Vector3({"taysi": 0.0, "kiinni": ChopGame.CLEAN_R + 0.012, "ohi": 0.3}[isku], 0, 0))
		await _frames(3)
		g.huojunta = 0.0
		await _frames(2)
		var ennen: int = g.halot_made
		g._resolve_hit()
		if isku == "taysi":
			_ok(g.halot_made > ennen, "täysi isku ei halkaissut")
		await _wait(0.12)
		await _kuva("halko_1_" + isku)
		await _wait(1.4)
		if g._standing != null:
			g._standing.queue_free()
			g._standing = null
			g._phase = "pick"
			g._cracks = 0
			g._refresh_pile()
	await _kuva("halko_2_halot")


func _saha() -> void:
	g = SawGame.new()
	await _aloita({"santtu": Vector3(1.6, 0, 1.2)}, SawGame.LINES)
	var z: float = g._end_z - 0.36
	_katso(Vector3(0, g._top(), z))
	await _frames(4)
	g.huojunta = 0.0
	await _frames(3)
	g._action()
	_ok(g._phase == "saw", "sahaus ei alkanut (%s)" % g._phase)
	var t := 0.0
	while g._phase == "saw" and t < 25.0:
		var d := get_process_delta_time()
		t += d
		g._tilt_hand = 0.0
		g._stroke(sin(t * 7.0) * 1.7 * d)
		await get_tree().process_frame
		if t > 2.0 and t - d <= 2.0:
			await _kuva("saha_1_sahaus")
	_ok(g.polkyt_made == 1, "tukki ei katkennut (syvyys %.3f)" % g._depth)
	await _wait(0.12)
	await _kuva("saha_2_katkesi")


func _ranni() -> void:
	B.mesh(isanta, B.boxm(Vector3(9, 2.6, 0.2)), Vector3(0, 1.3, 1.25), Color(0.55, 0.16, 0.12))
	g = RanniGame.new()
	g.state = RanniGame.new_state(0.0, 2.78)
	await _aloita({"santtu": Vector3(1.5, 0, -1.4)}, RanniGame.LINES)
	for laji in ["lehti", "sammal"]:
		for t: Dictionary in g.state[g._sec]:
			if (t.kind == "lehti") == (laji == "lehti") and t.hp > 0 and (t.pos as Vector3).distance_to(g.eye) < RanniGame.REACH:
				while t.hp > 0:
					_katso(t.pos)
					g.huojunta = 0.0
					g._bal = 0.0
					g._bal_v = 0.0
					await _frames(3)
					g._brush_t = -1.0
					var ennen: int = t.hp
					g._action()
					_ok(t.hp < ennen, "%s ei irronnut" % laji)
					if t.hp == ennen:
						return
				await _wait(0.13)
				await _kuva("ranni_" + laji)
				await _wait(0.6)
				break


func _ampiaiset() -> void:
	B.mesh(isanta, B.boxm(Vector3(6, 0.1, 5)), Vector3(0, 2.2, 1.5), Color(0.3, 0.2, 0.13))
	# Pesä samoin mitoin kuin mokki.gd:ssä.
	isanta.wasp_nest = Node3D.new()
	isanta.add_child(isanta.wasp_nest)
	Mokki.make_wasp_nest(isanta.wasp_nest)
	g = AmpiaisGame.new()
	isanta.wasp_nest.position = Vector3(0.1, 2.0, 1.4)
	g.nest_local = isanta.wasp_nest.position
	await _aloita({"santtu": Vector3(-2.6, 0, -1.6)}, AmpiaisGame.LINES)
	await _kuva("ampiaiset_0_pesa")
	g._dose = AmpiaisGame.PESA_DOSE * 0.45
	g._anger = 0.6
	g._spray.emitting = true
	await _wait(0.1)
	await _kuva("ampiaiset_1_suihku")
	g._sting()
	await _wait(0.12)
	await _kuva("ampiaiset_2_pisto")
	await _wait(0.9)
	g._kill_nest()
	await _wait(0.45)
	await _kuva("ampiaiset_3_tuhottu")


# --- Apurit -------------------------------------------------------------------------------------------------------

func _aloita(paikat: Dictionary, repliikit: Dictionary) -> void:
	g.kota = isanta
	g.watcher_spots = paikat
	g.lines = repliikit
	isanta.add_child(g)
	g._gust_next = 999.0  # ei tuulta kuvien aikana
	await _frames(12)


func _ok(ehto: bool, selitys: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA %s" % selitys)


func _katso(p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = a.y


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


func _ymparisto() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.84, 0.92)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.36, 0.42, 0.2))
	var maa := StaticBody3D.new()
	maa.collision_layer = 16 | 1
	maa.position.y = -0.5
	maa.add_child(B.box_shape(Vector3(40, 1, 40)))
	add_child(maa)
