extends "res://scripts/rikos/osa.gd"
## Lomamiehet (#54, Kainuun prikaati): Hoikankankaan varuskunnassa on ollut varusmiehiä vuodesta 1962, ja Kainuun
## tykistörykmentti perustettiin 1.1.1990. Perjantai-iltapäivänä klo 13.30–17.20 Kajaanin asemalaiturilla odottaa
## seitsemän lomalle lähtevää varusmiestä palvelusasussa, baretit päässä ja kantolaukut jaloissa, illan Oulun junaa
## (17.20, main.gd JUNAT["vaala"]). Alokas Kemppaiselta (keksitty) on baretti hukassa: ilman sitä ei lähdetä lomalle.
## Baretti on yhdessä kolmesta paikasta (aseman oven vieressä kummallakin puolella tai laiturin päässä); E nostaa sen,
## ja Kemppainen saa sen takaisin. Kiitos ja kerran maine +1, ei rahaa. Lauantaina klo 11–20 Mantan Grillin jonossa on
## kaksi varusmiestä (kajaani.gd manta_jono). Sävy kunnioittava ja leppoisa. Varusmiesten määrä kasvoi vasta 1998, eikä
## pelissä ole vuotta, joten porukka on pieni. Osa käyttää rikos-osien rajapintaa kuten pilluralli (osa.gd).
## Kehys: porukan juuri laiturin pinnalla, -Z = asemarakennukselle päin, +X = laiturin suunta.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const AUKI := Vector2(13 * 60 + 30, 1040.0)
const PERJANTAI := 4
const LAUANTAI := 5
const JONO_AUKI := Vector2(11 * 60, 20 * 60)
const PUHE_R := 2.4
const NOSTO_R := 1.4
const NAKYY_R := 180.0
const VALI_LAITURI := 19.0  # porukan keskikohta junaan nousun kohdasta laituria pitkin (kohde "laituri" r 9)
const MAINE := 1.0
const PAITA := Color(0.42, 0.44, 0.34)  # palvelusasu (sama sävy kuin varuskunnan vartiomiehellä, retki_varuskunta.gd)
const HOUSUT := Color(0.29, 0.31, 0.23)
const BARETTI_VARI := Color(0.2, 0.31, 0.16)  # jääkärinvihreä

## Porukka: [paikka (juuren kehys), kasvot (suunta), hiusväri, pituus, kantolaukku: "" / "maa" / "olka"]. 0 = Kemppainen.
const PORUKKA := [
	[Vector3(0.0, 0, -0.6), Vector3(0, 0, -1), Color(0.75, 0.6, 0.35), 1.78, "maa"],
	[Vector3(-1.6, 0, 0.2), Vector3(0.6, 0, 0.8), Color(0.3, 0.22, 0.15), 1.84, "olka"],
	[Vector3(-0.7, 0, 1.1), Vector3(-0.2, 0, -1), Color(0.15, 0.12, 0.1), 1.75, "maa"],
	[Vector3(-2.4, 0, 1.2), Vector3(1, 0, -0.3), Color(0.55, 0.45, 0.3), 1.8, ""],
	[Vector3(2.0, 0, 0.6), Vector3(-0.3, 0, -1), Color(0.35, 0.28, 0.2), 1.72, "maa"],
	[Vector3(3.0, 0, 1.3), Vector3(-1, 0, -0.2), Color(0.8, 0.7, 0.45), 1.86, "olka"],
	[Vector3(2.6, 0, -0.5), Vector3(0, 0, 1), Color(0.25, 0.2, 0.15), 1.7, ""],
]
const HELLO_EKA := "Iltapäivää. Siis, moi. Alokas Kemppainen, Kainuun prikaatista. Eka loma kahdeksaan viikkoon, ja mun baretti on hukassa."
const HELLO_ETSII := ["Löytyikö? Juna lähtee 17.20.", "Kaverit sanoo, että mennään ilman. Ei mennä. Sotilaspoliisi kattoo just päähinettä."]
const HELLO_OK := ["Kiitos vielä. Äiti ei ikinä usko, että joku siviili pelasti mun loman.", "Nyt kelpaa lähteä. Kontiomäellä vaihto, Oulussa koti."]
const PYYNTO := "Mä kävin aseman ovella tupakalla, ja sit laiturin päässä kattomassa, joko juna tulee. Jossain siinä se putos. Ilman barettia ei lähetä lomalle: jos sotilaspoliisi bongaa laiturilla, se on paluu kasarmille."
const KIITOS := "Kemppainen painaa baretin päähän ja oikaisee sen kaverin näyttäessä peukkua.\n\"Kiitos. Oikeesti. Mä oon sulle velkaa. Äiti odottaa Oulussa lihakeiton kanssa.\""
const LINES := [
	"Hoikankankaalla on ollut varusmiehiä vuodesta 1962. Meidän tupa on vanhimmassa kasarmissa, ja patterit kolisee koko yön.",
	"Tykistörykmentti on uus juttu, kuulemma vuodelta 1990. Mää oon tykkimies, mut toistaseks oon lähinnä kuorinut perunoita.",
	"Perjantaina koko asema on täynnä vihreää. Konnari tietää, ketkä nukahtaa Kontiomäen kohdalla.",
	"Leirillä satoi kolme päivää putkeen. Nyt mää syön äidin lihakeittoa ja nukun kakstoista tuntia.",
	"Kantolaukussa on likaset vaatteet ja Kainuun Sanomat. Mitään muuta ei mahtunu.",
]
const HUUTO := "Hei! Ootko nähny barettia? Vihreää?"

