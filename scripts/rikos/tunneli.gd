extends "res://scripts/rikos/osa.gd"
## Tunnelivoimala (#49): Koivukoski III:n purkutunneli (n. 3 km kallioon louhittu tunneli kaupungin alta, konesali maan
## alla Petäisenniskassa kartan itäpuolella) purkautuu Ämmäkosken alapuolelle. Purkuaukon paikka on ARVAUS (V-128):
## veden alla noin 100 m Ämmäkosken voimalasta luoteeseen (−499, −1136), pinnassa hienoinen kuohu. Lähin ranta saa
## kyltin (teksti arvaus). Ämmäkosken voimalan maapuolen ovella vahtimestari, joka kertoo työmaasta kerrotaan-muodossa
## (talker "voimalavahti", klo 8–17). Pelin vuosi ei näy: tunneli on "uusi" ja louhinta "kesti pari vuotta".

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const KUOHU := Vector2(-499.0, -1136.0)
const AMMA_O := Vector2(-437.9, -1043.0)  # kajaani.gd AMMA_O: voimalan länsikulma
const AMMA_E1 := Vector2(0.88855, 0.45879)  # lounaissivun suunta
const AMMA_E2 := Vector2(0.45879, -0.88855)  # koilliseen (joelle)
const PAIKALLA := Vector2(8 * 60, 17 * 60)
const NAKYY_R := 260.0
const PUHE_R := 2.4
const KYLTTI_R := 5.0
const EKA := "Päivää. Tästä ei pääse sisään, mutta kysyä saa. Mää vahdin, ettei kukaan eksy konesaliin."
const HELLO := ["No terve taas. Turbiinit pyörii, kaikki hyvin.", "Päivää. Joki on tänään rauhallinen, tunnelista tulee tasaisesti.",
	"Taas kysymään? Hyvä. Harva tätä kysyy."]
const TUNNELI := "Kerrotaan, että kaupungin alle louhittiin kalliotunneli, kolmisen kilometriä. Uusi voimala on " + \
	"maan alla Petäisenniskassa, ja vesi tulee tunnelia pitkin tänne Ämmäkosken alle. Keskustassa kävelet sen päällä etkä huomaa mitään."
const LOUHINTA := "Pari vuotta siinä louhittiin. Kerrotaan, että Kauppakadulla kahvikupit helähti pöydällä, kun panokset " + \
	"laukesi syvällä. Ammattimiehiä oli, eikä tunnelissa sattunut mitään. Siitä ne oli ylpeitä."
const KUOHU_TXT := "Tuo kuohu tuolla luoteessa? Siinä tunnelin vesi nousee jokeen. Aukko on veden alla. Älä mene veneellä " + \
	"lähelle, virta on kovempi kuin näyttää. Siellä on kyltti rannassa."
const VANHA := "Tämä vanha asema on Tarjanteen piirtämä, vuodelta 1917. Uus on maan alla, tää on maan päällä. " + \
	"Kumpikin tekee sähköä, mutta vanhassa on enemmän tunnelmaa."

var tavattu := false
var kuultu := {}  # "tunneli", "louhinta", "kuohu", "vanha" -> true (tallentuu; kaikki = "tunneli_kuultu")

var _root: Node3D
var _mestari: Node3D
var _kupla: Label3D
var _foam: Array = []
var _kyltti: Node3D
var _t := 0.0


func _init() -> void:
	talkers = ["voimalavahti"]


func paikalla() -> bool:
	return game._between(game.clock_min, PAIKALLA)


static func _amma_p(s: float, t: float) -> Vector2:
	return AMMA_O + AMMA_E1 * s + AMMA_E2 * t


func ovi() -> Vector2:
	return _amma_p(11.0, -2.2)  # maapuolen (lounais)seinän edessä


