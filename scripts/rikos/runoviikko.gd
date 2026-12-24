extends "res://scripts/rikos/osa.gd"
## Runoviikko (#55): Kajaanin Runoviikko alkoi 1976 nimellä Sana ja sävel (sanotaan Suomen vanhimmaksi esitystaiteen
## runoviikoksi), ja sitä pidettiin juhannuksen runopäivän tienoilla. Pelissä ei ole kuukausia, joten "juhannusviikon"
## runoilta on joka torstai ja perjantai (juhannusaatto, main.gd JUHANNUS_WD) klo 17–21 Eino Leinon patsaan edessä
## Rantapuistossa (kajaani.gd leino_root). Paikalla opettaja Hilkka (eläkkeellä, keksitty hahmo), muutama kuulija,
## RUNOVIIKKO-banderolli ja mikrofoniteline. Hilkalta voi kysyä Runoviikosta, kuunnella runon tai lausua itse:
## minipeli runo_game.gd (riimitys tahdissa, kolme säeparia). Vähintään kaksi oikein: mielihyvä +3 (kerran päivässä)
## ja maine +1 kerran. Osa käyttää rikos-osien rajapintaa kuten pilluralli (osa.gd).
## Kehys: juuri = patsaan juuri, +Z = patsaan kasvot (kadulle), yleisö +Z:ssa kasvot patsaaseen (-Z).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const RunoGame := preload("res://scripts/runo_game.gd")
const Cut := preload("res://scripts/cutscene.gd")

const AUKI := Vector2(17 * 60, 21 * 60)
const PAIVAT := [3, 4]  # torstai ja perjantai (juhannusaatto)
const PUHE_R := 2.4
const NAKYY_R := 200.0
const MIELIHYVA := 3.0
const MAINE := 1.0

