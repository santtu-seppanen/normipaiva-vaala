extends Node
## Lehdenjako Kainuun Sanomien talolta (#111 idea 10): scripts/lehdenjako_game.gd, kajaani.gd spot "lehdenjako",
## main.gd _start_lehdenjako. Ajo: aja.sh scene lehdenjako  (kuvat <polku>_lehdenjako_*.png).
## Tarkistaa: kyltti ja E-paikka Kauppakatu 34:n seinustalla, ei jakoa päivällä, aloitus illalla, paikat (8 tilaajaa,
## 12 laatikkoa ja rappua, 2 koiraa, 4 lätäkköä, kaikki vapaalla maalla ja alle 200 m talolta), lehti tilaajan luukkuun,
## naapurin laatikkoon (väärä), rappuun, jo jaettu, liukastuminen lätäkössä juosten (ei kävellen) ja kastunut lehti,
## koira: kävellen ohi nukkuu, juosten herää ja puree, rauhoittuu kun pysyy poissa, kello 6.00 päättää jaon, palkka
## (ansio), aamu (päivä vaihtuu, kello 8, kävelijä jakelun ovella), botin läpipeluu (8/8, 30 mk) ja keskeytys.

const Game := preload("res://scripts/lehdenjako_game.gd")

var main
var vikoja := 0
var fc: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LJ OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_lehdenjako_" + suffix + ".png")
	return "user://lehdenjako_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: piirto päällä vain kuvan ajan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	if not piirto:
		await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix)


## Kuva vapaalla kameralla (Kajaanin kehys) ilman käyttöliittymää.
func _free(g, suffix: String, pos: Vector3, target: Vector3) -> void:
	var K = main.kajaani
	if g != null:
		g.set_hud(false)
	fc.look_at_from_position(K.to_global(pos), K.to_global(target), Vector3.UP if absf((target - pos).normalized().y) < 0.95 else Vector3.FORWARD)
	fc.current = true
	await _frames(4)
	await _snap(suffix)
	K.walker.activate_camera()
	if g != null:
		g.set_hud(true)