var tavattu := false
var pyynto_day := -1
var loyto_day := -1  # baretti nostettu (pelaajalla)
var palautus_day := -1
var palautukset := 0

var _v: Dictionary = {}  # juuri, hahmot, baretti maassa, Kemppaisen baretti, kupla
var _jono: Array = []  # Mantan jonon varusmiehet
var _paikka_i := 0  # baretin paikka tänään (0..2)
var _paikka_day := -1
var _huuto_t := 0.0
var _deck: Array = []


func _init() -> void:
	talkers = ["lomamies"]


func paikalla() -> bool:
	return game._weekday() == PERJANTAI and game._between(game.clock_min, AUKI)


func jonossa() -> bool:
	return game._weekday() == LAUANTAI and game._between(game.clock_min, JONO_AUKI)


## Porukan paikka kajaani.gd:n kehyksessä: [paikka, laiturin suunta, raiteelle] tai [] (laituria ei ole).
static func paikka(k: Node3D) -> Array:
	if k.platform_board == Vector3.ZERO or k.platform_seg.size() < 2:
		return []
	var a: Vector3 = k.platform_seg[0]
	var b: Vector3 = k.platform_seg[1]
	var along := Vector3(b.x - a.x, 0, b.z - a.z)
	var seg := along.length()
	along = along / maxf(seg, 0.001)
	var bu: float = (k.platform_board - a).dot(along)
	var u := bu + VALI_LAITURI if seg - bu > bu else bu - VALI_LAITURI
	u = clampf(u, 4.0, seg - 4.0)
	var at := a + along * u - (k.platform_dir as Vector3) * 0.3
	return [Vector3(at.x, a.y + (b.y - a.y) * u / maxf(seg, 0.001), at.z), along, k.platform_dir]