const HILKKA := {"kuka": "hilkka", "model": "female", "height": 1.62, "shirt": Color(0.45, 0.3, 0.5), "pants": Color(0.25, 0.25, 0.3),
	"hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.78, 0.78, 0.76), "shoes": Color(0.25, 0.18, 0.12), "belly": 0.3}
## Kuulijat kaaressa, keskellä käytävä (lausujasta suoraan yleisöön), jotta minipelin kamera näkee lausujan.
const KUULIJAT := [
	[Vector3(-2.3, 0, 4.3), {"shirt": Color(0.85, 0.82, 0.7), "pants": Color(0.3, 0.3, 0.32), "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "height": 1.74, "belly": 0.5}],
	[Vector3(-1.3, 0, 4.9), {"model": "female", "shirt": Color(0.2, 0.45, 0.4), "pants": Color(0.15, 0.2, 0.35), "hair": "Hair_Long", "hair_color": Color(0.25, 0.18, 0.12), "height": 1.66}],
	[Vector3(1.3, 0, 5.0), {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.12, 0.12, 0.14), "hair": "Hair_Long", "hair_color": Color(0.1, 0.08, 0.07), "height": 1.8}],
	[Vector3(2.3, 0, 4.4), {"model": "female", "shirt": Color(0.9, 0.6, 0.65), "pants": Color(0.55, 0.5, 0.4), "hair": "Hair_SimpleParted", "hair_color": Color(0.75, 0.6, 0.35), "height": 1.6}],
	[Vector3(3.0, 0, 3.5), {"shirt": Color(0.35, 0.5, 0.75), "pants": Color(0.2, 0.27, 0.42), "hair": "Hair_SimpleParted", "hair_color": Color(0.45, 0.32, 0.2), "height": 1.5}],  # nuori
]
const HILKKA_PAIKKA := Vector3(1.4, 0, 2.5)
## Luku 7 (#170): Helena yleisössä pubivisan jälkeen (rikos/helena.gd runoviikossa()). Vasemmassa etukulmassa kuulijoiden
## edessä, ei keskikäytävällä (minipelin kamera näkee lausujan), kasvot lausujaan. Muuten piilossa.
const HELENA_PAIKKA := Vector3(-1.5, 0, 3.4)
const KIVEYS_R := 2.4  # patsaan pyöreä kiveys (kajaani.gd _paving_disc 2,4)
const KIVEYS_Y := 0.09  # kiveyksen pinta juuresta (laatta 0,08 keskellä y 0,02) + kävelytien verkko sen päällä
const NOSTO := 0.05  # puiston kävelytiet ovat h():n yläpuolella (yksi iso verkko): Asento.solids löysi 2–4 cm läpimenot

const HELLO := ["Tervetuloa runoiltaan! Lausutko sinäkin? Leinon patsas kuuntelee.", "Hyvää iltaa. Runoviikko on vuoden paras viikko, sanon minä.",
	"Ai, nuori ihminen! Runoja tarvitaan, nyt kun kaikki muuttavat pois."]
const MIKA := "Runoviikko alkoi 1976 nimellä Sana ja sävel. Sanotaan, että se on Suomen vanhin runoviikko. Leino on täällä joka vuosi, ainakin pronssissa. Juhannuksena on runon ja suven päivä, Leinon päivä."
const KUUNTELE := [
	"Hilkka lausuu patsaan juurella: \"Kajaaninjoki virtaa hiljaa yöhön, mut aamulla se herättää taas työhön.\" Kuulijat hiljenevät.",
	"Hilkka lausuu: \"Mä lähden pois, mut sydän jää, kun Kajaanissa on niin kaunis sää.\" Nuori kuulija katsoo maahan.",
	"Hilkka lausuu: \"Kainuun korpi hiljaa huokailee, ja kuu sen yllä hopeaa valelee.\" Joku huokaa perässä.",
]

var tavattu := false
var lausunnat := 0  # onnistuneet lausunnat
var paras := 0
var mh_day := -1  # päivä, jona mielihyvä annettiin
var kuuntelu_day := -1

var _v: Dictionary = {}
var _peli: Node3D
var _deck: Array = []


func _init() -> void:
	talkers = ["runoviikko"]


func paikalla() -> bool:
	return game._weekday() in PAIVAT and game._between(game.clock_min, AUKI)


func _rakenna() -> void:
	var k: Node3D = game.kajaani
	if k.leino_root == null or not is_instance_valid(k.leino_root):
		return
	var root := Node3D.new()
	root.name = "Runoviikko"
	k.add_child(root)
	root.transform = k.leino_root.transform
	var hl := Looks.make(root, HILKKA)
	_maahan(k, root, hl, HILKKA_PAIKKA)
	hl.rotation.y = B.yaw_to(Vector3(-0.8, 0, 0.6))  # puolittain yleisöön ja lausujaan
	hl.play("Idle", 0.0)
	var kupla := B.bubble(hl, Vector3(0, 1.85, 0))  # matalalla: minipelin kamerassa ei osu ruudun yläreunaan
	var kuulijat: Array = []
	for i in KUULIJAT.size():
		var ch := Looks.make(root, KUULIJAT[i][1])
		_maahan(k, root, ch, KUULIJAT[i][0])
		ch.rotation.y = B.yaw_to(Vector3(0, 0, 1.75) - (KUULIJAT[i][0] as Vector3)) + randf_range(-0.1, 0.1)  # lausujaan
		ch.play("Idle", 0.0)
		ch.anim.advance(randf() * 2.0)
		kuulijat.append(ch)
	# Banderolli kahdella tolpalla patsaan takana vasemmalla (katsojasta), kasvot yleisöön: tausta, ei peitä lausujaa.
	var ban := Node3D.new()
	root.add_child(ban)
	_maahan(k, root, ban, Vector3(-2.9, 0, -0.9))
	ban.rotation.y = deg_to_rad(25.0)
	var ps := B.sign_plate(ban, "RUNOVIIKKO\nrunoilta klo 17–21", Color(0.96, 0.93, 0.82), Color(0.45, 0.12, 0.15), 0.5, 72, Color(0.45, 0.12, 0.15))
	var w: float = float(ps.get_meta("width"))
	ps.position = Vector3(0, 1.95, 0.03)
	var ban_body := StaticBody3D.new()  # tolpat törmäävät (V-122 e); kyltti on tolppien välissä 1,7 m:n yläpuolella
	ban.add_child(ban_body)
	for sx: float in [-1.0, 1.0]:
		B.mesh(ban, B.cyl(0.035, 0.035, 2.35, 8), Vector3(sx * (w / 2.0 - 0.08), 1.175, 0), Color(0.35, 0.25, 0.15))
		ban_body.add_child(B.box_shape(Vector3(0.12, 2.35, 0.12), Vector3(sx * (w / 2.0 - 0.08), 1.175, 0)))
	# Mikrofoniteline lausujan edessä: musta jalka, varsi ja mikrofoni lausujan suun korkeudella.
	var mic := Node3D.new()
	root.add_child(mic)
	_maahan(k, root, mic, Vector3(0, 0, 2.3))
	B.mesh(mic, B.cyl(0.14, 0.16, 0.03, 14), Vector3(0, 0.015, 0), Color(0.08, 0.08, 0.09))
	B.mesh(mic, B.cyl(0.012, 0.012, 1.42, 8), Vector3(0, 0.72, 0), Color(0.12, 0.12, 0.13))
	B.mesh(mic, B.cyl(0.018, 0.012, 0.16, 8), Vector3(0, 1.47, -0.06), Color(0.1, 0.1, 0.1), Vector3(-60, 0, 0))
	B.mesh(mic, B.sphere(0.03, 8), Vector3(0, 1.52, -0.13), Color(0.55, 0.56, 0.58))
	var mic_body := StaticBody3D.new()  # telineen jalka ja varsi törmäävät (V-122 e)
	mic.add_child(mic_body)
	mic_body.add_child(B.box_shape(Vector3(0.3, 1.55, 0.3), Vector3(0, 0.775, 0)))
	var he := Looks.make(root, Cut.HELENA)
	_maahan(k, root, he, HELENA_PAIKKA)
	he.rotation.y = B.yaw_to(Vector3(0, 0, 1.75) - HELENA_PAIKKA)
	he.play("Idle", 0.0)
	he.visible = false
	_v = {"root": root, "hilkka": hl, "kupla": kupla, "kuulijat": kuulijat, "helena": he, "bodies": [ban_body, mic_body],
		"layer": mic_body.collision_layer}


## Yleisön Helena (rikos/helena.gd: puhevihje ja testit) tai null, jos runoiltaa ei ole rakennettu.
func helena_node() -> Node3D:
	return _v.get("helena") if not _v.is_empty() and is_instance_valid(_v.root) else null


## Solmu juuren paikkaan p maanpinnan korkeudelle: korkein näyte jalkojen ympäriltä + NOSTO (kävelytien verkko voi olla
## h():n yläpuolella), kiveyksellä (r < KIVEYS_R) sen pinta.
static func _maahan(k: Node3D, root: Node3D, n: Node3D, p: Vector3) -> void:
	var y := -INF
	for o: Vector3 in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
		var lp: Vector3 = root.transform * (p + o)
		y = maxf(y, k.h(lp.x, lp.z) - root.position.y + NOSTO)
	if Vector2(p.x, p.z).length() < KIVEYS_R:
		y = maxf(y, KIVEYS_Y)
	n.position = Vector3(p.x, maxf(y, 0.0), p.z)


func _nayta(on: bool) -> void:
	if not _v.is_empty() and is_instance_valid(_v.root):
		(_v.root as Node3D).visible = on
		for bd: StaticBody3D in _v.bodies:
			bd.collision_layer = _v.layer if on else 0


func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if not _v.is_empty() and not is_instance_valid(_v.root):
		_v = {}
	var on := paikalla() or _peli != null
	if on and _v.is_empty():
		_rakenna()
	if _v.is_empty():
		return
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.global_position if k.riding else w.global_position
	var nakyy := on and (_v.root as Node3D).global_position.distance_to(wp) < NAKYY_R
	_nayta(nakyy)
	var ho: Object = game.rikos_osa("helena")
	var he: Node3D = _v.helena
	he.visible = nakyy and ho != null and (ho.runoviikossa() or (_peli != null and he.visible))  # lausunnan loppuun asti
	if not nakyy or _peli != null:
		return
	var hl: Node3D = _v.hilkka
	var to := wp - hl.global_position
	to.y = 0.0
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	if to.length() < PUHE_R:
		game._talk_hint("runoviikko", hl, true)


func hello(who: String) -> String:
	if who != "runoviikko":
		return ""
	tavattu = true
	game.tilat.first("runoviikko_tavattu", 0.0)
	if not _v.is_empty():
		(_v.hilkka as Node3D).play("Idle_Talking", 0.3)
	return HELLO.pick_random()


func options(who: String, o: Array) -> void:
	if who != "runoviikko":
		return
	o.append(game._opt("rv_lausu", "Lausun runon (puuttuva sana)", true, "", true))
	o.append(game._opt("rv_kuuntele", "Lausu sinä jotain."))
	o.append(game._opt("rv_mika", "Mikä Runoviikko?"))


func choose(id: String) -> bool:
	if not id.begins_with("rv_"):
		return false
	match id:
		"rv_mika":
			game._talk_box.reply(MIKA, game._talk_options(), "")
		"rv_kuuntele":
			if _deck.is_empty():
				_deck = range(KUUNTELE.size())
				_deck.shuffle()
			var line: String = KUUNTELE[_deck.pop_front()]
			if kuuntelu_day != game.day:
				kuuntelu_day = game.day
				game.mielihyva = clampf(game.mielihyva + 1.0, 0.0, 100.0)
			game._talk_box.reply(line, game._talk_options(), "")
		"rv_lausu":
			game._talk_box.close()
			lausu.call_deferred()
	return true


## Minipeli patsaan eteen: kävelijä piiloon (oma lausujahahmo pelissä), Kajaanin vihjeet tauolle.
func lausu(rounds: Array = []) -> void:
	var k: Node3D = game.kajaani
	if _v.is_empty() or _peli != null:
		return
	var g: Node3D = RunoGame.new()
	g.drunk = game.tilat.value("humala")
	g.host = _v.hilkka
	g.host_bubble = _v.kupla
	g.crowd = _v.kuulijat + ([_v.helena] if (_v.helena as Node3D).visible else [])
	g.rounds = rounds
	g.finished.connect(_lausuttu)
	k.walker.controls_enabled = false
	k.walker.visible = false
	k.busy = true
	game._hud.visible = false
	CamCtl.free_mouse = true
	game.tilat.first("runoviikko_lausu", 0.0)
	_peli = g
	(_v.root as Node3D).add_child(g)


func _lausuttu(ok: bool, r: Dictionary) -> void:
	_peli = null
	var k: Node3D = game.kajaani
	k.walker.visible = true
	k.walker.controls_enabled = true
	k.busy = false
	k.block_interact()
	game._hud.visible = true
	CamCtl.free_mouse = false
	paras = maxi(paras, int(r.oikein))
	game._rikos_event("runo", {"ok": ok, "oikein": int(r.oikein), "quit": bool(r.quit)})  # luku 7: Helena yleisössä
	if r.quit:
		game._show_message("Lausunta jäi kesken. Hilkka: \"Runo odottaa, tule takaisin.\"", 3.0)
		return
	if not ok:
		game._show_message("%d / 3 runoa soi oikein. Hilkka taputtaa silti: \"Rohkeutta se vaatii.\"" % int(r.oikein), 4.0)
		return
	lausunnat += 1
	var t := "%d / 3 runoa soi oikein. Yleisö taputtaa Leinon patsaan juurella." % int(r.oikein)
	if mh_day != game.day:
		mh_day = game.day
		game.mielihyva = clampf(game.mielihyva + MIELIHYVA, 0.0, 100.0)
		t += " Mielihyvä +%d." % int(MIELIHYVA)
	if game.tilat.first("runoviikko_lausunta", 0.4):
		game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
		t += " Maine +%d." % int(MAINE)
	game._show_message(t, 5.0)


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_runoviikko", "tila", {"tavattu": 1 if tavattu else 0, "lausunnat": lausunnat, "paras": paras,
		"mh_day": mh_day, "kuuntelu_day": kuuntelu_day})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_runoviikko", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	lausunnat = d.get("lausunnat", 0)
	paras = d.get("paras", 0)
	mh_day = d.get("mh_day", -1)
	kuuntelu_day = d.get("kuuntelu_day", -1)


