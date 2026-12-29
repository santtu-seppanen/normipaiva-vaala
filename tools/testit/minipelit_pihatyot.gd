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
	var pelit := ["halko", "saha", "ranni", "ampiaiset", "tyokalut"]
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
		if "--hae" in OS.get_cmdline_user_args():
			await _hae(p)
		else:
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
			g.set_process(false)  # kirves nostettuna ja iskussa: kädet varressa koko liikkeen
			for k: Array in [[0.5, "nosto"], [1.0, "ylhaalla"], [1.6, "tulossa"], [2.0, "isku"]]:
				g._pose_axe(k[0])
				g._kirveskadet()
				await _frames(2)
				_kadet("kirves " + k[1])
				await _kuva("kadet_kirves_" + k[1])
			g.set_process(true)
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
	var kuvattu := {}
	var t := 0.0
	while g._phase == "saw" and t < 25.0:
		var d := get_process_delta_time()
		t += d
		g._tilt_hand = 0.0
		g._stroke(sin(t * 7.0) * 1.7 * d)
		await get_tree().process_frame
		if int(t * 4.0) != int((t - d) * 4.0) and g._phase == "saw":
			_kadet("saha")
		for kohta: Array in [[-0.17, "takana"], [0.17, "edessa"]]:
			if not kuvattu.has(kohta[1]) and t > 0.5 and (g._s < kohta[0] if kohta[0] < 0.0 else g._s > kohta[0]):
				kuvattu[kohta[1]] = true
				await _kuva("kadet_saha_" + kohta[1])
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
				await _wait(0.27 if laji == "lehti" else 0.13)  # koura perillä, harja keskellä vetoa
				_kadet("harja")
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
	g.set_process(false)  # peli sammuttaa suihkun joka ruudussa, kun nappi ei ole pohjassa
	g._spray.emitting = true
	await _wait(0.6)
	_kadet("purkki")
	await _kuva("ampiaiset_1_suihku")
	g._spray.emitting = false
	g.set_process(true)
	g._sting()
	await _wait(0.12)
	await _kuva("ampiaiset_2_pisto")
	await _wait(0.9)
	g._kill_nest()
	await _wait(0.45)
	await _kuva("ampiaiset_3_tuhottu")


## Tynnyrisaunan korjauksen työkalut (oma_kadet.gd tyokalu) kädessä levossa ja iskussa, lainatussa pelissä.
func _tyokalut() -> void:
	isanta.wasp_nest = Node3D.new()
	isanta.add_child(isanta.wasp_nest)
	g = AmpiaisGame.new()
	await _aloita({"santtu": Vector3(-2.6, 0, -1.6)}, AmpiaisGame.LINES)
	g.set_process(false)
	g._canm.visible = false
	g._pitch = -0.2
	g._update_camera(0.0)
	for laji: String in ["sorkkarauta", "vasara", "avain", "pensseli"]:
		g._omat.tyokalu(laji)
		for k: Array in [[-1.0, "lepo"], [0.13, "isku"]]:
			g._omat._tk_t = k[0]
			g._omat.paivita_tyokalu(0.0001)
			await _frames(3)
			_kadet(laji + " " + k[1])
			await _kuva("tk_%s_%s" % [laji, k[1]])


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