## Baretin mahdolliset paikat (kajaani.gd:n kehys): aseman oven kummallakin puolella 4,5 m (aseman kohteen säde 3 m)
## ja laiturilla porukan takana 8 m (kauempana junaan nousun kohdasta).
func baretin_paikat(k: Node3D) -> Array:
	var out: Array = []
	if k.spots.has("asema"):
		var door: Vector3 = k.spots.asema[0]
		var sc: Vector2 = k._station_center()
		var ulos := Vector2(door.x - sc.x, door.z - sc.y).normalized()
		var sivu := ulos.orthogonal()
		for sd: float in [-1.0, 1.0]:
			var q := Vector2(door.x, door.z) + sivu * sd * 4.5 + ulos * 0.8
			out.append(Vector3(q.x, k.h(q.x, q.y), q.y))
	var pk := paikka(k)
	if not pk.is_empty():
		var c: Vector3 = pk[0]
		var bu: float = (k.platform_board - c).dot(pk[1] as Vector3)
		var dirn: Vector3 = -(pk[1] as Vector3) if bu > 0.0 else (pk[1] as Vector3)  # poispäin junaan nousun kohdasta
		out.append(c + dirn * 8.0)
	return out


# --- Rakennus ------------------------------------------------------------------------------------------------

func _rakenna(k: Node3D) -> void:
	var pk := paikka(k)
	if pk.is_empty():
		return
	var root := Node3D.new()
	root.name = "Lomamiehet"
	k.add_child(root)
	root.position = pk[0]
	root.rotation.y = B.yaw_to(-(pk[2] as Vector3))
	var hahmot: Array = []
	var bodies := StaticBody3D.new()
	root.add_child(bodies)
	var kemp_baretti: Node3D
	for i in PORUKKA.size():
		var d: Array = PORUKKA[i]
		var lk := {"shirt": PAITA, "pants": HOUSUT, "shoes": Color(0.08, 0.08, 0.08), "hair": "Hair_Buzzed",
			"hair_color": d[2], "height": d[3]}
		if i == 0:
			lk["kuka"] = "kemppainen"  # alokas Kemppainen (hahmot[0]) saa kasvot (ilmeet.gd)
		var ch := Looks.make(root, lk)
		ch.position = d[0]
		ch.rotation.y = B.yaw_to(d[1])
		ch.play("Idle_Talking" if i in [1, 2, 4] else "Idle", 0.0)
		ch.anim.advance(randf() * 2.0)
		var br := Looks.add_beret(ch, BARETTI_VARI)
		if i == 0:
			kemp_baretti = br
		match d[4]:
			"maa":
				var kl := kantolaukku(root)
				# Hahmon oikealla sivulla pitkittäin (laukun pituus X -> hahmon etusuunta), reuna 0,4 m jaloista.
				kl.position = (d[0] as Vector3) + Vector3(0.6, 0, 0.1).rotated(Vector3.UP, ch.rotation.y)
				kl.rotation.y = ch.rotation.y + PI / 2.0
				bodies.add_child(B.box_shape(Vector3(0.62, 0.34, 0.62), kl.position + Vector3(0, 0.17, 0)))
			"olka":
				var kl := kantolaukku(null)
				kl.rotation = Vector3(0, PI / 2.0, 0.25)
				ch.attach("spine_03", kl, Vector3(0.0, -0.05, 0.25))
		bodies.add_child(B.box_shape(Vector3(0.5, 1.75, 0.4), (d[0] as Vector3) + Vector3(0, 0.88, 0)))
		hahmot.append(ch)
	var maassa := baretti()
	maassa.name = "BarettiMaassa"
	k.add_child(maassa)
	var kupla := B.bubble(hahmot[0], Vector3(0, 2.1, 0))
	_v = {"root": root, "hahmot": hahmot, "body": bodies, "layer": bodies.collision_layer, "maassa": maassa,
		"kemp_baretti": kemp_baretti, "kupla": kupla}


## Baretti maahan ja reppuun (Looks.beret): tummanvihreä huopa, nahkareunus ja kokardi. Juuri reunuksen alareunassa.
static func baretti() -> Node3D:
	return Looks.beret(BARETTI_VARI)