# --- Testi: --scene=runoviikko -------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA runoviikko: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://runoviikko%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("RV kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


func _siirra(at: Vector3, look_at: Vector3) -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker
	var l: Vector3 = k.to_local(at)
	w.position = Vector3(l.x, k.h(l.x, l.z) + 0.3, l.z)
	var d := look_at - at
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


## Odottaa, että peli on valintavaiheessa, ja valitsee sanan (oikea tai annettu väärä).
func _valitse(g: Node3D, sana: String, kuva := "") -> void:
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(g) and g._phase != "valitse" and Time.get_ticks_msec() - t0 < 30000:
		await _tf(1)
	if not is_instance_valid(g):
		return
	await _tf(20)
	var i: int = g._opts.find(sana)
	if i < 0:
		_vika("sanaa %s ei ole vaihtoehdoissa %s" % [sana, g._opts])
		return
	g._sel = i  # valinta suoraan (Input.action_press ei osu pelin _process-ruutuun luotettavasti)
	await _tf(3)
	if kuva != "":
		await _kuva(kuva)
	g._pick()
	await _tf(4)


## Testin apu (V-122 e): montako törmäyskappaleesta (banderolli, teline) vaakasäde 1 m:n korkeudella osuu 1,5 m:n päästä.
func _tormays_osumat() -> int:
	var n := 0
	for bd: StaticBody3D in _v.bodies:
		var shp: CollisionShape3D = bd.get_child(0)
		var tgt: Vector3 = shp.global_position
		tgt.y = bd.global_position.y + 1.0
		var a0: Vector3 = tgt + bd.global_basis.z * 1.5
		var q := PhysicsRayQueryParameters3D.create(a0, tgt - bd.global_basis.z * 0.5)
		var hit: Dictionary = bd.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider == bd:
			n += 1
	return n