func _rakenna(k: Node3D) -> void:
	_root = Node3D.new()
	_root.name = "Tunnelivoimala"
	k.add_child(_root)
	# Kuohu: pehmeäreunaiset vaaleat laikut (säteittäinen liukuväri läpinäkyväksi), jotka sykkivät ja ajelehtivat
	# virran mukana (tick_kajaani). Vesi on myös läpikuultava, joten render_priority nostaa kuohun sen päälle.
	var wy: float = k.water_y(KUOHU.x, KUOHU.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	var halo := _laikku(k, Color(0.78, 0.86, 0.88, 0.45), 12.0)
	halo.position = Vector3(KUOHU.x, wy + 0.18, KUOHU.y)
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 3.2)
		var f := _laikku(k, Color(0.97, 0.98, 0.98, rng.randf_range(0.55, 0.85)), rng.randf_range(1.2, 3.0))
		f.position = Vector3(KUOHU.x + cos(a) * r, wy + 0.2 + i * 0.004, KUOHU.y + sin(a) * r)
		f.rotation.y = rng.randf() * TAU
		f.set_meta("ph", rng.randf() * TAU)
		f.set_meta("base", f.position)
		f.set_meta("koko", f.scale.x)
		_foam.append(f)
	# Kyltti lähimmälle rannalle: kuljetaan kuohusta voimalaa kohti, kunnes on kuivaa maata, ja vielä 2 m.
	# Lähin kuiva ranta kehittäin (ei voimalan kohdalta: sen alla on vettä ja talo), ja 2 m maalle päin.
	var p := KUOHU
	var dir := Vector2(0, 1)
	var found := false
	var r := 4.0
	while r < 160.0 and not found:
		for a in 48:
			var q := KUOHU + Vector2(cos(a * TAU / 48.0), sin(a * TAU / 48.0)) * r
			if k.is_water(q.x, q.y) or q.distance_to(AMMA_O) < 45.0:
				continue
			p = q
			dir = (q - KUOHU).normalized()
			found = true
			break
		r += 2.0
	p += dir * 2.0
	var gy: float = k.h(p.x, p.y)
	_kyltti = Node3D.new()
	_root.add_child(_kyltti)
	_kyltti.position = Vector3(p.x, gy, p.y)
	_kyltti.rotation.y = B.yaw_to(Vector3(-dir.x, 0, -dir.y)) + PI  # levyn etupuoli (+Z) kohti jokea
	for sx: float in [-0.7, 0.7]:
		B.mesh(_kyltti, B.cyl(0.04, 0.04, 1.9, 8), Vector3(sx, 0.95, 0), Color(0.35, 0.35, 0.37))
	var plate := B.sign_plate(_kyltti, "KOIVUKOSKI III · PURKUTUNNELI\nVIRTAUS VAARALLINEN\nVESILLÄ LIIKKUMINEN KIELLETTY",
		Color(0.95, 0.85, 0.15), Color(0.08, 0.08, 0.08), 0.18, 26, Color(0.08, 0.08, 0.08))
	plate.position = Vector3(0, 1.55, 0.05)
	var body := StaticBody3D.new()
	_kyltti.add_child(body)
	body.add_child(B.box_shape(Vector3(1.6, 1.9, 0.15), Vector3(0, 0.95, 0)))
	# Vahtimestari voimalan maapuolen seinällä: sininen työtakki, harmaat hiukset, termospullo.
	var o := ovi()
	_mestari = Looks.make(_root, {"shirt": Color(0.18, 0.28, 0.5), "pants": Color(0.2, 0.22, 0.28), "shoes": Color(0.12, 0.1, 0.08),
		"shoe": "tyokenka", "hair": "Hair_SimpleParted", "iakas": true, "hair_color": Color(0.62, 0.62, 0.6), "beard": false, "belly": 0.55, "height": 1.76})
	_mestari.position = Vector3(o.x, k.h(o.x, o.y), o.y)
	_mestari.rotation.y = B.yaw_to(Vector3(-AMMA_E2.x, 0, -AMMA_E2.y))  # seinästä poispäin (lounaaseen)
	_mestari.play("Idle", 0.0)
	_kupla = B.bubble(_mestari, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	var thermos := Node3D.new()
	B.mesh(thermos, B.cyl(0.045, 0.045, 0.28, 10), Vector3(0, 0.14, 0), Color(0.7, 0.12, 0.1))
	B.mesh(thermos, B.cyl(0.035, 0.045, 0.06, 10), Vector3(0, 0.31, 0), Color(0.15, 0.15, 0.15))
	var tp := o + AMMA_E1 * 0.9 + AMMA_E2 * 0.5
	thermos.position = Vector3(tp.x, k.h(tp.x, tp.y), tp.y)
	_root.add_child(thermos)
	var kp := _amma_p(13.5, -0.06)
	var varo := B.sign_plate(_root, "VOIMALAITOS\nASIATTOMILTA PÄÄSY KIELLETTY", Color(0.95, 0.95, 0.93), Color(0.6, 0.08, 0.06), 0.16, 26)
	varo.position = Vector3(kp.x, k.h(kp.x, kp.y) + 1.9, kp.y)
	varo.rotation.y = B.yaw_to(Vector3(AMMA_E2.x, 0, AMMA_E2.y))  # etupuoli lounaaseen (+Z kääntyy -E2:ksi)


## Pehmeä vaahtolaikku: vaakasuora neliö, jonka tekstuuri on säteittäinen liukuväri (keskeltä väri, reunalta läpinäkyvä).
func _laikku(k: Node3D, col: Color, size: float) -> MeshInstance3D:
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.45, Color(col.r, col.g, col.b, col.a * 0.7))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = 10
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(size, 1.0, size * randf_range(0.6, 1.0))
	_root.add_child(mi)
	return mi


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _root == null or not is_instance_valid(_root):
		_rakenna(k)
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.position if k.riding else w.position
	var near := Vector2(wp.x - KUOHU.x, wp.z - KUOHU.y).length() < NAKYY_R
	_root.visible = near
	if not near:
		return
	var dt: float = game.get_process_delta_time()
	_t += dt
	for f: Node3D in _foam:
		var ph: float = f.get_meta("ph")
		var base: Vector3 = f.get_meta("base")
		var koko: float = f.get_meta("koko")
		var s := koko * (0.8 + 0.3 * sin(_t * 1.7 + ph))
		f.scale = Vector3(s, 1.0, s * 0.8)
		var drift := fmod(_t * 0.35 + ph, 4.0)  # virta vie laikkua luoteeseen ja uusi nousee
		f.position = base + Vector3(sin(_t * 0.6 + ph) * 0.5 - drift * 0.5, 0, cos(_t * 0.5 + ph) * 0.5 - drift)
	var on := paikalla()
	_mestari.visible = on
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	if Vector2(wp.x - _kyltti.position.x, wp.z - _kyltti.position.z).length() < KYLTTI_R and game.tilat.first("tunneli_kuohu", 0.2):
		game._show_message("Kyltti rannassa: KOIVUKOSKI III · PURKUTUNNELI. Joen pinnassa kuohuu, vaikka koski on jo takana: " +
			"siinä nousee uuden tunnelin vesi.", 4.5)
	if on and Vector2(wp.x - _mestari.position.x, wp.z - _mestari.position.z).length() < PUHE_R:
		game._talk_hint("voimalavahti", _mestari, true)