## Kantolaukku (vihreä armeijan kassi): lieriö kyljellään, tummempi pohja, nyörisuu ja olkahihna. Juuri maassa,
## pituus X-akselilla. parent null = palautetaan irrallisena (olalle kiinnitettäväksi).
static func kantolaukku(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	if parent != null:
		parent.add_child(n)
	var col := Color(0.32, 0.36, 0.24)
	B.mesh(n, B.cyl(0.17, 0.17, 0.62, 14), Vector3(0, 0.17, 0), col, Vector3(0, 0, 90))
	B.mesh(n, B.cyl(0.172, 0.172, 0.05, 14), Vector3(-0.29, 0.17, 0), col.darkened(0.35), Vector3(0, 0, 90))  # pohja
	B.mesh(n, B.cyl(0.12, 0.17, 0.06, 14), Vector3(0.33, 0.17, 0), col.lightened(0.08), Vector3(0, 0, 90))  # nyörisuu
	B.mesh(n, B.cyl(0.015, 0.015, 0.12, 6), Vector3(0.38, 0.17, 0), Color(0.15, 0.14, 0.1), Vector3(0, 0, 90))  # nyöri
	B.mesh(n, B.boxm(Vector3(0.5, 0.012, 0.045)), Vector3(0, 0.345, 0), Color(0.18, 0.2, 0.14))  # hihna
	for sx: float in [-0.12, 0.12]:
		B.mesh(n, B.boxm(Vector3(0.004, 0.3, 0.3)), Vector3(sx, 0.17, 0), col.darkened(0.15))  # ompeleet
	return n


func _rakenna_jono(k: Node3D) -> void:
	_jono = []
	for q: Array in k.manta_jono:
		var ch := Looks.make(k, {"shirt": PAITA, "pants": HOUSUT, "shoes": Color(0.08, 0.08, 0.08), "hair": "Hair_Buzzed",
			"hair_color": Color(0.4, 0.3, 0.2), "height": 1.8})
		ch.position = q[0]
		ch.rotation.y = q[1]
		ch.play("Idle", 0.0)
		ch.anim.advance(randf() * 2.0)
		Looks.add_beret(ch, BARETTI_VARI)
		_jono.append(ch)


func _nayta(on: bool) -> void:
	if _v.is_empty() or not is_instance_valid(_v.root):
		return
	(_v.root as Node3D).visible = on
	(_v.body as StaticBody3D).collision_layer = _v.layer if on else 0
	var d: int = game.day
	(_v.maassa as Node3D).visible = on and pyynto_day == d and loyto_day != d
	(_v.kemp_baretti as Node3D).visible = palautus_day == d


# --- Logiikka ------------------------------------------------------------------------------------------------

func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if not _v.is_empty() and not is_instance_valid(_v.root):
		_v = {}
	if _jono.is_empty() and not k.manta_jono.is_empty():
		_rakenna_jono(k)
	var lauantai := jonossa()
	for ch: Node3D in _jono:
		if is_instance_valid(ch):
			ch.visible = lauantai
	var on := paikalla()
	if on and _v.is_empty():
		_rakenna(k)
	if _v.is_empty():
		return
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.global_position if k.riding else w.global_position
	var nakyy := on and (_v.root as Node3D).global_position.distance_to(wp) < NAKYY_R
	_nayta(nakyy)
	if not nakyy:
		return
	var d: int = game.day
	if _paikka_day != d:
		_paikka_day = d
		var pt := baretin_paikat(k)
		# Paikka ja kierto päivästä, ei arpana: tallennuksesta jatkettaessa baretti on samassa kohdassa (V-258).
		var hv: int = hash("lomamiehet_baretti_%d" % d)
		_paikka_i = posmod(hv, maxi(pt.size(), 1))
		if not pt.is_empty():
			(_v.maassa as Node3D).position = (pt[_paikka_i] as Vector3) + Vector3(0, 0.008, 0)
			(_v.maassa as Node3D).rotation.y = float(posmod(hv / 7, 360)) / 360.0 * TAU
	var kemp: Node3D = _v.hahmot[0]
	var to := wp - kemp.global_position
	to.y = 0.0
	if to.length() < 8.0:
		kemp.global_rotation.y = lerp_angle(kemp.global_rotation.y, B.yaw_to(to), 0.06)
	var kupla: Label3D = _v.kupla
	_huuto_t -= game.get_process_delta_time()
	if to.length() < 12.0 and _huuto_t <= 0.0 and not tavattu and not game._talk_box.is_open():
		_huuto_t = 10.0
		kupla.text = HUUTO
	elif _huuto_t < 6.5:
		kupla.text = ""
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	# Baretti maassa: E nostaa (ei aseman eikä laiturin kohteen säteellä, ks. baretin_paikat).
	var br: Node3D = _v.maassa
	if br.visible and Vector2(wp.x - br.global_position.x, wp.z - br.global_position.z).length() < NOSTO_R:
		game._hint.text = "%s Nosta baretti" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			nosta()
		return
	if to.length() < PUHE_R:
		game._talk_hint("lomamies", kemp, true)


func nosta() -> void:
	loyto_day = game.day
	(_v.maassa as Node3D).visible = false
	Sfx.nappi("poiminta")
	game.tilat.first("lomamies_baretti", 0.0)
	game._show_message("Vihreä baretti, tunnus edessä. Kemppaisen nimi on kirjoitettu kuulakärjellä sisäreunaan.", 3.5)
	if game.kajaani != null:
		game.kajaani.block_interact()


# --- Puhe ----------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != "lomamies":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("lomamies_tavattu", 0.0)
	if not _v.is_empty():
		(_v.kupla as Label3D).text = ""
		(_v.hahmot[0] as Node3D).play("Idle_Talking", 0.3)
	if eka:
		return HELLO_EKA
	if palautus_day == game.day:
		return HELLO_OK.pick_random()
	return HELLO_ETSII.pick_random() if pyynto_day == game.day else HELLO_EKA


func options(who: String, o: Array) -> void:
	if who != "lomamies":
		return
	var d: int = game.day
	if palautus_day != d:
		if pyynto_day != d:
			o.append(game._opt("lm_missa", "Missä näit sen viimeksi?", true, "", true))
		else:
			o.append(game._opt("lm_anna", "Anna baretti", loyto_day == d, "Baretti on vielä hukassa: aseman ovi tai laiturin pää", loyto_day == d))
	o.append(game._opt("lm_juttu", "Miltä armeija maistuu?"))


func choose(id: String) -> bool:
	if not id.begins_with("lm_"):
		return false
	var d: int = game.day
	match id:
		"lm_missa":
			pyynto_day = d
			game.tilat.first("lomamies_pyynto", 0.0)
			_nayta(true)
			game._talk_box.reply(PYYNTO, game._talk_options(), "Etsi baretti aseman oven vierestä tai laiturin päästä. Juna lähtee 17.20.")
		"lm_anna":
			palautus_day = d
			palautukset += 1
			Sfx.play("cloth", -4.0)
			_nayta(true)
			var info := ""
			if game.tilat.first("lomamies_palautus", 0.3):
				game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
				game.mielihyva = clampf(game.mielihyva + 1.0, 0.0, 100.0)
				info = "Maine +%d." % int(MAINE)
			game.tilat.add("moraali", 0.1)
			for i in range(1, (_v.hahmot as Array).size()):
				(_v.hahmot[i] as Node3D).play("Idle_Talking", 0.3)
			game._talk_box.reply(KIITOS, game._talk_options(), info)
		"lm_juttu":
			if _deck.is_empty():
				_deck = range(LINES.size())
				_deck.shuffle()
			game._talk_box.reply(LINES[_deck.pop_front()], game._talk_options(), "")
	return true


func tavarat() -> Array:
	if loyto_day == game.day and palautus_day != game.day:
		return [["baretti", "Vihreä baretti", "Alokas Kemppaisen baretti. Hän odottaa asemalaiturilla, juna lähtee 17.20."]]
	return []


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_lomamiehet", "tila", {"tavattu": 1 if tavattu else 0, "pyynto_day": pyynto_day, "loyto_day": loyto_day,
		"palautus_day": palautus_day, "palautukset": palautukset})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_lomamiehet", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	pyynto_day = d.get("pyynto_day", -1)
	loyto_day = d.get("loyto_day", -1)
	palautus_day = d.get("palautus_day", -1)
	palautukset = d.get("palautukset", 0)