## Otteiden kierron ja kyynärpään haku (oma_kadet.gd hae): tulokset kopioidaan pelien vakioihin.
func _hae(p: String) -> void:
	var haut := []  # [nimi, käsi, säde, kohta, asennot, kumarrus]
	match p:
		"halko":
			g = ChopGame.new()
			await _aloita({"santtu": Vector3(1.75, 0, 2.2)}, ChopGame.LINES)
			var ala := []
			var yla := []
			for k: float in [0.0, 0.5, 1.0, 1.5, 1.8, 2.0]:
				g._pose_axe(k)
				var x: Transform3D = g._cam.transform * g._axe_vm.transform
				ala.append(x)
				yla.append(x * Transform3D(Basis.IDENTITY, Vector3(0, g._liuku, 0)))
			haut = [["OTE_ALA", "_l", 0.018, Vector3(0, 0.07, 0), ala, 0.35], ["OTE_YLA", "_r", 0.018, Vector3.ZERO, yla, 0.35]]
		"saha":
			g = SawGame.new()
			await _aloita({"santtu": Vector3(1.6, 0, 1.2)}, SawGame.LINES)
			var a := []
			for x: float in [-0.22, -0.1, 0.0, 0.1, 0.22]:
				a.append(Transform3D(Basis.IDENTITY, Vector3(x, g._top() - 0.1, 0.69)))
			haut = [["OTE_R", "_r", 0.0135, SawGame.KAHVA_R, a, 0.3], ["OTE_L", "_l", 0.0135, SawGame.KAHVA_L, a, 0.3]]
		"ranni":
			g = RanniGame.new()
			g.state = RanniGame.new_state(0.0, 2.78)
			await _aloita({"santtu": Vector3(1.5, 0, -1.4)}, RanniGame.LINES)
			var a := []
			for k: float in [0.0, 0.5, 1.0]:
				g._pose_brush(k)
				a.append(g._cam.transform * g._brush.transform)
			haut = [["OTE", "_r", 0.0145, Vector3(0, 0.07, 0), a, 0.1]]
			var b := []
			for x: float in [-0.35, 0.0, 0.3]:
				for s: float in [0.6, 1.0]:
					b.append(g.koura(s, g.eye + Vector3(x, -0.35, 0.75)))
			haut.append(["KOURA_OTE", "_l", 0.03, Vector3.ZERO, b, 0.1])
		"ampiaiset":
			isanta.wasp_nest = Node3D.new()
			isanta.add_child(isanta.wasp_nest)
			g = AmpiaisGame.new()
			g.nest_local = Vector3(0.1, 2.0, 1.4)
			await _aloita({"santtu": Vector3(-2.6, 0, -1.6)}, AmpiaisGame.LINES)
			haut = [["OTE", "_r", 0.0305, Vector3.ZERO, [g._cam.transform * g._canm.transform], 0.0]]
		"terva":  # lapio ja soihtu kamerassa kiinni: tervahaudan työkalut lainatussa pelissä
			isanta.wasp_nest = Node3D.new()
			isanta.add_child(isanta.wasp_nest)
			g = AmpiaisGame.new()
			await _aloita({"santtu": Vector3(-2.6, 0, -1.6)}, AmpiaisGame.LINES)
			g._pitch = -0.4
			await _frames(2)
			var terva: Node3D = load("res://scripts/tervahauta_game.gd").new()
			terva._cam = g._cam
			for laji: String in ["soihtu", "lapio"]:
				terva._set_hand(laji)
				for i in terva._varret.size():
					var v: Array = terva._varret[i]
					var a := []
					for k: float in [0.0, 0.5, 1.0]:
						terva._swing = k * 0.5
						terva._animate_hand(0.0)
						a.append(g._cam.transform * terva._hand.transform * (v[0] as Node3D).transform)
					haut.append([laji + ("_r" if i == 0 else "_l"), "_r" if i == 0 else "_l", v[2], Vector3(0, v[1], 0), a, 0.15])
				terva._hand = null
			terva.free()
	g.set_process(false)
	for h: Array in haut:
		var t: Array = g._omat.hae(h[1], h[2], h[3], h[4], h[5])
		print("HAKU %s %s: hinta %.3f  [%.3f, Vector3%s]" % [p, h[0], t[0], t[1], t[2]])


## Omat kädet työkalussa (oma_kadet.gd): käden luu enintään 25 mm otteen paikasta.
func _kadet(nimi: String) -> void:
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr])
		print("KADET %s %s: %.1f mm" % [nimi, lr, v * 1000.0])
		_ok(v < 0.025, "%s: käsi%s %.0f mm irti otteesta" % [nimi, lr, v * 1000.0])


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