func hello(who: String) -> String:
	if who != "voimalavahti":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("tunneli_vahtimestari", 0.1)
	_mestari.play("Idle_Talking", 0.3)
	return EKA if eka else HELLO.pick_random()


func options(who: String, o: Array) -> void:
	if who != "voimalavahti":
		return
	o.append(game._opt("tn_tunneli", "Mikä tunneli?", true, "", not kuultu.has("tunneli")))
	o.append(game._opt("tn_louhinta", "Miten se tehtiin?"))
	o.append(game._opt("tn_kuohu", "Mikä tuo kuohu joessa on?"))
	o.append(game._opt("tn_vanha", "Entä tämä vanha voimala?"))


func choose(id: String) -> bool:
	if not id.begins_with("tn_"):
		return false
	var key := id.substr(3)
	kuultu[key] = true
	var txt: String = {"tunneli": TUNNELI, "louhinta": LOUHINTA, "kuohu": KUOHU_TXT, "vanha": VANHA}[key]
	var info := ""
	if kuultu.size() >= 4 and game.tilat.first("tunneli_kuultu", 0.5):
		game.mielihyva = clampf(game.mielihyva + 2.0, 0.0, 100.0)
		info = "Tunnelivoimalan tarina kuultu."
	game._talk_box.reply(txt, game._talk_options(), info)
	return true


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_tunneli", "tila", {"tavattu": 1 if tavattu else 0})
	cfg.set_value("rikos_tunneli", "kuultu", kuultu.keys())


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_tunneli", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	kuultu = {}
	for key in cfg.get_value("rikos_tunneli", "kuultu", []):
		kuultu[str(key)] = true


# --- Testi: --scene=tunneli -----------------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA tunneli: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://tunneli%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("TUNNELI kuva " + path)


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