# --- Testi: --scene=lomamiehet -------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA lomamiehet: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://lomamiehet%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("LM kuva " + path)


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
	w.position = Vector3(l.x, maxf(k.h(l.x, l.z), l.y) + 0.3, l.z)
	var d := look_at - at
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func testi(_arg: String) -> void:
	_vikoja = 0
	tavattu = false
	pyynto_day = -1
	loyto_day = -1
	palautus_day = -1
	game.tilat.firsts.erase("lomamies_palautus")
	game.day = 5  # perjantai
	game.clock_min = 12.0 * 60.0
	game.maine = 10.0
	game._ensure_kajaani()
	var k: Node3D = game.kajaani
	k.ensure_built()
	game._enter_kajaani()
	game._msg.text = ""
	await _tf(10)
	var pk := paikka(k)
	if pk.is_empty():
		_vika("laituria ei löytynyt")
		return
	var c: Vector3 = pk[0]
	var dl := Vector2(c.x - k.platform_board.x, c.z - k.platform_board.z).length()
	print("LM paikka %s, laiturista %.1f m" % [c.round(), dl])
	if dl - 3.5 < 9.0 + PUHE_R:
		_vika("porukka liian lähellä junaan nousun kohtaa (%.1f m)" % dl)
	# Aikaikkuna.
	if paikalla():
		_vika("paikalla perjantaina klo 12")
	game.clock_min = 17.0 * 60.0 + 30.0
	if paikalla():
		_vika("paikalla junan lähdön jälkeen")
	game.day = 4
	game.clock_min = 15.0 * 60.0
	if paikalla():
		_vika("paikalla torstaina")
	game.day = 5
	if not paikalla():
		_vika("ei paikalla perjantaina klo 15")
	# Baretin paikat: ei kajaanin kohteen eikä laiturin säteellä.
	var pt := baretin_paikat(k)
	print("LM baretin paikkoja %d" % pt.size())
	if pt.size() != 3:
		_vika("baretin paikkoja %d, pitäisi olla 3" % pt.size())
	for q: Vector3 in pt:
		var dlq := Vector2(q.x - k.platform_board.x, q.z - k.platform_board.z).length()
		var osuu := ""
		for id: String in k.spots:
			var sp: Array = k.spots[id]
			if Vector2(q.x - (sp[0] as Vector3).x, q.z - (sp[0] as Vector3).z).length() < float(sp[2]) + NOSTO_R:
				osuu = id
		print("LM baretti %s: laiturista %.1f m, kohde '%s'" % [q.round(), dlq, osuu])
		if dlq < 9.0 + NOSTO_R or osuu != "":
			_vika("baretin paikka %s osuu kohteeseen '%s' tai laiturin säteelle" % [q.round(), osuu])
	var cw: Vector3 = k.to_global(c)
	var fwd: Vector3 = k.global_transform.basis * (-(pk[2] as Vector3))
	var alo: Vector3 = k.global_transform.basis * (pk[1] as Vector3)
	await _siirra(cw + fwd * 4.0, cw)
	await _tf(6)
	if _v.is_empty() or not (_v.root as Node3D).visible:
		_vika("porukkaa ei näy")
		return
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in _v.hahmot:
		lapi += Asento.solids(ch, _v.root, 2.0)
	print("LM läpimenot %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	await _lahikuva("_01_laituri", cw + fwd * 10.0 + alo * 7.0 + Vector3(0, 5.0, 0), cw + Vector3(0, 1.0, 0), 50.0)
	await _lahikuva("_02_porukka", cw + fwd * 4.5 + alo * 1.0 + Vector3(0, 1.7, 0), cw + Vector3(0, 1.2, 0.0), 50.0)
	var kemp: Node3D = _v.hahmot[0]
	await _lahikuva("_03_baretit", kemp.global_position + fwd * 1.6 + alo * 1.4 + Vector3(0, 1.8, 0), kemp.global_position + alo * 1.0 + Vector3(0, 1.5, 0), 40.0)
	await _kuva("_04_pelikamera")
	game._talk_open("lomamies", kemp)
	await _tf(8)
	await _kuva("_05_tervehdys")
	game._talk_choose("lm_missa")
	await _tf(6)
	for o: Dictionary in game._talk_options():
		if o.id == "lm_anna" and o.enabled:
			_vika("baretin voi antaa ennen löytämistä")
	await _kuva("_06_pyynto")
	game._talk_box.close()
	await _tf(6)
	var br: Node3D = _v.maassa
	if not br.visible:
		_vika("baretti ei ole maassa pyynnön jälkeen")
	var bp: Vector3 = br.global_position
	print("LM baretti paikassa %d %s" % [_paikka_i, bp.round()])
	_paikka_day = -1  # kuin tallennuksesta jatkettaessa: sama päivä, sama paikka (V-258)
	await _tf(4)
	if br.global_position.distance_to(bp) > 0.01:
		_vika("baretin paikka vaihtui uudelleen arvottaessa: %s -> %s" % [bp.round(), br.global_position.round()])
	else:
		print("LM OK baretin paikka pysyy samana päivänä")
	await _lahikuva("_07_baretti_maassa", bp + Vector3(1.2, 1.1, 1.2), bp, 40.0)
	await _siirra(bp + fwd * 0.8, bp)
	await _tf(4)
	print("LM vihje baretilla: '%s'" % game._hint.text)
	if not "baretti" in game._hint.text:
		_vika("baretin nostovihje puuttuu (vihje '%s')" % game._hint.text)
	await _kuva("_08_nosta")
	nosta()
	await _tf(4)
	if tavarat().size() != 1:
		_vika("baretti ei ole repussa")
	await _siirra(cw + fwd * 2.0, kemp.global_position)
	game._talk_open("lomamies", kemp)
	await _tf(6)
	var m0: float = game.maine
	game._talk_choose("lm_anna")
	await _tf(10)
	await _kuva("_09_kiitos")
	game._talk_box.close()
	await _tf(6)
	await _lahikuva("_10_baretti_paassa", kemp.global_position + fwd * 1.5 + alo * 0.6 + Vector3(0, 1.75, 0), kemp.global_position + Vector3(0, 1.6, 0), 35.0)
	print("LM maine %.1f -> %.1f, palautukset %d" % [m0, game.maine, palautukset])
	if absf(game.maine - m0 - MAINE) > 0.01 or not (_v.kemp_baretti as Node3D).visible:
		_vika("palautus ei tuottanut mainetta tai baretti ei ole päässä")
	# Lauantain jono Mantan Grillillä.
	game.day = 6
	game.clock_min = 13.0 * 60.0
	await _tf(3)
	if _jono.size() != 2 or not (_jono[0] as Node3D).visible:
		_vika("lauantain jono puuttuu (%d)" % _jono.size())
	else:
		var jp: Vector3 = (_jono[0] as Node3D).global_position
		var lapi_j := 0
		for ch: Node3D in _jono:
			lapi_j += Asento.solids(ch, k, 2.0)
		print("LM jono läpimenot %d" % lapi_j)
		if lapi_j > 0:
			_vika("jonon läpimenoja %d" % lapi_j)
		var jb: Basis = (_jono[0] as Node3D).global_transform.basis
		await _lahikuva("_11_manta_jono", jp + jb * Vector3(3.5, 2.2, 3.0), jp + jb * Vector3(0, 1.0, -1.5), 50.0)
	game.day = 5
	var cfg := ConfigFile.new()
	save_to(cfg)
	palautukset = 0
	load_from(cfg)
	if palautukset != 1:
		_vika("tallennus ei säilynyt")
	print("LM valmis, vikoja %d" % _vikoja)