func _put(p: Vector3, face := Vector3.INF) -> void:
	var W = main.kajaani.walker
	W.position = p + Vector3(0, 0.3, 0)
	W.velocity = Vector3.ZERO
	if face != Vector3.INF:
		W.rotation.y = atan2(-(face.x - p.x), -(face.z - p.z))


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["lehdenjako", "lehdenjako_kaikki"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var K = main.kajaani
	fc = Camera3D.new()
	fc.far = 2000.0
	fc.fov = 55.0
	main.add_child(fc)
	_ok(K.spots.has("lehdenjako"), "E-paikka Kainuun Sanomien talolla")
	if not K.spots.has("lehdenjako"):
		return
	var at: Vector3 = K.spots.lehdenjako[0]
	K.enter_at(at, 0.0)
	await _frames(20)
	print("LJ paikka %s, vihje '%s', katu '%s'" % [at.round(), K.hint, K.street_name(K.to_global(at))])
	_ok(K.hint.contains("Kainuun Sanomat"), "jakelun vihje")
	_ok(absf(K.walker.position.y - at.y) < 0.6, "kävelijä seisoo kadulla kyltin edessä")
	var ks: Dictionary = Game.site(K, Game.KS_ADDR)
	var w3 := Vector3((ks.wall as Vector2).x, at.y, (ks.wall as Vector2).y)
	var o3 := Vector3((ks.out as Vector2).x, 0, (ks.out as Vector2).y)
	_put(at, w3)
	await _free(null, "kyltti", w3 + o3 * 7.0 + Vector3(0, 1.8, 0) + o3.cross(Vector3.UP) * 2.0, w3 + Vector3(0, 1.6, 0))
	await _free(null, "talo", w3 + o3 * 26.0 + Vector3(0, 9.0, 0), w3 + Vector3(0, 5.0, 0))
	K.block_interact()

	# --- Päivällä ei jakoa.
	main.clock_min = 13.0 * 60.0
	main._on_kajaani_acted("lehdenjako")
	await _frames(3)
	_ok(main._lehti_game == null and main._msg.text.contains("klo 21"), "ei jakoa päivällä ('%s')" % main._msg.text)

	# --- Jako käsin ohjattuna.
	main.clock_min = 21.5 * 60.0
	var raha0: float = main.money
	var paiva0: int = main.day
	main._on_kajaani_acted("lehdenjako")
	await _frames(8)
	var g = main._lehti_game
	_ok(main.state == "minigame" and g != null, "jako alkoi (tila %s)" % main.state)
	if g == null:
		return
	g.auto = true
	g.test_speed = 0.0
	var W = K.walker
	_ok(W.controls_enabled and W.visible, "kävelijä on pelaajan ohjattavissa")
	var bx: Array = g.boxes()
	var subs: Array = bx.filter(func(b: Dictionary) -> bool: return bool(b.tilaaja))
	print("LJ paikat: laatikoita ja rappuja %d, tilaajia %d, koiria %d, lätäköitä %d" % [bx.size(), subs.size(), g.dogs().size(), g.puddles().size()])
	_ok(subs.size() == 8 and bx.size() == 12 and g.dogs().size() == 2 and g.puddles().size() == 4, "8 tilaajaa, 12 laatikkoa ja rappua, 2 koiraa, 4 lätäkköä")
	var kaukana := 0.0
	var tukossa := 0
	for b: Dictionary in bx:
		var st: Vector3 = b.stand
		kaukana = maxf(kaukana, Vector2(st.x - at.x, st.z - at.z).length())
		if not K._no_building(Vector2(st.x, st.z), 0.5) or K.is_water(st.x, st.z):
			tukossa += 1
	var ovia := 0
	for b: Dictionary in subs:
		var st2: Dictionary = Game.site(K, String(Game.TILAAJAT[int(b.idx)].addr))
		if not st2.is_empty():
			ovia += 1
	_ok(ovia == 8, "jokaisella tilaajalla on talon oma ovi (%d/8)" % ovia)
	_ok(tukossa == 0 and kaukana < 200.0, "kaikkien eteen pääsee (tukossa %d), kauimmainen %.0f m" % [tukossa, kaukana])
	await _frames(20)
	await _snap("alku")
	# Jokainen tilaajan paikka edestä ja ylhäältä (pelaaja seisoo edessä).
	for i in subs.size():
		var b: Dictionary = subs[i]
		var p: Vector3 = b.pos
		var o := Vector3((b.out as Vector2).x, 0, (b.out as Vector2).y)
		_put(b.stand, p)
		await _frames(6)
		print("LJ paikka %d %s (%s): %s, katu '%s'" % [i, String(b.addr), String(b.laji), p.round(), K.street_name(K.to_global(b.stand))])
		await _free(g, "paikka%d" % i, p + o * 6.5 + Vector3(0, 2.0, 0) + o.cross(Vector3.UP) * 2.5, p + Vector3(0, 1.1, 0))
		await _free(g, "ylta%d" % i, p + o * 2.0 + Vector3(0, 24.0, 0), p + o * 2.0)

	# --- Lehti tilaajan luukkuun, väärään laatikkoon ja uudelleen.
	var luukku: Dictionary = subs.filter(func(b: Dictionary) -> bool: return String(b.laji) == "luukku" and not TILAA_KOIRA.has(String(b.addr)))[0]
	var naapuri: Dictionary = bx.filter(func(b: Dictionary) -> bool: return not bool(b.tilaaja) and int(b.idx) == int(luukku.idx))[0]
	_put(luukku.stand, luukku.pos)
	await _frames(8)
	_ok(int(g.state().near) == bx.find(luukku), "lähin on tilaajan laatikko (%s)" % String(luukku.addr))
	await _snap("luukulla")
	g.press()
	await _frames(4)
	_ok(int(g.state().jaettu) == 1 and int(g.state().papers) == 9 and (luukku.paper as Node3D).visible, "lehti tilaajan luukkuun")
	var lp: Vector3 = luukku.pos
	var lo := Vector3((luukku.out as Vector2).x, 0, (luukku.out as Vector2).y)
	W.visible = false
	var mid: Vector3 = (lp + (naapuri.pos as Vector3)) * 0.5
	await _free(g, "lahi_luukku", mid + lo * 1.5 + Vector3(0, 1.4, 0), mid + Vector3(0, 1.12, 0))
	W.visible = true
	g.press()
	await _frames(3)
	_ok(int(g.state().papers) == 9 and String(g.state().narr).contains("jo jaettu"), "jo jaettuun ei mene toista lehteä")
	_put(naapuri.stand, naapuri.pos)
	await _frames(8)
	_ok(int(g.state().near) == bx.find(naapuri), "naapurin laatikon edessä lähin on naapuri")
	g.press()
	await _frames(4)
	_ok(int(g.state().vaarat) == 1 and int(g.state().papers) == 8 and int(g.state().jaettu) == 1, "naapurin laatikkoon jaettu lehti on väärä")

	# --- Rappu: kävellen lätäkön yli ei liukastu, juosten liukastuu ja lehti kastuu.
	var rappu: Dictionary = subs.filter(func(b: Dictionary) -> bool: return String(b.laji) == "rappu")[0]
	var pud: Dictionary = g.puddles()[0]
	g.test_speed = 2.3
	_put(pud.pos, rappu.pos)
	await _frames(20)
	_ok(int(g.state().slips) == 0, "kävellen lätäkön yli ei liukastu")
	g.test_speed = 5.4
	await _frames(6)
	_ok(int(g.state().slips) == 1 and bool(g.state().wet_next) and W.is_stunned(), "juosten liukastuu ja päällimmäinen lehti kastuu")
	await _frames(20)
	await _snap("liukastui")
	g.test_speed = 0.0
	var n := 0
	while W.is_stunned() and n < 400:
		await get_tree().process_frame
		n += 1
	_put(rappu.stand, rappu.pos)
	await _frames(8)
	_ok(int(g.state().near) == bx.find(rappu), "rapun edessä lähin on rappu (%s)" % String(rappu.addr))
	g.press()
	await _frames(4)
	_ok(int(g.state().jaettu) == 2 and bool(rappu.wet) and not bool(g.state().wet_next), "kastunut lehti rappuun")
	await _snap("rapulla")
	var rp: Vector3 = rappu.pos
	var ro := Vector3((rappu.out as Vector2).x, 0, (rappu.out as Vector2).y)
	await _free(g, "lahi_rappu", rp + ro * 4.2 + Vector3(0, 1.6, 0) + ro.cross(Vector3.UP) * 1.6, rp + Vector3(0, 1.0, 0))

	# --- Koira: kävellen ohi nukkuu, juosten herää ja puree, rauhoittuu.
	var dg: Dictionary = g.dogs()[0]
	var koiratalo: Dictionary = subs.filter(func(b: Dictionary) -> bool: return String(b.laji) == "luukku" and TILAA_KOIRA.has(String(b.addr)))[0]
	var dpos: Vector3 = (dg.root as Node3D).position
	var ken: Vector3 = dg.kennel
	var ko := Vector3((koiratalo.out as Vector2).x, 0, (koiratalo.out as Vector2).y)
	await _free(g, "lahi_koira", dpos + ko * 3.2 + Vector3(0, 1.1, 0) + ko.cross(Vector3.UP) * 1.2, dpos + Vector3(0, 0.3, 0))
	g.test_speed = 2.3
	_put(koiratalo.stand, koiratalo.pos)
	await _frames(30)
	_ok(String(dg.st) == "nukkuu", "kävellen luukulle koira nukkuu (etäisyys %.1f m)" % Vector2(dpos.x - (koiratalo.stand as Vector3).x, dpos.z - (koiratalo.stand as Vector3).z).length())
	await _snap("koira_nukkuu")
	var kello0: float = g.state().kello
	g.test_speed = 5.4
	await _frames(4)
	_ok(String(dg.st) == "hyokkaa" and float(g.state().kello) > kello0 + 1.9, "juoksuaskeliin koira herää ja kello hyppää")
	n = 0
	while int(g.state().bites) == 0 and n < 600:
		await get_tree().process_frame
		n += 1
	_ok(int(g.state().bites) == 1 and W.is_stunned(), "koira puree (ruutuja %d)" % n)
	await _frames(12)
	await _snap("koira_puree")
	var dnow: Vector3 = (dg.root as Node3D).position
	_ok(Vector2(dnow.x - ken.x, dnow.z - ken.z).length() <= Game.CHAIN + 0.05, "koira pysyy ketjun mitassa (%.1f m)" % Vector2(dnow.x - ken.x, dnow.z - ken.z).length())
	await _free(g, "lahi_koira_hereilla", dnow + ko * 5.0 + Vector3(0, 2.6, 0), dnow + Vector3(0, 0.4, 0))
	g.test_speed = 0.0
	_put(ken + ko * 22.0)
	Engine.time_scale = 3.0
	n = 0
	while String(dg.st) != "nukkuu" and n < 3000:
		await get_tree().process_frame
		n += 1
	Engine.time_scale = 1.0
	_ok(String(dg.st) == "nukkuu", "koira rauhoittuu, kun pysyy poissa")
	_put(koiratalo.stand, koiratalo.pos)
	await _frames(10)
	g.press()
	await _frames(4)
	_ok(int(g.state().jaettu) == 3 and String(dg.st) == "nukkuu", "hiipien lehti koiratalon luukkuun")

	# --- Kello 6.00 päättää jaon.
	g.skip_time(Game.DURATION)
	await _frames(6)
	_ok(String(g.state().phase) == "loppu" and not W.controls_enabled, "kello 6.00 päättää jaon")
	await _frames(20)
	await _snap("loppu")
	var r: Dictionary = g.result()
	print("LJ tulos ", r)
	_ok(int(r.jaettu) == 3 and int(r.kastuneet) == 1 and int(r.vaarat) == 1 and not bool(r.ajoissa) and is_equal_approx(float(r.palkka), 3.0 * 2 + 1.5 - 2.0),
		"tulos: 3 jaettu, 1 kastunut, 1 väärä, palkka %.2f" % float(r.palkka))
	g.press_end()
	await _frames(30)
	_ok(main._lehti_game == null and main.state == "in_kajaani", "aamu Kajaanissa (tila %s)" % main.state)
	_ok(main.day == paiva0 + 1 and absf(main.clock_min - main.DAY_START) < 5.0, "päivä vaihtui ja kello on 8 (%d -> %d, %.0f)" % [paiva0, main.day, main.clock_min])
	_ok(is_equal_approx(main.money, raha0 + 5.5), "palkka 5,50 mk (%.2f -> %.2f)" % [raha0, main.money])
	var wp: Vector3 = K.walker.position
	_ok(Vector2(wp.x - at.x, wp.z - at.z).length() < 4.0 and K.walker.controls_enabled and K.walker.visible, "kävelijä jakelun ovella ohjattavissa")
	_ok(not K.busy and K.cars.any(func(c) -> bool: return is_instance_valid(c) and c.visible), "kaupunki palasi päivään (liikenne näkyy)")
	print("LJ viesti: ", main._msg.text)
	await _snap("aamu")

	# --- Botti: kaikki kahdeksan ajoissa.
	raha0 = main.money
	var maine0: float = main.maine
	main._start_lehdenjako(true)
	await _frames(8)
	g = main._lehti_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		n = 0
		while is_instance_valid(g) and res.is_empty() and n < 6000:
			await get_tree().process_frame
			n += 1
			if n == 200:
				await _snap("botti")
		print("LJ botti: ", res)
		_ok(not res.is_empty() and int(res.get("jaettu", 0)) == 8 and bool(res.get("ajoissa", false)) and is_equal_approx(float(res.get("palkka", 0.0)), 30.0),
			"botti: 8/8 ajoissa, palkka 30 mk")
		await _frames(20)
		_ok(is_equal_approx(main.money, raha0 + 30.0) and main.maine >= minf(100.0, maine0 + 2.0) - 0.01, "30 mk ja maine +2")

	# --- Keskeytys.
	raha0 = main.money
	paiva0 = main.day
	main._start_lehdenjako(true)
	await _frames(8)
	g = main._lehti_game
	_ok(g != null, "uusi jako")
	if g != null:
		g.quit()
		await _frames(30)
		_ok(main._lehti_game == null and main.state == "in_kajaani" and main.day == paiva0 + 1 and is_equal_approx(main.money, raha0), "keskeytys: ei palkkaa, aamu tulee silti")
	fc.queue_free()
	await _frames(6)
	print("LJ VALMIS vikoja=%d" % vikoja)


const TILAA_KOIRA := ["Pohjolankatu 35 A", "Välikatu 19 B"]