func _siirra(at_local: Vector3, look_local: Vector3) -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker
	w.position = Vector3(at_local.x, k.h(at_local.x, at_local.z) + 0.3, at_local.z)
	var d := look_local - at_local
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func testi(_arg: String) -> void:
	_vikoja = 0
	tavattu = false
	kuultu = {}
	for f in ["tunneli_vahtimestari", "tunneli_kuultu", "tunneli_kuohu"]:
		game.tilat.firsts.erase(f)
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	game.clock_min = 11.0 * 60.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await _tf(30)
	var k: Node3D = game.kajaani
	await _siirra(Vector3(ovi().x, 0, ovi().y) + Vector3(-6.0, 0, 3.0), Vector3(ovi().x, 0, ovi().y))
	await _tf(10)
	if _root == null:
		_vika("tunnelivoimalan osia ei rakennettu")
		return
	var o := ovi()
	print("TUNNELI ovi (%.1f, %.1f) maa %.2f vesi %s; kuohu vesi %s; kyltti %s maa %.2f" % [o.x, o.y, k.h(o.x, o.y), k.is_water(o.x, o.y),
		k.is_water(KUOHU.x, KUOHU.y), _kyltti.position.round(), k.h(_kyltti.position.x, _kyltti.position.z)])
	if k.is_water(o.x, o.y):
		_vika("vahtimestari seisoo vedessä")
	if not k.is_water(KUOHU.x, KUOHU.y):
		_vika("kuohu ei ole vedessä")
	if k.is_water(_kyltti.position.x, _kyltti.position.z):
		_vika("kyltti on vedessä")
	var mg := _mestari.global_position
	var fwd := -_mestari.global_basis.z
	await _lahikuva("_01_vahtimestari", mg + fwd * 4.0 + Vector3(0, 1.7, 0) + _mestari.global_basis.x * 1.5, mg + Vector3(0, 1.1, 0), 45.0)
	await _lahikuva("_02_voimala", mg + fwd * 22.0 + Vector3(0, 8.0, 0), mg + Vector3(0, 4.0, 0) - fwd * 8.0, 55.0)
	var kg: Vector3 = _kyltti.global_position
	var kf := _kyltti.global_basis.z
	await _lahikuva("_03_kyltti", kg + kf * 3.5 + Vector3(0, 1.6, 0), kg + Vector3(0, 1.4, 0), 50.0)
	for q: Vector2 in [KUOHU, KUOHU + Vector2(-20, 0), KUOHU + Vector2(20, 0), KUOHU + Vector2(0, 20), KUOHU + Vector2(0, -20), KUOHU + Vector2(30, 20)]:
		print("TUNNELI piste %s maa %.2f vesi %.2f on_vesi %s" % [q, k.h(q.x, q.y), k.water_y(q.x, q.y), k.is_water(q.x, q.y)])
	await _siirra(_kyltti.position + _kyltti.basis.z * -2.0, _kyltti.position)
	await _tf(20)
	var kh := k.to_global(Vector3(KUOHU.x, k.water_y(KUOHU.x, KUOHU.y), KUOHU.y))
	await _lahikuva("_04_kuohu", kg + Vector3(0, 5.0, 0) + kf * 2.0, kh, 50.0)
	await _lahikuva("_05_ylhaalta", kh + Vector3(0, 60.0, 40.0), kh, 55.0)
	await _lahikuva("_06_laaja", kh + Vector3(40.0, 260.0, 60.0), kh + Vector3(40.0, 0, 30.0), 60.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi: int = Asento.solids(_mestari, k, 2.0)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	# Puhe: kaikki neljä aihetta -> tarina kuultu.
	await _siirra(_mestari.position + Vector3(fwd.x, 0, fwd.z) * 1.4, _mestari.position)
	await _tf(5)
	print("TUNNELI vihje '%s'" % game._hint.text)
	game._talk_open("voimalavahti", _mestari)
	await _tf(5)
	if not tavattu:
		_vika("vahtimestari ei tervehtinyt")
	for id in ["tn_tunneli", "tn_louhinta", "tn_kuohu", "tn_vanha"]:
		game._talk_choose(id)
		await _tf(2)
	game._talk_box.close()
	if not "tunneli_kuultu" in game.tilat.firsts:
		_vika("tarina ei kirjautunut kuulluksi")
	# Kyltti: ensimmäinen käynti antaa viestin.
	await _siirra(_kyltti.position + _kyltti.basis.z * 1.5, _kyltti.position)
	await _tf(10)
	print("TUNNELI kyltti viesti '%s'" % game._msg.text)
	if not "tunneli_kuohu" in game.tilat.firsts:
		_vika("kyltin viesti ei tullut")
	# Illalla vahtimestari ei ole paikalla.
	game.clock_min = 19.0 * 60.0
	await _siirra(_mestari.position + Vector3(fwd.x, 0, fwd.z) * 6.0, _mestari.position)
	await _tf(5)
	if _mestari.visible:
		_vika("vahtimestari paikalla klo 19")
	print("TUNNELI valmis, vikoja %d" % _vikoja)
