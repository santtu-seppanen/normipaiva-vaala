extends Node
## Sulkuvahdin apulaisena Tervakanavalla (#111 idea 12): scripts/sulku_game.gd, kajaani.gd spots.sulku, main.gd
## _start_sulku. Ajo: aja.sh scene sulku  (kuvat <polku>_sulku_*.png).
## Tarkistaa: E-paikka ja näytöksen kyltti Tervakanavan kyltillä, kiinni illalla, aloitus, rajaus (pelaaja vähintään
## 55 px, portin lehti vähintään 100 px, pelaaja ja portti ruudulla), portti paineen alla ei liiku (virhe), alaportin
## sulku, luukun avaus toisen portin ollessa auki estetty (virhe), yläluukku täyttää kammion, yläportti aukeaa tasapinnalla,
## vene tulee kammioon ja laskee veden mukana, molemmat luukut auki (virhe), alaportti ja ulosajo, toinen vene ylös,
## loppu, palkka (ansio), kello, päiväraja, toinen kerta estetty, keskeytys ja botin läpipeluu (kiitettävä).

const Game := preload("res://scripts/sulku_game.gd")
const Kajaani := preload("res://scripts/kajaani.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SU OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_sulku_" + suffix + ".png")
	return "user://sulku_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


## Lähikuva kiinteällä kameralla ilman käyttöliittymää.
func _close(g, suffix: String, pos: Vector3, target: Vector3) -> void:
	g.set_hud(false)
	g.set_cam(pos, target)
	await _frames(14)
	await _snap(suffix)
	g.set_cam()
	g.set_hud(true)