func testi(_arg: String) -> void:
	_vikoja = 0
	game.tilat.firsts.erase("runoviikko_lausunta")
	mh_day = -1
	game.day = 4  # torstai
	game.clock_min = 16.0 * 60.0
	game.maine = 10.0
	game.mielihyva = 50.0
	game._ensure_kajaani()
	var k: Node3D = game.kajaani
	k.ensure_built()
	game._enter_kajaani()
	game._msg.text = ""
	await _tf(10)
	if k.leino_root == null:
		_vika("Eino Leinon patsasta ei löytynyt (kajaani.gd leino_root)")
		return
	# Aikaikkuna: torstai 16 ei, maanantai 18 ei, torstai 18 ja perjantai 18 kyllä, lauantai ei.
	if paikalla():
		_vika("paikalla torstaina klo 16")
	game.clock_min = 18.0 * 60.0
	for d in [[1, false], [4, true], [5, true], [6, false]]:
		game.day = d[0]
		if paikalla() != d[1]:
			_vika("päivä %s (%s): paikalla %s" % [d[0], game.WEEKDAYS[game._weekday()], paikalla()])
	game.day = 4
	var lr: Node3D = k.leino_root
	var c: Vector3 = lr.global_position
	var fz: Vector3 = lr.global_transform.basis.z
	var fx: Vector3 = lr.global_transform.basis.x
	await _siirra(c + fz * 7.0 + fx * 2.0, c + fz * 2.0)
	await _tf(5)
	if _v.is_empty() or not (_v.root as Node3D).visible:
		_vika("runoiltaa ei näy patsaalla")
		return
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in [_v.hilkka] + _v.kuulijat:
		lapi += Asento.solids(ch, _v.root, 2.0)
	print("RV läpimenot %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	# V-122 (e): mikrofoniteline ja banderollin tolpat törmäävät, kun runoilta näkyy, eivät muuten.
	# Piilotus tarkistetaan synkronisesti: tick_kajaani asettaa näkyvyyden joka ruutu pelaajan etäisyydestä.
	var osumat := _tormays_osumat()
	_nayta(false)
	var piilossa := 0
	for bd: StaticBody3D in _v.bodies:
		piilossa += 1 if bd.collision_layer != 0 else 0
	_nayta(true)
	print("RV törmäys: näkyvissä %d/2 kappaletta osuu, piilossa törmäävät %d" % [osumat, piilossa])
	if osumat != 2 or piilossa != 0:
		_vika("mikrofonitelineen ja banderollin törmäys: näkyvissä %d/2, piilossa %d (V-122 e)" % [osumat, piilossa])
	await _lahikuva("_01_ylhaalta", c + fz * 9.0 + Vector3(0, 9.0, 0), c + fz * 2.5, 55.0)
	await _lahikuva("_02_yleiso", c + fz * 9.5 + fx * 1.5 + Vector3(0, 2.0, 0), c + fz * 2.0 + Vector3(0, 1.4, 0), 50.0)
	await _lahikuva("_03_banderolli", c + fz * 5.0 - fx * 3.5 + Vector3(0, 1.8, 0), c + fz * 1.2 - fx * 2.7 + Vector3(0, 1.6, 0), 45.0)
	await _siirra(c + fz * 2.6 + fx * 3.2, (_v.hilkka as Node3D).global_position)
	await _kuva("_04_pelikamera")
	game._talk_open("runoviikko", _v.hilkka)
	await _tf(8)
	await _kuva("_05_hilkka")
	game._talk_choose("rv_mika")
	await _tf(4)
	game._talk_box.close()
	await _tf(4)
	# Minipeli: kolme runoa tunnetussa järjestyksessä, kaksi oikein ja yksi riimi ilman merkitystä.
	var m0: float = game.mielihyva
	var r := [RunoGame.RUNOT[0], RunoGame.RUNOT[2], RunoGame.RUNOT[4]]
	lausu(r)
	await _tf(4)
	var g: Node3D = _peli
	if g == null:
		_vika("minipeli ei alkanut")
		return
	await _tf(30)
	await _kuva("_06_alku")
	var lapi_me: int = Asento.solids(g._me, _v.root, 2.0)
	print("RV lausuja läpimenot %d" % lapi_me)
	if lapi_me > 0:
		_vika("lausuja kiveyksen tai mikrofonin sisällä (%d)" % lapi_me)
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(g) and g._phase != "lausu" and Time.get_ticks_msec() - t0 < 10000:
		await _tf(1)
	await _tf(8)
	await _kuva("_07_lausunta")
	await _valitse(g, r[0][2], "_08_valinta")
	await _kuva("_09_oikein")
	await _tf(12)
	await _kuva("_10_taputus")
	await _valitse(g, r[1][3][0])
	await _kuva("_11_vaarin")
	await _valitse(g, r[2][2])
	t0 = Time.get_ticks_msec()
	var loppu_kuva := false
	while is_instance_valid(g) and Time.get_ticks_msec() - t0 < 20000:
		await _tf(1)
		if is_instance_valid(g) and g._phase == "loppu" and not loppu_kuva and g._t > 0.8:
			loppu_kuva = true
			await _kuva("_12_loppu")
	await _tf(6)
	await _kuva("_13_palkinto")
	print("RV tulos: lausunnat %d, paras %d, mielihyvä %.1f -> %.1f, maine %.1f, kävelijä näkyy %s" % [lausunnat, paras, m0,
		game.mielihyva, game.maine, k.walker.visible])
	if lausunnat != 1 or paras != 2:
		_vika("tulos väärin (lausunnat %d, paras %d)" % [lausunnat, paras])
	if absf(game.mielihyva - m0 - MIELIHYVA) > 0.01 or absf(game.maine - 11.0) > 0.01:
		_vika("palkinto väärin")
	if not k.walker.visible or k.busy:
		_vika("kävelijä ei palannut")
	# Toinen kerta samana päivänä: ei uutta mielihyvää eikä mainetta.
	m0 = game.mielihyva
	lausu([RunoGame.RUNOT[1], RunoGame.RUNOT[3], RunoGame.RUNOT[5]])
	await _tf(4)
	g = _peli
	for i in 3:
		await _valitse(g, g.rounds[i][2])
	t0 = Time.get_ticks_msec()
	while _peli != null and Time.get_ticks_msec() - t0 < 20000:
		await _tf(1)
	print("RV toinen: mielihyvä %.1f -> %.1f, maine %.1f, lausunnat %d" % [m0, game.mielihyva, game.maine, lausunnat])
	if absf(game.mielihyva - m0) > 0.01 or absf(game.maine - 11.0) > 0.01:
		_vika("palkinto toistui samana päivänä")
	var cfg := ConfigFile.new()
	save_to(cfg)
	lausunnat = 0
	load_from(cfg)
	if lausunnat != 2:
		_vika("tallennus ei säilynyt")
	print("RV valmis, vikoja %d" % _vikoja)