func _wait(g, cond: Callable, max_frames := 4000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


## Juokse portin g luo ja paina näppäintä; odota, että työ on tehty.
func _do(g, gate: int, action: String) -> void:
	await _wait(g, func() -> bool: return not g.busy())
	var gx: float = Game.GX[gate]
	g.set_move(signf(gx - float(g.state().x)))
	await _wait(g, func() -> bool: return absf(gx - float(g.state().x)) < 3.0, 1200)
	g.set_move(0.0)
	await _frames(2)
	g.press(action)
	await _frames(3)
	await _wait(g, func() -> bool: return not g.busy(), 1500)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["sulku", "sulku_kiitettava"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 20.0 * 60.0
	main._sulku_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("sulku"), "E-paikka Tervakanavan kyltillä")
	if not main.kajaani.spots.has("sulku"):
		return
	var at: Vector3 = main.kajaani.spots.sulku[0]
	main.kajaani.enter_at(at, 0.0)
	await _frames(20)
	print("SU paikka %s, vihje '%s', kävelijä %s" % [at.round(), main.kajaani.hint, main.kajaani.walker.position.round()])
	_ok(main.kajaani.hint.contains("Tervakanava"), "kyltin vihje")
	_ok(absf(main.kajaani.walker.position.y - at.y) < 0.8, "kävelijä seisoo kyltin edessä (y %.2f / %.2f)" % [main.kajaani.walker.position.y, at.y])
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var d: Vector2 = (Kajaani.CANAL_B - Kajaani.CANAL_A).normalized()
	var nn: Vector2 = d.orthogonal()
	var kp: Vector3 = main.kajaani.to_global(at)
	fc.look_at_from_position(kp + Vector3(-nn.x, 0, -nn.y) * 4.5 + Vector3(d.x, 0, d.y) * 1.5 + Vector3(0, 1.7, 0), kp + Vector3(nn.x, 0, nn.y) * 1.3 + Vector3(0, 1.5, 0))
	fc.current = true
	await _frames(4)
	await _snap("kyltti")
	fc.queue_free()
	await _frames(3)
	main._on_kajaani_acted("sulku")
	await _frames(3)
	_ok(main._sulku_game == null and main._msg.text.contains("12"), "illalla ei näytöstä ('%s')" % main._msg.text)

	# --- Näytös iltapäivällä.
	main.clock_min = 13.0 * 60.0
	var kello0: float = main.clock_min
	var raha0: float = main.money
	main._on_kajaani_acted("sulku")
	await _frames(10)
	var g = main._sulku_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	await _frames(40)
	var st: Dictionary = g.state()
	_ok(is_equal_approx(float(st.gate[0]), 0.0) and is_equal_approx(float(st.gate[1]), 1.0) and is_equal_approx(float(st.level), Game.Y_LO),
		"alkutila: yläportti kiinni, alaportti auki, kammio alhaalla")
	var sp: Dictionary = g.screen_points()
	print("SU rajaus alaportilla: %s, pelaaja %.0f px, alaportti %.0f px" % [sp, g.me_px(), g.gate_px(1)])
	_ok(g.me_px() >= 55.0, "pelaaja vähintään 55 px (%.0f)" % g.me_px())
	_ok(g.gate_px(1) >= 100.0, "alaportin lehti vähintään 100 px (%.0f)" % g.gate_px(1))
	for k: String in ["pelaaja", "alaportti"]:
		var q: Vector2 = sp[k]
		_ok(q.x > 30.0 and q.x < vs.x - 30.0 and q.y > 60.0 and q.y < vs.y - 60.0, "%s ruudulla (%s)" % [k, q.round()])
	await _snap("alku")
	g.set_hud(false)
	await _frames(2)
	await _snap("alku_ilman")
	g.set_hud(true)
	# Lähikuvat: soutava tervavene ylävedessä ja sulkuvahti.
	var bx: float = g.boat(0).x
	await _close(g, "lahi_soutu", Vector3(bx + 4.5, 1.3, 5.2), Vector3(bx + 1.6, -0.5, 0))
	await _close(g, "lahi_soutu_ylta", Vector3(bx + 0.5, 8.5, 0.05), Vector3(bx + 0.5, -1.0, 0))
	bx = g.boat(1).x
	await _close(g, "lahi_vene2", Vector3(bx - 4.5, 1.6, 2.3), Vector3(bx - 0.5, -2.9, -1.3))
	var vp: Vector3 = g.vahti().position
	await _close(g, "lahi_vahti", vp + Vector3(1.6, 1.5, 3.2), vp + Vector3(0, 1.1, 0))

	# Virhe 1: yläluukku auki, kun alaportti on auki (vesi menisi läpi).
	await _do(g, 0, "jump")
	st = g.state()
	_ok(int(st.virheet) == 1 and float(st.sl[0]) == 0.0, "yläluukku ei aukea alaportin ollessa auki (virheet %d)" % int(st.virheet))
	await _snap("ylaportilla")
	sp = g.screen_points()
	print("SU rajaus yläportilla: %s, pelaaja %.0f px, yläportti %.0f px" % [sp, g.me_px(), g.gate_px(0)])
	_ok(g.me_px() >= 55.0 and g.gate_px(0) >= 100.0, "yläportilla pelaaja %.0f px ja lehti %.0f px" % [g.me_px(), g.gate_px(0)])
	# Virhe 2: yläportti paineen alla.
	await _do(g, 0, "interact")
	st = g.state()
	_ok(int(st.virheet) == 2 and float(st.gate[0]) == 0.0, "yläportti ei aukea paineen alla (virheet %d)" % int(st.virheet))
	await _snap("paine")
	# Alaportti kiinni: kuva kesken työnnön.
	await _wait(g, func() -> bool: return not g.busy())
	g.set_move(1.0)
	await _wait(g, func() -> bool: return float(g.state().x) > 6.5, 1200)
	g.set_move(0.0)
	await _frames(2)
	g.press("interact")
	await _wait(g, func() -> bool: return float(g.state().gate[1]) < 0.55, 900)
	await _snap("alaportti_tyonto")
	var mp: Vector3 = g.me().position
	await _close(g, "lahi_tyonto", mp + Vector3(2.6, 1.9, 2.4), mp + Vector3(0.4, 0.9, -0.3))
	mp = g.me().position
	await _close(g, "lahi_tyonto_ylta", mp + Vector3(0.3, 5.0, 0.05), mp + Vector3(0.3, 0, 0))
	g.set_hud(false)
	await _frames(2)
	await _snap("alaportti_tyonto_ilman")
	g.set_hud(true)
	await _wait(g, func() -> bool: return not g.busy(), 1500)
	_ok(float(g.state().gate[1]) == 0.0, "alaportti kiinni")
	# Yläluukku auki: kammio täyttyy.
	await _wait(g, func() -> bool: return not g.busy())
	g.set_move(-1.0)
	await _wait(g, func() -> bool: return float(g.state().x) < -6.5, 1200)
	g.set_move(0.0)
	await _frames(2)
	g.press("jump")
	await _wait(g, func() -> bool: return float(g.state().sl[0]) > 0.5 and float(g.state().sl[0]) < 0.95, 900)
	await _snap("luukku_veivaus")
	mp = g.me().position
	await _close(g, "lahi_vipu", mp + Vector3(2.4, 2.0, 2.2), mp + Vector3(-0.4, 1.0, -0.4))
	await _close(g, "lahi_vipu_sivu", mp + Vector3(-0.2, 1.5, 3.4), mp + Vector3(-0.4, 1.0, -0.4))
	await _wait(g, func() -> bool: return float(g.state().level) > Game.Y_LO + 1.0, 1500)
	_ok(float(g.state().sl[0]) == 1.0 and float(g.state().level) > Game.Y_LO + 0.9, "yläluukku auki ja pinta nousee (%.2f)" % float(g.state().level))
	await _snap("tayttyy")
	await _wait(g, func() -> bool: return is_equal_approx(float(g.state().level), Game.Y_UP), 1500)
	_ok(is_equal_approx(float(g.state().level), Game.Y_UP), "kammio yläveden tasossa")
	# Yläportti auki, vene sisään.
	await _do(g, 0, "interact")
	_ok(float(g.state().gate[0]) == 1.0, "yläportti aukeaa tasapinnalla")
	await _wait(g, func() -> bool: return String(g.state().boats[0][0]) == "sisaan" and float(g.state().boats[0][1]) > -9.0, 2500)
	await _snap("vene_portissa")
	# Portti ei sulkeudu veneen päälle.
	var v0: int = g.state().virheet
	g.press("interact")
	await _frames(4)
	_ok(float(g.state().gate[0]) == 1.0 and int(g.state().virheet) == v0, "portti ei sulkeudu veneen päälle (ei virhettä)")
	await _wait(g, func() -> bool: return String(g.state().boats[0][0]) == "kammiossa", 3000)
	_ok(String(g.state().boats[0][0]) == "kammiossa", "vene kammiossa")
	await _snap("vene_kammiossa")
	await _close(g, "lahi_kammio", Vector3(4.0, 2.4, 4.6), Vector3(0.5, -1.0, 0))
	# Yläportti kiinni; virhe 3: molemmat luukut auki.
	await _do(g, 0, "interact")
	_ok(float(g.state().gate[0]) == 0.0, "yläportti kiinni veneen takana")
	await _do(g, 1, "jump")
	await _wait(g, func() -> bool: return int(g.state().virheet) == 3, 900)
	_ok(int(g.state().virheet) == 3, "molemmat luukut auki: virhe (virheet %d)" % int(g.state().virheet))
	await _snap("lapivirtaus")
	await _do(g, 0, "jump")
	_ok(float(g.state().sl[0]) == 0.0, "yläluukku kiinni")
	await _wait(g, func() -> bool: return float(g.state().level) < Game.Y_UP - 1.1, 1500)
	await _snap("laskee")
	var by: float = g._boats[0].node.position.y
	_ok(absf(by - float(g.state().level)) < 0.05, "vene laskee veden mukana (vene %.2f, pinta %.2f)" % [by, float(g.state().level)])
	await _wait(g, func() -> bool: return is_equal_approx(float(g.state().level), Game.Y_LO), 1500)
	await _do(g, 1, "interact")
	_ok(float(g.state().gate[1]) == 1.0, "alaportti auki, vene lähtee")
	await _wait(g, func() -> bool: return float(g.state().boats[0][1]) > 14.0, 3000)
	await _snap("vene_ulos")
	await _wait(g, func() -> bool: return int(g.state().bi) == 1, 3000)
	_ok(int(g.state().bi) == 1, "ensimmäinen vene sulutettu, toinen lähtee laiturista")
	# Toinen vene ylös.
	await _wait(g, func() -> bool: return String(g.state().boats[1][0]) == "kammiossa", 4000)
	_ok(String(g.state().boats[1][0]) == "kammiossa", "toinen vene kammiossa")
	await _snap("vene2_kammiossa")
	await _do(g, 1, "interact")
	await _do(g, 1, "jump")
	_ok(float(g.state().gate[1]) == 0.0 and float(g.state().sl[1]) == 0.0, "alaportti ja alaluukku kiinni")
	await _do(g, 0, "jump")
	await _wait(g, func() -> bool: return is_equal_approx(float(g.state().level), Game.Y_UP), 1500)
	await _snap("vene2_ylhaalla")
	await _do(g, 0, "interact")
	await _wait(g, func() -> bool: return float(g.state().boats[1][1]) < -12.0, 3000)
	await _snap("vene2_ulos")
	await _wait(g, func() -> bool: return bool(g.state().lopussa), 3000)
	_ok(bool(g.state().lopussa), "näytös loppui")
	await _frames(30)
	await _snap("loppu")
	var r: Dictionary = g.result()
	print("SU tulos ", r)
	_ok(int(r.veneet) == 2 and int(r.virheet) == 3 and String(r.arvosana) != "Kiitettävä", "tulos: 2 venettä, 3 virhettä, ei kiitettävä (%s)" % String(r.arvosana))
	await _wait(g, func() -> bool: return not g.busy(), 2000)
	g.press("interact")
	await _frames(6)
	_ok(main._sulku_game == null and main.state != "minigame", "paluu kaupunkiin (tila %s)" % main.state)
	_ok(is_equal_approx(main.money, raha0 + float(r.palkka)), "palkka %d mk (%.0f -> %.0f)" % [int(r.palkka), raha0, main.money])
	_ok(main.clock_min >= kello0 + 10.0 and main.clock_min < kello0 + 90.0, "kello eteni näytöksen ajan (%.0f -> %.0f)" % [kello0, main.clock_min])
	_ok(main._sulku_day == main.day, "päiväraja tallessa")
	print("SU viesti: ", main._msg.text)
	await _frames(4)
	await _snap("paluu")
	main._on_kajaani_acted("sulku")
	await _frames(3)
	_ok(main._sulku_game == null and main._msg.text.contains("huomenna"), "toinen kerta samana päivänä estetty")

	# --- Keskeytys.
	main._sulku_day = -1
	main.clock_min = 13.0 * 60.0
	raha0 = main.money
	main._on_kajaani_acted("sulku")
	await _frames(6)
	g = main._sulku_game
	_ok(g != null, "uusi näytös")
	if g != null:
		g.quit()
		await _frames(6)
		_ok(main._sulku_game == null and main._msg.text.contains("kesken") and is_equal_approx(main.money, raha0), "keskeytys ilman palkkaa")

	# --- Aikaraja: näytös loppuu, vaikka veneet ovat kesken.
	main._sulku_day = -1
	main._start_sulku(true)
	await _frames(6)
	g = main._sulku_game
	if g != null:
		g.set_time(Game.MAX_S - 0.5)
		await _wait(g, func() -> bool: return bool(g.state().lopussa), 600)
		_ok(bool(g.state().lopussa) and String(g.result().arvosana) == "Välttävä", "aikaraja: välttävä")
		g.quit()
		await _frames(6)

	# --- Botti sulkee molemmat veneet.
	main._sulku_day = -1
	var maine0: float = main.maine
	main._start_sulku(true)
	await _frames(4)
	g = main._sulku_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		var shot := false
		var n := 0
		while is_instance_valid(g) and res.is_empty() and n < 40000:
			await get_tree().process_frame
			n += 1
			if not shot and is_instance_valid(g) and int(g.state().bi) == 1 and String(g.state().boats[1][0]) == "sisaan":
				shot = true
				await _snap("botti")
		print("SU botti: ", res)
		_ok(not res.is_empty() and int(res.get("veneet", 0)) == 2 and int(res.get("virheet", 9)) == 0, "botti sulkee molemmat veneet virheittä")
		_ok(String(res.get("arvosana", "")) == "Kiitettävä" and float(res.get("aika", 999.0)) < Game.KIITETTAVA_S - 10.0 and main.maine >= maine0 + 2.0 - 0.01,
			"botti kiitettävä ajassa %.0f s (raja %.0f)" % [float(res.get("aika", 0.0)), Game.KIITETTAVA_S])
	await _frames(6)
	print("SU VALMIS vikoja=%d" % vikoja)
