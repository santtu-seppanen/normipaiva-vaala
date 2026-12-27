extends Node3D
## Välianimaatiot: WASTED + Santun motkotus puhelimessa (häviö), makkaranpaisto auringonlaskussa (laavu) ja
## karburaattorin korjaus autotallissa kalja kädessä (kotiinpaluu). play() kutsuu done-kutsua lopuksi.
## Ajastukset reaaliajassa (Engine.time_scale hidastaa vain WASTED-hetken).

const B := preload("res://scripts/build.gd")
const Tuli := preload("res://scripts/tuli.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Kupla := preload("res://scripts/bubble.gd")
const Looks := preload("res://scripts/looks.gd")
const Character := preload("res://scripts/character.gd")
const Ote := preload("res://scripts/ote.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Ruoka := preload("res://scripts/ruoka_mallit.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Pirtti := preload("res://scripts/pirtti.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const GARAGE_POS := Vector3(-3400, 0, -3000)
## WASTED-otsikon tilalle syyn mukaan (huumekaupan riskit): teksti ja väri.
const TITLES := {"yliannos": ["ELVYTETTY", Color(0.95, 0.95, 0.98)], "pidatys": ["PIDÄTETTY", Color(0.3, 0.5, 1.0)]}
var env: Environment
var sun: DirectionalLight3D
var busy := false
var test_hold := false  # testikoukku (asennot_b): _end odottaa, kunnes testi on kuvannut ja mitannut (_props ei vapaudu kesken)

var _cam: Camera3D
var _layer: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _fade: ColorRect
var _band: ColorRect
var _title: Label
var _sub: Label
var _props: Node3D
var _prev_cam: Camera3D


## Välianimaatioiden kello (ms): ruutujen skaalaamattomat deltat yhteen. Pelissä sama kuin seinäkello, mutta
## Movie Maker -tallennuksessa (traileri, kiinteä fps) kulkee videon tahtiin, kun Time.get_ticks_msec ei kulkisi.
var _clock_ms := 0.0
## Kelauskerroin (traileri: välianimaation loppu mustan alla, tools/traileri/traileri.gd _kohtaus): kello, odotukset ja
## häivytykset kulkevat tällä kertoimella. Pelissä aina 1.
var pikakelaus := 1.0


func _process(delta: float) -> void:
	_clock_ms += delta / maxf(Engine.time_scale, 0.001) * 1000.0 * pikakelaus


func _now_ms() -> float:
	return _clock_ms


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 1500.0
	add_child(_cam)
	_layer = CanvasLayer.new()
	_layer.layer = 15
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_top = _rect(root, Color.BLACK)
	_bottom = _rect(root, Color.BLACK)
	_band = _rect(root, Color(0, 0, 0, 0.55))
	_fade = _rect(root, Color(0, 0, 0, 0))
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # koko ruutu heti (pelkkä anchors-preset puussa jättää koon 0)
	_title = _text(root, 150)
	_sub = _text(root, 34)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # pitkä tilastorivi rivittyy eikä leikkaudu reunoista
	_layer.visible = false


func _rect(root: Control, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	return r


func _text(root: Control, size: int) -> Label:
	var l := Label.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Impact", "Arial Black", "Helvetica Neue"]) if size > 60 else PackedStringArray(["Helvetica Neue", "Arial"])
	f.font_weight = 900 if size > 60 else 600
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 18 if size > 60 else 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


var _otsikko_y := 0.36  # otsikon paikka (osuus ruudun korkeudesta); kohtaus nostaa sen, jos hahmot ovat keskellä (_otsikko_nosta)
var _otsikko_ylos := false  # _layout_bars: otsikko ja alateksti ruudun yläosaan (tarina_loppu)
var _otsikko_x := Vector2(0.0, 1.0)  # otsikon vaakasuora alku ja leveys (osuus ruudusta): hahmon viereen (_rajaa_kuva)


func _layout_bars(amount: float) -> void:
	var sz := get_viewport().get_visible_rect().size
	var h := sz.y * 0.11 * amount
	_top.position = Vector2.ZERO
	_top.size = Vector2(sz.x, h)
	_bottom.position = Vector2(0, sz.y - h)
	_bottom.size = Vector2(sz.x, h)
	Kupla.ylapalkki = 0.11 * amount
	_layout_titles()


func _layout_titles() -> void:
	var sz := get_viewport().get_visible_rect().size
	# Otsikko ylhäällä (_otsikko_ylos, luvun 8 lopun otsikkokuva, V-273 2): nauha ja otsikko 0,08:aan ja alateksti heti
	# niiden alle, jolloin ruudun alaosa (0,46–0,88) jää hahmoille.
	var ty := 0.08 if _otsikko_ylos else _otsikko_y
	_band.position = Vector2(0, sz.y * ty)
	_band.size = Vector2(sz.x, sz.y * 0.2)
	_title.position = Vector2(sz.x * _otsikko_x.x, sz.y * ty)
	_title.size = Vector2(sz.x * _otsikko_x.y, sz.y * 0.2)
	_sub.position = Vector2(sz.x * 0.05, sz.y * (0.29 if _otsikko_ylos else 0.74))
	_sub.size = Vector2(sz.x * 0.9, sz.y * (0.16 if _otsikko_ylos else 0.12))


## Otsikko yläpalkin alle: ei peitä kuvan keskellä olevia hahmoja (_begin palauttaa keskelle).
func _otsikko_nosta() -> void:
	_otsikko_y = 0.11
	_layout_titles()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec / maxf(pikakelaus, 0.001), true, false, true).timeout


## Laskettu rajaus (CLAUDE.md): käännetään kameraa (_cam, look_at jo tehty) niin, että maailman piste p osuu ruudulla kohtaan
## kohde (osuus ruudusta, 0,0 = vasen yläkulma). vain_yla: käännetään vain, jos p on kohde.y:tä ylempänä (pää ei jää
## yläpalkin alle), muuten paikalleen. Kierto lasketaan säteistä (project_ray_normal), ei kallistusta.
func _rajaa_kuva(p: Vector3, kohde: Vector2, vain_yla := false) -> void:
	var sz := get_viewport().get_visible_rect().size
	for _i in 2:
		if _cam.is_position_behind(p):
			return
		var s := _cam.unproject_position(p) / sz
		var k := kohde
		if vain_yla:
			if s.y >= kohde.y:
				return
			k = Vector2(s.x, kohde.y)
		var nyt := _cam.project_ray_normal(k * sz)  # säde, jolle p halutaan
		var kohti := (p - _cam.global_position).normalized()
		if nyt.dot(kohti) > 0.99999:
			return
		var eteen := Basis(Quaternion(nyt, kohti)) * -_cam.global_basis.z
		_cam.look_at(_cam.global_position + eteen, Vector3.UP)


## Repliikin kohta: vähintään min_sec, mutta aina äänen kesto + VOICE_TAIL, ettei seuraava repliikki katkaise edellistä.
const VOICE_TAIL := 0.6


## Kuplan repliikin (_farm_say) kohdan kesto kameran ajoille: vähintään min_sec ja aina äänen loppuun.
func _puhekesto(min_sec: float, who: String, line: String) -> float:
	return maxf(min_sec, Sfx.voice_length("muu", "%s: %s" % [who, line]) + VOICE_TAIL)


func _say_wait(text: String, min_sec: float, group := "muu") -> void:
	await _wait(maxf(min_sec, Sfx.voice_length(group, text) + VOICE_TAIL))


func _tween() -> Tween:
	return create_tween().set_ignore_time_scale(true).set_speed_scale(pikakelaus)


var hide_nodes: Array = []  # pelaajan hahmot piiloon välianimaation ajaksi


var _loppuhaive: Tween  # edellisen välianimaation häivytys takaisin peliin


func _begin() -> void:
	busy = true
	if _loppuhaive != null and _loppuhaive.is_valid():
		_loppuhaive.custom_step(10.0)  # loppuun heti (finished tulee): ei saa piilottaa uuden kohtauksen palkkeja ja tekstejä
	_kierto += 1
	for n in hide_nodes:
		if is_instance_valid(n):
			n.set_meta("was_visible", n.visible)
	_prev_cam = get_viewport().get_camera_3d()
	_layer.visible = true
	_title.text = ""
	_sub.text = ""
	_band.visible = false
	_otsikko_y = 0.36
	_otsikko_x = Vector2(0.0, 1.0)
	_fade.color.a = 0.0
	_layout_bars(0.0)
	var tw := _tween()
	tw.tween_method(_layout_bars, 0.0, 1.0, 0.6)
	_props = Node3D.new()
	add_child(_props)
	if OS.has_environment("CUT_KUVAT"):  # testikuvat: tools/testit/cut_kuvaaja.gd
		var kuvaaja: Node = load("res://tools/testit/cut_kuvaaja.gd").new()
		kuvaaja.cs = self
		var pino := get_stack()
		kuvaaja.nimi = String(pino[1].function) if pino.size() > 1 else "kohtaus"
		add_child(kuvaaja)


func _end(done: Callable) -> void:
	while test_hold:  # ennen häivytystä ja vapautusta: testin kuvat ilman mustaa ruutua
		await get_tree().process_frame
	Sfx.music_stop(1.2)
	var tw := _tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.6)
	await tw.finished
	_props.queue_free()
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = n.get_meta("was_visible", true)
	Engine.time_scale = 1.0
	env.adjustment_saturation = 1.12
	_layer.visible = false
	busy = false
	# Otsikko ja tekstitys pois mustassa: muuten ne näkyvät pelin päällä vielä häivytyksen ajan (0,8 s) ja
	# peittävät saapumisviestin (junamatka KAJAANIIN/VAALAAN).
	_title.text = ""
	_sub.text = ""
	_band.visible = false
	var kartta := _kartta_vaihtuu
	_kartta_vaihtuu = false
	if kartta:  # uuden kartan liitos ja ensimmäinen piirto jumittavat sekunteja: teksti jää näkyviin mustaan (V-630)
		_layer.visible = true
		_sub.text = "Ladataan…"
		await get_tree().process_frame
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	done.call()
	var t1 := Time.get_ticks_msec()
	if busy:  # done aloitti heti uuden välianimaation: kerros, palkit ja häivytys ovat jo sen (muuten tekstit katoavat)
		return
	_layer.visible = true
	if kartta:
		await _tasaantuu()
		if B.diag():
			print("KARTTA VAIHTUI: liitos ja saapuminen %d ms, ensimmäiset ruudut %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
		if busy:
			return
		_sub.text = ""
	var tw2 := _tween()
	_loppuhaive = tw2
	tw2.tween_property(_fade, "color:a", 0.0, 0.8)
	tw2.parallel().tween_method(_layout_bars, 1.0, 0.0, 0.8)
	await tw2.finished
	if not busy:
		_layer.visible = false


var _kartta_vaihtuu := false  # matka toiselle kartalle: lopussa odotetaan mustassa, kunnes uusi kartta piirtyy tasaisesti


## Odottaa mustassa ruudussa, kunnes uuden kartan ensimmäiset, raskaat ruudut (verkkojen vienti, varjostimet) on piirretty:
## kolme peräkkäistä alle 100 ms:n ruutua, enintään 60 ruutua.
func _tasaantuu() -> void:
	if B.diag():
		_putket()
	var hyvia := 0
	var t := Time.get_ticks_msec()
	for i in 60:
		await get_tree().process_frame
		var nyt := Time.get_ticks_msec()
		if B.diag() and nyt - t >= 100:
			print("KARTTA VAIHTUI: ruutu %d kesti %d ms, uusia putkia %s" % [i, nyt - t, _putket()])
		hyvia = hyvia + 1 if nyt - t < 100 else 0
		t = nyt
		if hyvia >= 3 and i >= 4:
			return


var _putket0: Array[int] = [0, 0, 0, 0, 0]


## Mittaus (B.diag): näytönohjaimen putkien käännökset edellisen kutsun jälkeen [käyttöliittymä, verkko, pinta, piirto, erikois].
func _putket() -> String:
	var uudet: Array[int] = []
	for k in 5:
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS + k)
		uudet.append(n - _putket0[k])
		_putket0[k] = n
	return str(uudet)


## Välikohtauksen kehys muille skripteille (kabinetti_show.gd): palkit, busy-lippu (estää sammumisen ja tallennuksen),
## musiikin loppu ja done mustassa. Kohtaus itse on kutsujan solmussa; kamera ei palaudu itsestään.
func kehys_alku() -> void:
	_begin()


func kehys_loppu(done: Callable) -> void:
	await _end(done)


## Musta häivytys ilman palkkeja (#165: mökiltä laavulle ja takaisin): mid kutsutaan ruudun ollessa musta.
func blink(mid: Callable, t := 0.5) -> void:
	_layer.visible = true
	_title.text = ""
	_sub.text = ""
	_band.visible = false
	_layout_bars(0.0)
	await _fade_to(1.0, t)
	mid.call()
	await get_tree().process_frame
	await _fade_to(0.0, t)
	if not busy:
		_layer.visible = false


func _fade_to(a: float, t: float) -> void:
	var tw := _tween()
	tw.tween_property(_fade, "color:a", a, t)
	await tw.finished


## Kamera kiertää pistettä sec sekuntia (reaaliajassa). Kierto loppuu heti, kun seuraava kuva kasvattaa _kierto-lukua: kello
## (_now_ms) jää odotuksista (_wait) jälkeen, jos ruutu takkuaa, ja kesken jäänyt kierto veisi kameran seuraavalta kuvalta.
var _kierto := 0


func _orbit(center: Vector3, radius: float, height: float, from_a: float, to_a: float, sec: float) -> void:
	var t0 := _now_ms()
	_kierto += 1
	var oma := _kierto
	while oma == _kierto:
		var u := clampf((_now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
		var a := lerpf(from_a, to_a, u)
		_cam.global_position = center + Vector3(cos(a) * radius, height, sin(a) * radius)
		_cam.look_at(center + Vector3.UP * 1.0, Vector3.UP)
		if u >= 1.0:
			break
		await get_tree().process_frame


# --- WASTED + motkotus ------------------------------------------------------------

## WASTED-alku: hidastus, värit pois, kamera kiertää paikkaa ja punainen otsikko; lopuksi pimeään.
func _wasted_intro(at: Vector3, reason: String, cause := "") -> void:
	_begin()
	_cam.current = true
	Sfx.palaute("havio")
	Engine.time_scale = 0.3
	var tw := _tween()
	tw.tween_property(env, "adjustment_saturation", 0.0, 1.2)
	_orbit(at, 5.0, 3.5, 0.3, 1.2, 3.4)
	await _wait(0.9)
	_band.visible = true
	var title: Array = TITLES.get(cause, ["WASTED", Color(0.85, 0.08, 0.08)])
	_title.add_theme_color_override("font_color", title[1])
	_title.text = title[0]
	_title.scale = Vector2.ONE * 1.4
	_title.pivot_offset = _title.size / 2.0
	var tt := _tween()
	tt.tween_property(_title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	_sub.text = reason.replace("\n", " ")
	await _wait(2.6)
	await _fade_to(1.0, 0.6)
	_kierto += 1  # kamerakierto pysähtyy, vaikka kello olisi jäljessä
	Engine.time_scale = 1.0
	env.adjustment_saturation = 1.12
	_band.visible = false
	_title.text = ""


const PIDATYS_VALI := 1.35  # konstaapeli pelaajan edessä (m)
const PIDATYS_KAMERA := 3.1
const PIDATYS_RAKO := 1.15  # mopon keskipisteestä seisojan keskelle
var _pidatys_esteet: Array = []
const PIDATYS_REPLIIKIT := ["Kädet näkyville. Rauhassa.", "Sää lähdet nyt mukaan."]
var pidatys_kuva := {}  # testikoukku (pidatys): {"hero", "poliisi"} kohtauksen ajan


## Pidätys (V-760): ei kolaria. Pelaaja seisoo kädet ylhäällä konstaapelin edessä ja kamera katsoo sivusta. Seisomapaikat
## ja kameran paikka haetaan törmäyksistä, jotta kukaan ei seiso autossa, mopossa tai seinässä (ulkona ja sisällä).
## piiloon = pelaajan oma hahmo (kävelijä tai mopon kuski), jonka tilalla on kohtauksen kopio. esteet = solmut, joiden
## törmäys ei ole päällä (pysäytetty mopo): niihin jätetään PIDATYS_RAKO.
func _pidatys_intro(at: Vector3, reason: String, piiloon: Array, esteet: Array) -> void:
	_begin()
	Sfx.palaute("havio")
	var nakyvat := []
	var ohita: Array[RID] = []
	for n: Node3D in piiloon:
		if is_instance_valid(n):
			nakyvat.append([n, n.visible])
			n.visible = false
			if n is CollisionObject3D:
				ohita.append((n as CollisionObject3D).get_rid())
	_pidatys_esteet = esteet.filter(func(n: Variant) -> bool: return is_instance_valid(n)).map(func(n: Node3D) -> Vector3: return n.global_position)
	var paikka := at
	if not _seisoma_vapaa(at, ohita):
		for i in 24:  # lähin vapaa kohta: 8 suuntaa, 0,8–2,4 m
			var q := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * float(i % 8) / 8.0) * (0.8 + 0.8 * floorf(i / 8.0))
			if _seisoma_vapaa(q, ohita):
				paikka = q
				break
	paikka.y = _maa_jalat(paikka, at.y)
	# Suunta: konstaapelille vapaa paikka ja sivulta esteetön kuva; paras = pisin näkymä kameralle.
	var suunta := Vector3.FORWARD
	var kamera := paikka + Vector3(PIDATYS_KAMERA, 1.9, 0)
	var paras := -1.0
	for i in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var p := paikka + d * PIDATYS_VALI
		p.y = _maa(p, paikka.y)
		if absf(p.y - paikka.y) > 0.3 or not _seisoma_vapaa(p, ohita):
			continue
		var kesk := (paikka + p) * 0.5 + Vector3.UP * 1.35
		for sivu: float in [-1.0, 1.0]:
			var k := d.cross(Vector3.UP) * sivu * PIDATYS_KAMERA - d * 0.9 + Vector3.UP * 0.55
			var q := PhysicsRayQueryParameters3D.create(kesk, kesk + k, 0xFFFFFFFF, ohita)
			var osuma := get_world_3d().direct_space_state.intersect_ray(q)
			var osa := 1.0 if osuma.is_empty() else maxf(kesk.distance_to(osuma.position) - 0.35, 0.0) / k.length()
			if osa > paras + 0.01:
				paras = osa
				suunta = d
				kamera = kesk + k * osa
	var hero := Looks.make(_props, Looks.player())
	Looks.add_cap(hero)
	hero.global_position = paikka
	hero.rotation.y = B.yaw_to(suunta)
	hero.play("Idle", 0.0)
	var poliisi: Node3D = load("res://scripts/ratsia.gd").konstaapeli(_props)
	poliisi.global_position = paikka + suunta * PIDATYS_VALI
	poliisi.global_position.y = _maa_jalat(poliisi.global_position, paikka.y)
	poliisi.rotation.y = B.yaw_to(-suunta)
	poliisi.play("Idle_Talking", 0.0)
	pidatys_kuva = {"hero": hero, "poliisi": poliisi}
	_cam.global_position = kamera
	_cam.look_at((paikka + poliisi.global_position) * 0.5 + Vector3.UP * 1.2, Vector3.UP)
	_cam.current = true
	_otsikko_y = 0.5  # nauha vyötärölle: kasvot ja kädet jäävät näkyviin, eikä otsikko mene kaksirivisen syyn päälle
	_layout_titles()
	var tw := _tween()
	tw.tween_property(_cam, "global_position", kamera.lerp((paikka + poliisi.global_position) * 0.5 + Vector3.UP * 1.3, 0.12), 4.5)
	await get_tree().process_frame
	for lr: String in ["_r", "_l"]:  # kädet ylhäällä pään tasalla, kämmenet konstaapelia kohti
		var olka: Vector3 = hero.bone_position("upperarm" + lr)
		var puoli := signf(olka.x)
		hero.set_ik("kadet" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, olka + Vector3(puoli * 0.2, 0.3, -0.2),
			olka + Vector3(puoli * 0.6, -0.4, 0.0))
		hero.set_ik_orient("kadet" + lr, Pose.palm_basis(hero, lr, Vector3(puoli * 0.12, 1.0, -0.08), Vector3(0, 0, -1)), 1.0)
		hero.set_open_hand(lr, 0.85, true)
	var kupla := B.bubble(_props, poliisi.global_position + Vector3(0, 2.05, 0), Color(0.75, 0.86, 1.0), 0.9, false)
	kupla.no_depth_test = true
	kupla.voice = "poliisi"
	kupla.text = PIDATYS_REPLIIKIT[0]
	await _say_wait(PIDATYS_REPLIIKIT[0], 1.6, "poliisi")
	_band.visible = true
	_title.add_theme_color_override("font_color", TITLES.pidatys[1])
	_title.text = TITLES.pidatys[0]
	_title.scale = Vector2.ONE * 1.4
	_title.pivot_offset = _title.size / 2.0
	var tt := _tween()
	tt.tween_property(_title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	_sub.text = reason.replace("\n", " ")
	kupla.text = PIDATYS_REPLIIKIT[1]
	await _testikohta("pidatys")
	await _say_wait(PIDATYS_REPLIIKIT[1], 2.8, "poliisi")
	await _fade_to(1.0, 0.6)
	_band.visible = false
	_title.text = ""
	pidatys_kuva = {}
	for n: Node in [hero, poliisi, kupla]:
		n.queue_free()
	for q: Array in nakyvat:
		if is_instance_valid(q[0]):
			q[0].visible = q[1]


## Maan korkeus seisojalle: korkein kohta jalkaterien alla, jotta kumpikaan jalka ei uppoa kaltevaan maahan.
func _maa_jalat(p: Vector3, fallback: float) -> float:
	var y := _maa(p, fallback)
	for i in 8:
		var h := _maa(p + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 0.24, y)
		if h - y < 0.12:  # reunakivi tai porras ei nosta ilmaan
			y = maxf(y, h)
	return y


## Mahtuuko seisova hahmo pisteeseen (jalat p:n korkeudella): kapseli 0,28 m, maasta 0,35 m ylöspäin.
func _seisoma_vapaa(p: Vector3, ohita: Array[RID]) -> bool:
	for e: Vector3 in _pidatys_esteet:
		if Vector2(p.x - e.x, p.z - e.z).length() < PIDATYS_RAKO:
			return false
	var k := CapsuleShape3D.new()
	k.radius = 0.28
	k.height = 1.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = k
	q.transform = Transform3D(Basis(), Vector3(p.x, _maa(p, p.y) + 1.08, p.z))
	q.exclude = ohita
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


const PHONE_LINES := {
	"car": ["Missä sää oot?! ...VAALASSA?!", "Auton alle! Mopolla! Taas!", "Mää sanoin, että se mopo on hengenvaarallinen!",
		"Ja mökille siitä, heti kun pystyt!"],
	"train": ["Junan alle! JUNAN!", "Mää olin jo valmis soittamaan pelastuslaitokselle!", "Koko yön mää istuin kuistilla!",
		"Ja mökille siitä, heti kun pystyt!"],
	"default": ["Missä sää oot?! ...VAALASSA?!", "Taas jotain kaljareissuja!", "Kuinka monta kertaa pitää sanoa!",
		"Ja mökille siitä, heti!"],
	"yliannos": ["Mun piti elvyttää sut!", "Sää et hengittäny! Ymmärrätkö sää?",
		"Mää en nukkunu koko yönä.", "HUUMEET ON VAARALLISIA. OIKEASTI."],
	"pidatys": ["Poliisi soitti. Sut pidätettiin!", "Sää olit yön putkassa!",
		"Sakot maksetaan sun rahoista.", "Ja mökille siitä, heti kun pääset!"],
}
## Pidätyksen toinen rivi syyn mukaan (_rikos_loppu, reasonin alku): Santtu tietää, mistä pidätettiin.
const PIDATYS_SYYT := {
	"Autovarkaus": "Roivainen sano, että sää ajelit varastetulla autolla.",
	"Roivaisen ratsia": "Roivainen sano, että sulla oli paketti tarakalla.",
	"Annoit paketin": "Kajaanin poliisi sano, että sää kannoit pakettia.",
	"Roivainen ratsasi": "Roivainen sano, että kämpältä löyty vaikka mitä.",
	"Myit": "Roivainen sano, että sää myit lääkkeitä torilla.",
}
const PHONE_REPLIES := ["K-kyllä...", "Joo...", "Joo, joo... kyllä...", "Kyllä. Anteeks."]


## 90-luvun kännykkä (Nokia-tyyppinen): tumma runko, vihreä näyttö, näppäimistö ja antennin nysä. +Y ylös, näyttö +Z.
static func _phone() -> Node3D:
	var ph := Node3D.new()
	var body := Color(0.13, 0.14, 0.16)
	B.mesh(ph, B.boxm(Vector3(0.05, 0.13, 0.022)), Vector3.ZERO, body)
	B.mesh(ph, B.boxm(Vector3(0.036, 0.026, 0.004)), Vector3(0, 0.035, 0.012), Color(0.55, 0.7, 0.35))  # näyttö
	for r in 4:
		for c in 3:
			B.mesh(ph, B.boxm(Vector3(0.009, 0.006, 0.004)), Vector3(-0.012 + c * 0.012, -0.004 - r * 0.01, 0.012),
				Color(0.75, 0.77, 0.75))
	B.mesh(ph, B.cyl(0.004, 0.005, 0.03, 6), Vector3(0.016, 0.08, 0), Color(0.08, 0.08, 0.09))  # antenni
	return ph


## WASTED, sitten aamu herätyspaikassa (wake, katse face): puhelin soi, Santtu vastaa pelokkaana ja Santtu motkottaa
## puhelimessa. done vaihtaa päivän ja vie pelaajan herätyspaikkaan.
## Oikea korva pään luun lepokehyksessä: pään leveimmät pisteet (MPFB-pään korvat) hahmon oikealla puolella.
func _korva(ch: Node3D) -> Vector3:
	var paa: Vector3 = ch.bone_position("Head")
	var kohdat: Array = []
	for q: Vector3 in Pose.limb_points(ch, ch, ["Head"], 1):
		if q.x > paa.x + 0.04 and q.y < paa.y + 0.16:
			kohdat.append(q)
	if kohdat.is_empty():
		return Vector3(0.09, 0.05, 0.0)
	kohdat.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x > b.x)
	var s := Vector3.ZERO
	var n := mini(12, kohdat.size())
	for i in n:
		s += kohdat[i]
	return (ch.bone_delta("Head") as Basis).inverse() * (s / n - paa)


var herays_kartta := Callable()  # main: (wake) -> herätyspaikan kartta näkyviin, kun ruutu on musta (V-760); palauttaa paikan siirtyneessä kehyksessä


func wasted_phone(at: Vector3, reason: String, cause: String, wake: Vector3, face: Vector3, place: String, done: Callable,
		piiloon: Array = [], esteet: Array = []) -> void:
	if cause == "pidatys":
		await _pidatys_intro(at, reason, piiloon, esteet)
	else:
		await _wasted_intro(at, reason, cause)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	if herays_kartta.is_valid():
		wake = herays_kartta.call(wake)
	var hero := Looks.make(_props, Looks.player())
	Looks.add_cap(hero)
	hero.global_position = wake
	hero.rotation.y = B.yaw_to(face)
	hero.play("Idle", 0.0)
	var phone := _phone()
	hero.add_child(phone)
	var pocket := Vector3(0.22, 0.95, 0.02)
	phone.position = pocket
	var fwd := Vector3(face.x, 0, face.z).normalized()
	var side := fwd.cross(Vector3.UP)
	_cam.global_position = wake + fwd * 1.9 + side * 0.55 + Vector3(0, 1.62, 0)
	_cam.look_at(wake + Vector3(0, 1.5, 0), Vector3.UP)
	_sub.text = place
	var valo := OmniLight3D.new()  # kasvot erottuvat myös yöllä
	valo.light_color = Color(1.0, 0.9, 0.78)
	valo.light_energy = 0.55
	valo.omni_range = 4.0
	_props.add_child(valo)
	valo.global_position = wake + fwd * 1.5 - side * 0.9 + Vector3(0, 2.1, 0)
	for k in 3:
		await get_tree().process_frame
	var ear_l := _korva(hero)  # oikean korvan kohta pään luusta lepoasennossa (hahmon +X = oikea, -Z = etu)
	await _fade_to(0.0, 0.6)
	# Puhelin soi taskussa: hätkähdys.
	var phone_bubble := B.bubble(_props, wake + Vector3(0, 1.3, 0) + side * 0.25, Color(1.0, 0.85, 0.85), 0.9, false)
	phone_bubble.no_depth_test = true
	for k in 3:
		Sfx.play("alert", -6.0, 1.7)
		phone_bubble.text = "*pirr pirr*"
		phone.position = pocket + Vector3(0, 0, 0.01 * (k % 2))
		await _wait(0.5)
		phone_bubble.text = ""
		await _wait(0.35)
	Looks.hunch(hero, 0.5)  # pelokas: hartiat kumarassa ja pää painuksissa
	hero.set_override("neck_01", Vector3.RIGHT, 0.4)
	# Puhelin korvalle (oikea käsi IK:lla): korva seuraa pään kallistusta, kämmen on puhelimen ulkopinnalla (palm_on:
	# sormet ylös ja hieman eteen, kämmen päätä kohti = -X), ranne puhelimen alapuolella, kyynärpää alhaalla ja taakse.
	var fingers := Vector3(0.0, 1.0, -0.35).normalized()
	var shake := hero.create_tween().set_loops()  # sidottu hahmoon: loppuu, jos kohtauksen esineet vapautetaan kesken
	shake.tween_method(func(v: float) -> void:
		var ear: Vector3 = hero.bone_position("Head") + hero.bone_delta("Head") * ear_l
		var hold := ear + Vector3(0.035, sin(v * 40.0) * 0.003 - 0.03, 0)
		phone.position = hold
		phone.basis = Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.FORWARD, sin(v * 30.0) * 0.03)  # ruutu päätä kohti, yläpää eteen
		var wrist := hold + Vector3(0.035, 0.0, 0.0) - fingers * 0.07
		hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", wrist, wrist + Vector3(0.15, -0.6, 0.25))
		hero.set_ik_orient("arm_r", Pose.palm_on(fingers, Vector3.LEFT, false), 1.0), 0.0, 1.0, 1.0)
	var lines: Array = (PHONE_LINES.get(cause, PHONE_LINES.default) as Array).duplicate()
	if cause == "pidatys":
		for alku: String in PIDATYS_SYYT:
			if reason.begins_with(alku):
				lines[1] = PIDATYS_SYYT[alku]
	# Santun ääni puhelimesta tekstityksenä alhaalla, Santun vastaus kuplana pään vieressä.
	var hero_bubble := B.bubble(_props, wake + Vector3(0, 1.95, 0) - side * 0.45, Color.WHITE, 1.0, false)
	hero_bubble.no_depth_test = true
	hero_bubble.voice = "pelaaja"
	for i in lines.size():
		_sub.text = "Santtu puhelimessa: \"%s\"" % lines[i]
		Sfx.speak("santtu", lines[i], "Santtu", true)
		hero_bubble.text = ""
		await _say_wait(lines[i], 2.2, "santtu")
		hero_bubble.text = PHONE_REPLIES[mini(i, PHONE_REPLIES.size() - 1)]
		await _say_wait(hero_bubble.text, 1.4, "pelaaja")
	hero_bubble.text = ""
	shake.kill()
	_sub.text = "Santtu ei ollut tyytyväinen."
	await _wait(1.0)
	await _end(done)


# --- Makkaranpaisto laavulla --------------------------------------------------------

const MAKKARA_LINES := ["Makkara tirisee ja pullistuu. Ei liian lähelle liekkiä.", "Kuori ruskistuu, rasva sihahtaa hiillokselle.",
	"Kärsivällisyyttä. Hyvä makkara paistetaan hiilloksella, ei liekissä.", "Savu kääntyy aina sinne missä istut."]
const MAKKARA_PENKKI := 1.8   # hirsipenkin keskilinja nuotiosta sivuun (mokki.gd _build_keskimmainen)
const MAKKARA_ISTUIN := 0.38  # penkin (pyöröhirsi, säde 0,18 m, keskiö 0,2 m maasta) yläpinta maasta
const MAKKARA_TIKKU_TAKA := 0.15  # tikun pää nyrkin takana (pikkusormen puolella)
var makkara_cast := {}  # testikoukku (laavu_makkara): {"hero", "stick", "food", "st", "front", "seat_y", "floor_y", "mouth", "pit"}
var test_pysayta := {}  # testikoukku (laavu_makkara): kohdat, joissa välianimaatio odottaa, kunnes testi poistaa nimen
var test_odottaa := ""  # testikoukku: kohta, jossa välianimaatio nyt odottaa


## Testikohta: odottaa niin kauan kuin testi pitää nimen test_pysayta:ssa (kuvat ja mittaukset hitaallakin koneella
## samasta hetkestä). Pelissä test_pysayta on tyhjä, joten kohta ei viivytä.
func _testikohta(nimi: String) -> void:
	while test_pysayta.get(nimi, false):
		test_odottaa = nimi
		await get_tree().process_frame
	test_odottaa = ""


## Palava nuotio (halot, hiillos, liekit, savu ja lepattava valo "Hehku"), origo maassa. Laavun makkaranpaisto ja Jonin ja
## Esan leiri (laavu_porukka.gd). Ääni ja valon lepatus kutsujalla.
static func nuotio(parent: Node3D) -> Node3D:
	var fire := Node3D.new()
	fire.name = "Nuotio"
	parent.add_child(fire)
	for k in 5:
		var a := k * TAU / 5.0
		var lg := B.mesh(fire, B.cyl(0.05, 0.06, 0.6, 16), Vector3(cos(a) * 0.12, 0.12, sin(a) * 0.12), Color(0.2, 0.14, 0.1))
		lg.rotation = Vector3(0.0, -a, deg_to_rad(65.0))
	for k in 6:
		B.mesh(fire, B.sphere(0.05, 14), Vector3((k % 3) * 0.08 - 0.08, 0.03, (k / 3) * 0.08 - 0.04), Color.WHITE) \
			.material_override = B.unshaded(Color(1.6, 0.5 + (k % 2) * 0.2, 0.1))
	Tuli.liekit(fire)
	return fire


## Makkaranpaisto Keskimmäisen laavulla (main.gd _laavu_rest; poistui vahingossa 3d30b56:ssa, palautettu V-204): nuotio
## rätisee, hahmo istuu nuotion vieressä hirsipenkillä kasvot nuotiolle ja kääntelee tikun nokassa raakaa makkaraa
## hiilloksen yllä, kunnes kuori ruskistuu, laskee tikun maahan ja syö makkaran sinapin kanssa kolmella haukulla
## (Ruoka.makkara: umpinaiset palat, haukku = pala piiloon). pit = nuotion paikka maailmassa (maan tasolla), lake = suunta
## järvelle. Hirsipenkit ovat nuotion molemmin puolin (mokki.gd _build_keskimmainen: sivusuunta = järven suunta x ylös),
## pitkä akseli järvelle. Ei kirjoita pelin tilaa (done tekee sen).
func makkara(pit: Vector3, lake: Vector3, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 52.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var d := Vector3(lake.x, 0, lake.z).normalized()
	var side := d.cross(Vector3.UP)
	# Penkki nuotion side-puolella; hahmo istuu sen keskellä kasvot nuotiolle (front = -side).
	var front := -side
	var bench := pit + side * MAKKARA_PENKKI
	var ground := _maa(bench, pit.y)
	var fire := nuotio(_props)
	fire.global_position = pit
	var glow: OmniLight3D = fire.get_node("Hehku")
	var crackle := Sfx.loop_on(fire, "nuotio", -4.0)
	# Hahmo penkille: lantio hirren päälle, jalat maahan (maa mitataan jalkojen kohdalta).
	var hero: Node3D = Looks.make(_props, Looks.player())
	Looks.add_cap(hero)
	hero.play("Sitting_Idle", 0.0)
	var seat_y := ground + MAKKARA_ISTUIN
	Pose.seat(hero, front, Vector3(bench.x, seat_y, bench.z))
	var floor_y := _maa(bench + front * 0.5, ground)
	Pose.feet_to_floor(hero, floor_y, front)
	await get_tree().process_frame
	await get_tree().process_frame
	_nyrkki(hero, "_r")
	hero.set_open_hand("_l", 1.0)
	Pose.hands_on_thighs(hero, _props)
	var right := hero.global_basis.x  # kasvot -Z:aan: oikea = +X
	var up := Vector3.UP
	var pel: Vector3 = hero.to_global(hero.bone_position("pelvis"))
	var sh_r: Vector3 = hero.to_global(hero.bone_position("upperarm_r"))
	# Tikku: ote polvien takana reisien yllä, kärki hiilloksen yllä. Tikun pituus otteesta kärkeen
	# mitataan levossa; kärki on makkaran sisällä 2 cm ennen sen päätä.
	var grip_rest: Vector3 = pel + front * 0.4 + up * 0.22 + right * 0.03
	var tip_cook: Vector3 = pit - front * 0.08 + up * 0.32  # makkara liekkien reunalla istujan puolella, hiilloksen yllä
	var stick_len := grip_rest.distance_to(tip_cook)
	var stick := Node3D.new()
	_props.add_child(stick)
	var wood := Color(0.52, 0.38, 0.24)
	B.tube(stick, Vector3(0, 0, MAKKARA_TIKKU_TAKA), Vector3(0, 0, -stick_len), 0.009, wood)
	B.mesh(stick, B.sphere(0.009, 8), Vector3(0, 0, MAKKARA_TIKKU_TAKA), wood.darkened(0.2))  # katkaistu pää
	B.tube(stick, Vector3(0, 0, -0.45), Vector3(0.028, 0.018, -0.52), 0.004, wood.darkened(0.1))  # oksantynkä
	B.tube(stick, Vector3(0, 0, -0.8), Vector3(-0.022, -0.012, -0.85), 0.0035, wood.darkened(0.1))
	var food: Node3D = Ruoka.makkara("raaka")
	stick.add_child(food)
	food.position = Vector3(0, 0, -stick_len + 0.13)
	# Kypsyminen: raa'an makkaran materiaalin sävy kohti Ruoka.NUOTIO_SAVY:ä (sävy kertoo vertex-värin).
	var tint: Array = []
	for mi: MeshInstance3D in food.find_children("*", "MeshInstance3D", true, false):
		var m := (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		mi.material_override = m
		tint.append(m)
	# Kädessä pidettävä ruoka ja tikku: sormet niiden ympärillä, joten sisäkkäisyys on tarkoituksellinen (Asento.solids
	# ohittaa "pehmea"-osat).
	for mi in stick.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("pehmea", true)
	var st := {"cook": 0.0, "turn": 0.0, "eat": 0.0, "bite": 0, "suulla": 0, "t": 0.0, "kasi": false, "look": 1.0, "food": food,
		"shot": 0}
	# Ruoka st.food:ssa: lambdat kaappaavat paikalliset muuttujat arvona, ja ruoka vaihtuu kesken (raaka -> paistettu).
	# Ote kuten kuisti_ilta: ruoka (tai tikku) kulkee nyrkin läpi kämmenen poikki ja jatkuu peukalon puolelta (D). Sormet F
	# ovat kohtisuoraan siihen, kämmen osoittaa siihen (N = D x F) ja kyynärpää (pole) on F:n takana, jotta ranne pysyy
	# suorana. Tikku osoittaa nuotiolle, sormet vasemmalle alas (kyynärvarsi reiden yllä); syödessä kuisti_ilta:n
	# makkaran asento (pystyssä nyrkistä ylös, haukatessa suuhun).
	const PALM := 0.07
	const GRIP := 0.03
	const GRIP_Z := 0.03
	var reach := [0.15, 0.1, 0.05]
	var rest_eat: Vector3 = sh_r + front * 0.3 + Vector3(0, -0.16, 0) - right * 0.04
	var upd := func() -> void:
		if not is_instance_valid(hero):
			return
		st.t += get_process_delta_time()
		glow.light_energy = 1.8 + 0.35 * sin(st.t * 9.0) + 0.2 * sin(st.t * 23.0)
		var head: Vector3 = hero.to_global(hero.bone_position("Head"))
		var mouth: Vector3 = head + front * 0.12 + Vector3(0, -0.06, 0)
		var shr: Vector3 = hero.to_global(hero.bone_position("upperarm_r"))
		var e: float = st.eat
		var dd: Vector3
		var f_ref: Vector3
		var goal: Vector3
		var palm_off: Vector3
		var f: Vector3
		var n: Vector3
		if not st.kasi:
			var tip: Vector3 = tip_cook + Vector3(0, 0.015 * sin(st.t * 1.3), 0)
			dd = (tip - grip_rest).normalized()
			f_ref = -right + front * 0.3 - up * 0.35
			f = (f_ref - dd * f_ref.dot(dd)).normalized()
			n = dd.cross(f).normalized()
			palm_off = f * PALM + n * GRIP - dd * GRIP_Z
			goal = grip_rest - palm_off
		else:
			var dir_rest := (front * 0.25 + Vector3(0, 0.8, 0) - right * 0.45).normalized()
			var bite_from: Vector3 = shr + front * 0.22 + Vector3(0, -0.12, 0)
			dd = dir_rest.slerp((mouth - bite_from).normalized(), e)
			f_ref = (front - Vector3(0, 0.25, 0)).lerp(-right + Vector3(0, -0.15, 0), e)
			f = (f_ref - dd * f_ref.dot(dd)).normalized()
			n = dd.cross(f).normalized()
			palm_off = f * PALM + n * GRIP - dd * GRIP_Z
			var r: float = reach[mini(st.bite, 2)]
			goal = rest_eat.lerp(mouth - dd * r - palm_off, e)
		var pole: Vector3 = goal - f * 0.3 + right * 0.12 + Vector3(0, -0.12, 0)
		hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hero.to_local(goal), hero.to_local(pole))
		var gi := hero.global_basis.orthonormalized().inverse()
		hero.set_ik_orient("arm_r", Pose.palm_on(gi * f, gi * n, false), 1.0)
		var hand: Vector3 = hero.to_global(hero.bone_position("hand_r"))
		var bas := Basis(n, (-dd).cross(n), -dd)  # -Z ruoan tai tikun suuntaan, kylki (X) kämmentä vasten
		if not st.kasi:
			stick.global_transform = Transform3D(bas * Basis(Vector3(0, 0, 1), st.turn), hand + palm_off)
			for m: StandardMaterial3D in tint:
				m.albedo_color = Color.WHITE.lerp(Ruoka.NUOTIO_SAVY, st.cook)
		else:
			(st.food as Node3D).global_transform = Transform3D(bas, hand + palm_off)
		# Katse: levossa alas tikkuun tai ruokaan (negatiivinen = eteen-alas), haukatessa suoraan.
		hero.set_override("neck_01", Vector3.RIGHT, -st.look * (1.0 - e) * 0.3)
		makkara_cast.mouth = mouth
	get_tree().process_frame.connect(upd)
	makkara_cast = {"hero": hero, "stick": stick, "food": food, "st": st, "front": front, "seat_y": seat_y,
		"floor_y": floor_y, "mouth": Vector3.ZERO, "pit": pit}
	var glide := func(key: String, to: float, sec: float) -> Tween:
		var t := _tween()
		t.tween_method(func(v: float) -> void: st[key] = v, float(st[key]), to, sec).set_trans(Tween.TRANS_SINE)
		return t
	var bite := func() -> void:
		await (glide.call("eat", 1.0, 0.8) as Tween).finished
		var i: int = st.bite
		st.suulla = i + 1  # testikoukku: pala suulla, vielä näkyvissä
		await _testikohta("haukku%d" % (i + 1))
		await _wait(0.15)
		var palat: Array = (st.food as Node3D).get_meta("palat")
		if i < palat.size():
			(palat[i] as Node3D).visible = false
		Sfx.play("cloth", -14.0, 1.3)
		st.bite = i + 1
		await _wait(0.25)
		await (glide.call("eat", 0.0, 0.7) as Tween).finished
	# Kamera: jokainen kuva kasvattaa st.shot:ia, jolloin edellisen kuvan liike (kierto) lopettaa (hitaalla koneella
	# kierron viimeinen ruutu tuli muuten lähikuvan päälle).
	var orbit := func(center: Vector3, radius: float, height: float, from_a: float, to_a: float, sec: float) -> void:
		st.shot += 1
		var my: int = st.shot
		var t0 := _now_ms()
		while my == st.shot and busy:
			var u := clampf((_now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
			var a := lerpf(from_a, to_a, u)
			_cam.global_position = center + Vector3(cos(a) * radius, height, sin(a) * radius)
			_cam.look_at(center + Vector3.UP * 1.0, Vector3.UP)
			if u >= 1.0:
				break
			await get_tree().process_frame
	var shot := func(at: Vector3, look: Vector3) -> void:
		st.shot += 1
		_cam.global_position = at
		_cam.look_at(look, Vector3.UP)
	_title.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	_title.add_theme_font_size_override("font_size", 80)
	# 1. Kiertävä yleiskuva toisen penkin puolelta: laavu, nuotio ja penkillä istuja kasvot kameraan päin.
	_fade_to(0.0, 0.8)
	_otsikko_nosta()
	_title.text = "MAKKARANPAISTO"
	_sub.text = "Keskimmäisen laavu. Nuotio rätisee, järvi kimaltaa."
	glide.call("cook", 0.45, 10.0)
	var yaw0 := atan2(d.z, d.x)
	orbit.call(pit, 4.2, 1.6, yaw0 - 0.5, yaw0 - 1.3, 5.0)
	await _testikohta("aloitus")
	await _wait(2.6)
	_title.text = ""
	_sub.text = MAKKARA_LINES[0]
	await _wait(2.6)
	# 2. Lähikuva makkarasta järven puolelta: kääntö ja ruskistuminen, hiillos alla.
	var sausage_mid: Vector3 = food.global_transform * Vector3(0, 0, -0.075)
	shot.call(sausage_mid + d * 0.55 + up * 0.16 - side * 0.12, sausage_mid)
	Sfx.play("whoosh", -14.0, 0.5)
	_sub.text = MAKKARA_LINES[1]
	await _testikohta("paisto")
	await (glide.call("turn", PI, 1.2) as Tween).finished
	glide.call("cook", 1.0, 3.5)
	await _wait(1.6)
	_sub.text = MAKKARA_LINES.slice(2).pick_random()
	await (glide.call("turn", TAU, 1.4) as Tween).finished
	await _wait(1.4)
	# 3. Kuvanvaihto: tikku maahan nuotiota kohti, paistettu makkara (sinappi päällä) käteen, syöjän edestä.
	food.queue_free()
	tint.clear()
	food = Ruoka.makkara("nuotio")
	_props.add_child(food)
	for mi in food.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("pehmea", true)
	st.food = food
	makkara_cast.food = food
	st.kasi = true
	st.turn = 0.0
	var butt: Vector3 = hero.global_position + right * 0.32 + front * 0.1
	var lie_dir := (Vector3(pit.x, 0, pit.z) - Vector3(butt.x, 0, butt.z)).normalized()
	var b0 := Vector3(butt.x, _maa(butt, floor_y) + 0.01, butt.z)
	var b1p := butt + lie_dir * (stick_len + MAKKARA_TIKKU_TAKA)
	var b1 := Vector3(b1p.x, _maa(b1p, floor_y) + 0.01, b1p.z)
	stick.global_transform = Transform3D(Basis.looking_at((b1 - b0).normalized(), Vector3.UP), b0 + (b1 - b0).normalized() * MAKKARA_TIKKU_TAKA)
	# Syöjän edestä vasemmalta viistosti: suoraan edestä nyrkki peittää haukun (ruoka nousee nyrkistä suuhun).
	var head0: Vector3 = hero.to_global(hero.bone_position("Head"))
	shot.call(head0 + front * 0.8 - right * 0.45 + Vector3(0, -0.05, 0), head0 + front * 0.08 + Vector3(0, -0.15, 0))
	_sub.text = "Valmis! Makkara tikusta käteen ja sinappia päälle."
	await _wait(1.6)
	await _testikohta("syonti")
	await bite.call()
	_sub.text = "Kuuma, mutta pakko maistaa."
	await bite.call()
	_sub.text = "Nam. Paras makkara ikinä, joka kerta."
	await bite.call()
	await _wait(1.2)
	# 4. Loppu: kamera vetäytyy järven puolelle, nuotio jää palamaan.
	shot.call(pit + d * 5.0 - side * 1.5 + Vector3(0, 2.0, 0), pit + side * 0.6 + Vector3(0, 0.7, 0))
	_sub.text = "Nuotio hiipuu hiillokseksi. Keskimmäisen pinta kimaltaa."
	await _testikohta("loppu")
	await _wait(2.4)
	_sub.text = ""
	await _end(func() -> void:
		get_tree().process_frame.disconnect(upd)
		if is_instance_valid(crackle):
			crackle.stop()
		_cam.fov = 50.0
		makkara_cast = {}
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Istahdus Keskimmäisen laavun nuotiolle ilman makkaraa (main.gd _laavu_rest, V-755): sama penkki ja nuotio kuin
## makkaranpaistossa, kädet reisillä, yksi hidas kamera-ajo. Ei kirjoita pelin tilaa.
func laavu_lepo(pit: Vector3, lake: Vector3, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 50.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var d := Vector3(lake.x, 0, lake.z).normalized()
	var side := d.cross(Vector3.UP)
	var front := -side
	var bench := pit + side * MAKKARA_PENKKI
	var ground := _maa(bench, pit.y)
	var fire := nuotio(_props)
	fire.global_position = pit
	var hehku: OmniLight3D = fire.get_node("Hehku")
	var crackle := Sfx.loop_on(fire, "nuotio", -4.0)
	var hero: Node3D = Looks.make(_props, Looks.player())
	Looks.add_cap(hero)
	hero.play("Sitting_Idle", 0.0)
	var seat_y := ground + MAKKARA_ISTUIN
	Pose.seat(hero, front, Vector3(bench.x, seat_y, bench.z))
	var floor_y := _maa(bench + front * 0.5, ground)
	Pose.feet_to_floor(hero, floor_y, front)
	for i in 3:
		await get_tree().process_frame
	Pose.nojaa_eteen(hero, 0.22)
	Pose.pakarat_pintaan(hero, _props, seat_y)
	Pose.feet_to_floor(hero, floor_y, front)
	await get_tree().process_frame
	Pose.hands_on_thighs(hero, _props)
	laavu_cast = {"hero": hero, "seat_y": seat_y}
	var t0 := _now_ms()
	var aja := func() -> void:
		if not is_instance_valid(hehku):
			return
		var t := (_now_ms() - t0) / 1000.0
		hehku.light_energy = 1.8 + 0.35 * sin(t * 9.0) + 0.2 * sin(t * 23.0)
		var a := atan2(d.z, d.x) - 0.35 - 0.055 * t
		_cam.global_position = pit + Vector3(cos(a) * 3.7, 1.45, sin(a) * 3.7)
		_cam.look_at(pit.lerp(bench, 0.45) + Vector3.UP * 0.75, Vector3.UP)
	aja.call()
	get_tree().process_frame.connect(aja)
	_fade_to(0.0, 0.8)
	_sub.text = "Istahdit laavulle. Nuotio rätisee, ja Keskimmäisen pinta kimaltaa."
	await _testikohta("istuu")
	await _wait(3.2)
	_sub.text = "Ei kiire minnekään."
	await _wait(2.4)
	_sub.text = ""
	await _end(func() -> void:
		get_tree().process_frame.disconnect(aja)
		if is_instance_valid(crackle):
			crackle.stop()
		laavu_cast = {}
		done.call())


var laavu_cast := {}  # testille


# --- Palju ----------------------------------------------------------------------------

const Palju := preload("res://scripts/palju.gd")
const PALJU_LINES := ["Kamiina hehkuu, vesi höyryää. Hartiat antavat periksi.", "Kuuma vesi ja viileä ilma. Tähän vois jäädä.",
	"Tuolla on järvi, ja täällä on lämmin."]
const PALJU_KASIKULMA := 0.92  # käsivarret reunalla: kulma istujan selän suunnasta sivulle (rad)
var palju_cast := {}  # testille


## Paljussa istuminen (main.gd _palju_lepo, V-755): pelaaja uimahousuissa penkillä selkä seinää vasten, käsivarret
## reunalla ja kasvot järvelle. palju = palju.gd:n solmu, lake = suunta järvelle maailmassa. Ei kirjoita pelin tilaa.
func palju_lepo(palju: Node3D, lake: Vector3, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 50.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var d := Vector3(lake.x, 0, lake.z).normalized()
	var c := palju.global_position
	var up := Vector3.UP
	var hero: Node3D = Looks.make(_props, swim_look(Looks.player()))
	hero.play("Sitting_Idle", 0.0)
	var seat := c - d * Palju.ISTUIN_R + up * Palju.PENKKI_Y
	Pose.seat(hero, d, seat)
	Pose.feet_to_floor(hero, c.y + Palju.POHJA_Y, d)
	for i in 3:
		await get_tree().process_frame
	Pose.pakarat_pintaan(hero, _props, seat.y)
	Pose.feet_to_floor(hero, c.y + Palju.POHJA_Y, d)
	var right := hero.global_basis.x
	for q: Array in [["_r", 1.0], ["_l", -1.0]]:
		var lr: String = q[0]
		var ulos := (-d * cos(PALJU_KASIKULMA) + right * float(q[1]) * sin(PALJU_KASIKULMA)).normalized()
		var tangentti := (d * sin(PALJU_KASIKULMA) + right * float(q[1]) * cos(PALJU_KASIKULMA)).normalized()
		var ranne := c + ulos * 0.95 + up * (Palju.REUNA_Y + 0.035)
		var olka: Vector3 = hero.to_global(hero.bone_position("upperarm" + lr))
		var inv := hero.global_transform.affine_inverse()
		hero.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * ranne, inv * ((olka + ranne) * 0.5 - d * 0.35 + up * 0.12))
		hero.set_ik_orient("arm" + lr, Pose.palm_down(inv.basis * tangentti, lr == "_l"), 1.0)
		hero.set_open_hand(lr, 0.6)
	hero.set_override("neck_01", Vector3.RIGHT, 0.06)
	var hoyry: Node3D = palju.hoyrya(_props, 26)
	hoyry.global_position = c + up * Palju.VESI_YLA
	palju_cast = {"hero": hero, "seat": seat, "front": d}
	var paa: Vector3 = hero.to_global(hero.bone_position("Head"))
	var kuva := func(a: Vector3, b: Vector3, katse: Vector3, sec: float) -> void:
		var t0 := _now_ms()
		while busy:
			var u := clampf((_now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
			_cam.global_position = a.lerp(b, smoothstep(0.0, 1.0, u))
			_cam.look_at(katse, up)
			if u >= 1.0:
				return
			await get_tree().process_frame
	_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	_title.add_theme_font_size_override("font_size", 80)
	_cam.global_position = c + d * 3.3 + right * 1.7 + up * 2.0
	_cam.look_at(c + up * 0.75, up)
	_fade_to(0.0, 0.8)
	_otsikko_nosta()
	_title.text = "PALJU"
	_sub.text = PALJU_LINES[0]
	await _testikohta("yleis")
	await kuva.call(c + d * 3.3 + right * 1.7 + up * 2.0, c + d * 2.7 + right * 1.2 + up * 1.85, c + up * 0.75, 3.6)
	_title.text = ""
	_sub.text = PALJU_LINES[1]
	Sfx.play("roiske", -16.0, 0.8)
	_cam.global_position = paa + d * 1.05 + right * 0.55 + up * 0.18
	_cam.look_at(paa - up * 0.12, up)
	await _testikohta("lahi")
	await kuva.call(paa + d * 1.05 + right * 0.55 + up * 0.18, paa + d * 1.0 + right * 0.3 + up * 0.16, paa - up * 0.12, 3.6)
	_sub.text = PALJU_LINES[2]
	_cam.global_position = c - d * 2.3 + right * 1.0 + up * 1.95
	_cam.look_at(c + d * 6.0 - up * 0.9, up)  # pää ja altaan reuna alatekstin yläpuolella
	await _testikohta("jarvi")
	await kuva.call(c - d * 2.3 + right * 1.0 + up * 1.95, c - d * 2.6 + right * 1.1 + up * 2.2, c + d * 6.0 - up * 0.9, 3.8)
	_sub.text = ""
	await _end(func() -> void:
		palju_cast = {}
		_cam.fov = 50.0
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Maan korkeus pisteen kohdalla säteellä ylhäältä (ohittaa hahmot ja muut liikkuvat kappaleet); varalla fallback.
func _maa(p: Vector3, fallback: float) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, fallback + 3.0, p.z), Vector3(p.x, fallback - 3.0, p.z))
	var ex: Array[RID] = []
	for i in 4:
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return fallback
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
			ex.append(hit.rid)
			continue
		return (hit.position as Vector3).y
	return fallback


# --- Savusaunan löyly ---------------------------------------------------------------

const SAUNA_LINES := ["Löyly puree korvia. Ei kiirettä mihinkään.", "Savun ja tervan tuoksu. Ihan puhdas olo.",
	"Ei tätä kaupungissa saa.", "Hartiat rentoutuu vihdoinkin.", "Hiki virtaa selässä. Hiljaista."]
## Rungon kehyksessä (mokki.gd _build_savusauna): ylälaude takaseinällä, kiuas oven vieressä, kiulu alalauteella.
## Istujan juuri on jalkojen kohdalla ja lantio 0,33 m sen takana (SIT_PELVIS), polvet n. 0,12 m edessä. Ylälauteen
## etureuna on z = -0,375: juuri z = -0,42 vie polvet reunan yli (sääret eivät mene lauteen läpi) ja jalat alalauteen päälle.
const SAUNA_SIT_Z := -0.42
const SAUNA_HERO := Vector3(0.5, 0.6, SAUNA_SIT_Z)
const SAUNA_STONES := Vector3(0.9, 1.02, 0.5)
const SAUNA_KIULU_W := Vector3(1.15, 0.76, -0.15)
const LADLE_LEN := 0.78
## Saunan asettelu rungon kehyksessä (oletus savusauna). hero = istumapaikka, face = katseen suunta, stones = kivet,
## over = kauhan kaatokohta, kiulu = vesi, rest_cup = kauhan lepopaikka, ember / window = valot, coals = hiillos
## pesässä (null = ei näkyvää pesää), kiulu_prop = kiulu tuodaan mukana, shell = välianimaation seinät ja katto
## (Rect2 x/z, korkeus; null = saunalla omat), shots = kamerakuvat [alku, loppu, katse alku, katse loppu, s] (yleis,
## kiuas, lähi, vetäytyvä). Santtu tuo kaljat: door = ovelta sisään (reitti), stand = ojentaa kaljan, seat = viereen
## lauteelle, santtu_shot = kuva ovelle, bench_y = istuinlauteen yläpinta (pefletti; puuttuu = mitataan).
const SAUNA_SAVU := {
	"title": "SAVUSAUNA", "intro": "Hämärä, noen ja tervan tuoksu. Kiuas hehkuu.",
	"hero": SAUNA_HERO, "face": Vector3(0, 0, 1), "stones": SAUNA_STONES, "over": SAUNA_STONES + Vector3(-0.05, 0.28, -0.05),
	"kiulu": SAUNA_KIULU_W, "rest_cup": Vector3(0.82, 0.62, -0.3), "kiulu_prop": false,
	"ember": SAUNA_STONES + Vector3(-0.55, -0.55, 0.0), "ember_shadow": true, "window": Vector3(-1.4, 1.25, -0.3),
	"coals": Vector3(0.82, 0.08, 0.32), "haze": Vector3(0, 1.75, 0), "haze_ext": Vector3(1.4, 0.15, 1.2), "shell": null,
	"shots": [[Vector3(-1.3, 1.25, 1.2), Vector3(-1.15, 1.3, 0.95), Vector3(0.4, 1.0, -0.5), Vector3(0.5, 1.15, -0.55), 4.0],
		[Vector3(-0.75, 1.35, 0.55), Vector3(-0.7, 1.3, 0.5), Vector3(0.85, 0.95, 0.15), Vector3(0.85, 1.0, 0.2), 4.0],
		[Vector3(0.05, 1.5, 0.15), Vector3(0.15, 1.55, -0.05), Vector3(0.5, 1.55, -0.75), Vector3(0.5, 1.6, -0.75), 4.5],
		[Vector3(-1.0, 1.4, 0.9), Vector3(-1.3, 1.45, 1.2), Vector3(0.6, 1.0, -0.2), Vector3(0.5, 1.1, -0.4), 7.0]],
	"door": [Vector3(-0.8, 0.12, 2.1), Vector3(-0.8, 0.09, 0.95)], "stand": Vector3(-0.2, 0.09, 0.42),
	"seat": Vector3(-0.45, 0.6, SAUNA_SIT_Z), "bench_y": 1.035,  # ylälauteen yläpinta (mokki.gd SAUNA_BENCH_Y + puolet paksuudesta)
	"santtu_shot": [Vector3(1.3, 1.55, -0.62), Vector3(1.2, 1.5, -0.52), Vector3(-0.7, 1.0, 1.2), Vector3(-0.2, 1.0, 0.3), 6.0],
}
## Tynnyrisauna (mokki.gd _build_keskimmainen, _build_barrel): rungon kehys perävaunun keskellä maan tasossa, +Z ovelle.
## Tynnyrin keskiviiva y 1,55, säde 1,05, päädyt z ±1,6; barrel = [säde, keskiviiva, puolipituus] rakentaa sisustan
## (_barrel_room): löylyhuone takana, väliseinä lasiovella (TYN_PART_Z), pukuhuone ja oven seinä (TYN_DOOR_WALL_Z).
## Istujat ylälauteella -X-kyljellä kasvot +X:ään (-X = lauteen takareuna, +X = etureuna); kiuas takanurkassa +X-puolella
## jää hahmon vasemmalle kädelle (-Z). hip / seat_hip = lantion paikka (xz), johon istuja sovitetaan laskemalla
## (_istu_laudelle: pakaroiden alin piste paistetusta verkosta lauteen pintaan); hero ja seat ovat vain alkuarvaukset.
## Santtu tulee ulko-ovesta pukuhuoneen ja lasioven kautta ja istuu hahmon oikealle puolelle (+Z).
const TYN_PART_Z := 0.2  # löylyhuone 1,8 m (takapääty z -1,6), pukuhuone 1,4 m
const TYN_DOOR_WALL_Z := 1.6  # mokki.gd DOOR_WALL_Z: ulko-ovi tynnyrin päädyssä, ei terassia
const TYN_BENCH_Y := 1.15  # ylälauteen yläpinta: lattia 0,68 + istumakorkeus (jalkapohjat lattialla)
const TYN_BENCH_FRONT := -0.38  # ylälauteen etureuna (x)
const TYN_KIUAS := Vector3(0.25, 0, -1.25)
## Santun istumarepliikit laavun tynnyrisaunassa (lay.istuu, V-649): mökin repliikit puhuvat mökistä.
const SAUNA_SANTTU_SIT_TYNNYRI := ["Kippis! Kylän sauna, ja lämmin ku pesä.", "Aaah. Tynnyri se vasta löylyn pittää.",
	"Heitä vielä yks, ei se meitä tapa."]
const SAUNA_TYNNYRI := {
	"title": "TYNNYRISAUNA", "istuu": SAUNA_SANTTU_SIT_TYNNYRI, "intro": "Lämmin puu, pieni kiuas nurkassa ja lasiovesta kajastaa pukuhuone.",
	"keila": false, "usva": 0.55,  # ahdas tynnyri: ikkunan keila ja täysi usva täyttivät koko kuvan haalealla sironnalla
	"hero": Vector3(-0.3, 0.68, -1.12), "hip": Vector3(-0.64, 0, -1.12), "face": Vector3(1, 0, 0), "ladle": 0.55,
	"bench_y": TYN_BENCH_Y, "floor_y": 0.68, "views": Vector3(-0.45, 1.35, -0.75),
	"stones": TYN_KIUAS + Vector3(0, 1.32, 0), "over": TYN_KIUAS + Vector3(-0.05, 1.62, 0.0),
	"kiulu": Vector3(0.25, 0.92, -0.8), "rest_cup": Vector3(0.2, 0.98, -0.8),  # kiulu lattialla kiukaan edessä
	"kiulu_prop": true, "ember": TYN_KIUAS + Vector3(-0.3, 0.9, 0.0), "ember_shadow": false, "window": Vector3(0.0, 1.75, -1.3),
	"coals": null, "haze": Vector3(0.0, 2.15, -0.8), "haze_ext": Vector3(0.45, 0.08, 0.6), "shell": null,
	"barrel": [1.05, 1.55, 1.6],
	"shots": [[Vector3(0.55, 1.85, -0.15), Vector3(0.5, 1.85, -0.25), Vector3(-0.35, 1.45, -1.1), Vector3(-0.35, 1.5, -1.05), 4.0],
		[Vector3(-0.15, 1.75, -0.55), Vector3(-0.1, 1.7, -0.62), TYN_KIUAS + Vector3(0, 1.3, 0), TYN_KIUAS + Vector3(0, 1.32, 0), 4.0],
		[Vector3(0.15, 1.82, -0.9), Vector3(0.1, 1.84, -0.95), Vector3(-0.64, 1.9, -1.12), Vector3(-0.64, 1.92, -1.12), 4.5],
		[Vector3(0.3, 1.85, -0.5), Vector3(0.62, 1.82, -0.72), Vector3(-0.6, 1.55, -0.95), Vector3(-0.62, 1.55, -0.75), 7.0]],
	"door": [Vector3(0.0, 0.68, 1.3), Vector3(-0.05, 0.68, 0.5), Vector3(-0.05, 0.68, 0.0)], "stand": Vector3(-0.05, 0.68, -0.25),
	"seat": Vector3(-0.3, 0.68, -0.25), "seat_hip": Vector3(-0.64, 0, -0.25),
	"santtu_shot": [Vector3(0.3, 1.85, -1.42), Vector3(0.28, 1.85, -1.35), Vector3(-0.05, 1.55, 0.3), Vector3(-0.3, 1.6, -0.45), 6.0],
}
## Jos Helena tuli mopon takana asemalaiturilta (rikos/helena.gd), Uiton saunalle tulee Santun sijaan Helena (alasti kuten kaikki saunassa)
## (main.gd helena_vaalassa -> sauna_guest = "helena").
const SAUNA_HELENA_IN := ["Täällä on kuuma... ja kylmät kaljat. Mahdutaanko?", "Lämmintä ja kylmää, ihan niinku mää toivoin. Tässä, sun kylmä."]
const SAUNA_HELENA_SIT := ["Kippis, komistus. Tää on parempaa kuin ravintolavaunu.", "Aaah. Lämmintä on, mutta sun vieressä lämpimämpää."]
var sauna_guest := ""  # "" = Santtu, "helena" = Helena
const SAUNA_SANTTU_IN := ["Mahtuuko tänne? Otin kylmät mukaan.", "Löylyä ilman kaljaa? Ei tule kysymykseenkään.",
	"Kuulin ku kiuas sihahti. Tässä, kylmää."]
const SAUNA_SANTTU_SIT := ["Kippis! Tää on mökin paras hetki.", "Aaah. Tätä varten tää mökki on olemassa.",
	"Heitä vielä yks, ei se meitä tapa."]
## Sama muualla kuin Santun mökillä (lay.muualla: Uiton sauna Vaalassa, V-750).
const SAUNA_SANTTU_SIT_MUUALLA := ["Kippis! Tää on reissun paras hetki.", "Aaah. Tukkilaiset on tienny, mihin saunan tekkee.",
	"Heitä vielä yks, ei se meitä tapa."]


## Saunassa alasti ja paljain jaloin, löylystä punertava iho (ei vaatteita, kenkiä, päähinettä eikä kelloa).
static func sauna_look(base: Dictionary) -> Dictionary:
	var look: Dictionary = base.duplicate()
	for k in ["tracksuit", "jeans", "belt_y", "net_shirt", "suspenders", "workwear", "flannel", "chain", "shirt_puff", "pants_puff",
			"shoe", "shoe_rough", "vest_open", "ski_suit", "glam", "crop_y", "tube_y", "denim", "skirt", "gown", "cap", "sandels",
			"stripe_color", "coat_hem", "string_bikini", "asu", "niitit", "porukka", "paita", "housut", "varsi", "tuck", "toppa", "kintaat", "huivi"]:  # ei vaatteita, kenkiä, päähinettä eikä niittirannekkeita saunassa
		look.erase(k)
	# Suomalaiseen tapaan saunaan alasti ja paljain jaloin, miehet ja naiset (ei uimapukua, paitaa eikä kenkiä tai sukkia).
	# Pelaajan rannekello ja -koru jäävät pois (kello: false, looks.gd _add_player_gear).
	look.merge({"stripes": false, "shine": 0.0, "mpfb_shirt": "none", "mpfb_pants": "none", "barefoot": true, "sleeve_x": 0.0,
		"shoes": Color(0.86, 0.62, 0.52), "bare_skin": Color(0.96, 0.68, 0.58), "kello": false}, true)
	return look


## Saunassa istutaan polvet hieman erillään (Sitting_Idle pitää reidet yhdessä): haara ei jää kameran puoleisen reiden
## taakse. Istuessa reisi on vaakasuorassa eteen (+Z), joten levitys on kierto pystyakselin ympäri: vasen polvi +X.
const SAUNA_POLVET := 0.2


static func sauna_polvet(ch: Node3D) -> void:
	ch.set_override("thigh_l", Vector3.UP, SAUNA_POLVET)
	ch.set_override("thigh_r", Vector3.UP, -SAUNA_POLVET)


var sauna_cast := {}  # testikoukku (arki_kuvat): {"hero", "st"}


## Löylyssä käynti: hämärä savusauna sisältä, kiuas hehkuu. Hahmo istuu ylälauteella, heittää pitkävartisella
## kauhalla löylyä kiukaalle ja nauttii rauhassa; kalja mukana, niin hörppy löylyn päälle. frame = saunan
## rungon kehys (Mokki.sauna_frame). Lyhyt tunnelmapala, ei päivän lopetus (ks. main.gd _sauna_cutscene).
## lay = saunan asettelu (SAUNA_SAVU:n avaimet korvaavat, esim. mökin sisäsauna), santtu = Santtu tulee löylyihin ja
## tuo kaljat, hide = välianimaation ajaksi piilotettavat solmut (esim. sisätilan kävelijä), juttu = Santun kanssa
## käytävä keskustelu, kun hän on istunut ([ryhmä, teksti], ryhmä "santtu" tai "pelaaja", ks. arki_repliikit.gd).
## Saunan höyry (tilavuussumu): usva [alku, enimmäis, lisäys löylyä kohti] (tiheys 1/m), usvakerroksen korkeus lauteiden
## yläpuolella (m) ja löylypilvi [koko lopussa m, tiheys alussa, kesto s].
const SAUNA_USVA := Vector3(0.11, 0.45, 0.09)  # kohina (keskiarvo n. 0,5) harventaa: tiheydet sen mukaan
const SAUNA_USVA_KORKEUS := 0.9
const SAUNA_PILVI := Vector3(1.5, 2.0, 2.6)
## Rajaus: pään yläpinta Head-luusta (m), pään ylin sallittu kohta (osuus ruudusta, yläpalkki 0,11) ja aloituskuvan pään
## paikka (x sivulla, y): otsikko toiselle puolelle.
const SAUNA_PAA_YLA := 0.2
const SAUNA_PAA_MIN_Y := 0.17
const SAUNA_ALKU_RAJAUS := Vector2(0.66, 0.22)
const MPFB_IHO := "res://shaders/mpfb_skin.gdshader"


## Hiki iholle: hahmon ihon (mpfb_skin) karheus laskee määrän (0..1) mukaan, iho kiiltää löylyssä. Alkuperäinen
## karheus muistetaan materiaalin metatietoon.
func _hiki(ch: Node3D, maara: float) -> void:
	for mi: MeshInstance3D in ch.find_children("*", "MeshInstance3D", true, false):
		var sm := mi.material_override as ShaderMaterial
		if sm == null or sm.shader == null or sm.shader.resource_path != MPFB_IHO:
			continue
		if not sm.has_meta("rough0"):
			sm.set_meta("rough0", sm.get_shader_parameter("rough") if sm.get_shader_parameter("rough") != null else 0.62)
		sm.set_shader_parameter("rough", lerpf(float(sm.get_meta("rough0")), 0.26, maara))


func sauna_relax(frame: Transform3D, has_beer: bool, done: Callable, lay: Dictionary = {}, santtu := false,
		hide: Array = [], juttu: Array = []) -> void:
	var L: Dictionary = SAUNA_SAVU.merged(lay, true)
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 58.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var hidden: Array = []
	for n in hide:
		if is_instance_valid(n) and n.visible:
			n.visible = false
			hidden.append(n)
	var at := func(p: Vector3) -> Vector3: return frame * p
	# Hahmon oma kehys: paikat (kalja, pyyhe) annetaan kuin istuisi kasvot +Z:aan, kääntö katseen suuntaan.
	var hero_rot := Basis(Vector3.UP, B.yaw_to(L.face) - PI)
	var hl := func(v: Vector3) -> Vector3: return frame * (L.hero + hero_rot * v)
	if L.shell != null:
		_sauna_shell(frame, L.shell)
	if L.get("barrel") != null:
		_barrel_room(frame, L.barrel)
	# Hämärä: aurinko ja taivaan valo pois, valo tulee hiillokselta ja pienestä ikkunasta.
	var saved := [sun.light_energy, env.ambient_light_energy, env.glow_intensity, env.glow_bloom, env.reflected_light_source,
		env.volumetric_fog_enabled, env.volumetric_fog_density, env.volumetric_fog_length, env.volumetric_fog_temporal_reprojection_amount,
		env.volumetric_fog_ambient_inject, env.volumetric_fog_albedo]
	# Löylyhöyry tilavuussumuna (FogVolume): vain saunan omat sumutilavuudet, ei yleistä sumua. Lyhyt pituus = tarkka
	# ruudukko pienessä huoneessa; valot (hiillos, ikkuna) siroavat höyrystä.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 9.0
	env.volumetric_fog_temporal_reprojection_amount = 0.55  # kuvan vaihdossa vanha sumu ei jää haamuksi
	env.volumetric_fog_ambient_inject = 0.0  # ympäristövalo latisti höyryn tasaiseksi harmaaksi: valo tulee hiillokselta
	env.volumetric_fog_albedo = Color(1.0, 0.97, 0.94)
	sun.light_energy = 0.12
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED  # ei sinistä taivasheijastusta tervatuista hirsistä
	env.ambient_light_energy = 0.14
	env.glow_intensity = 0.8
	env.glow_bloom = 0.12
	var ember := OmniLight3D.new()
	ember.light_color = Color(1.0, 0.45, 0.16)
	ember.light_energy = 1.6
	ember.omni_range = 3.6
	ember.omni_attenuation = 1.4
	ember.shadow_enabled = L.ember_shadow
	ember.light_volumetric_fog_energy = 0.45  # kiukaan vieressä höyryssä täysi sironta haalisti kuvan ja teki kivien ylle valopallon
	_props.add_child(ember)
	ember.global_position = at.call(L.ember)
	var window := OmniLight3D.new()
	window.light_color = Color(0.62, 0.74, 1.0)
	window.light_energy = 0.9
	window.omni_range = 3.4
	window.light_volumetric_fog_energy = 0.25  # sininen ikkunavalo ei sinistä koko höyryä
	_props.add_child(window)
	window.global_position = at.call(L.window)
	if L.coals != null:
		for k in 7:  # hiillos pesässä
			B.mesh(_props, B.sphere(0.035 + (k % 3) * 0.012, 6), at.call(L.coals + Vector3((k % 3) * 0.1, 0, k * 0.05)),
				Color.WHITE).material_override = B.unshaded(Color(1.6, 0.45 + (k % 2) * 0.2, 0.08))
	if L.kiulu_prop:
		var ki: Vector3 = L.kiulu - Vector3(0, 0.12, 0)
		B.mesh(_props, B.cyl(0.13, 0.1, 0.24, 10), at.call(ki), Color(0.55, 0.4, 0.25))
		B.mesh(_props, B.cyl(0.12, 0.12, 0.01, 10), at.call(ki + Vector3(0, 0.1, 0)), Color(0.3, 0.38, 0.42))
	# Ylälauteella, kasvot oveen ja kiukaaseen päin (savusaunassa +Z). Kiuas jää vasemmalle kädelle.
	var hero := Looks.make(_props, sauna_look(Looks.player()))
	hero.global_position = at.call(L.hero)
	hero.global_rotation.y = frame.basis.get_euler().y + B.yaw_to(L.face)
	hero.play("Sitting_Idle", 0.0)
	sauna_polvet(hero)
	var sit_off := Vector3.ZERO  # juuri - (lantio lauteen pinnassa): Santun istumapaikka samalla sovituksella
	if L.has("hip"):
		sit_off = _istu_laudelle(hero, at.call(L.hip), (frame * Vector3(0, L.bench_y, 0)).y)
	_pefletti(hero, (frame * Vector3(0, L.bench_y, 0)).y if L.has("bench_y") else NAN)
	var ladle := Node3D.new()
	var ladle_len: float = L.get("ladle", LADLE_LEN)  # ahtaassa tynnyrisaunassa lyhyempi kauha (kiuas lähellä)
	B.tube(ladle, Vector3.ZERO, Vector3(0, 0, -ladle_len), 0.014, Color(0.55, 0.42, 0.26))
	B.mesh(ladle, B.cyl(0.06, 0.045, 0.06, 10), Vector3(0, 0.0, -ladle_len), Color(0.5, 0.36, 0.22))
	_props.add_child(ladle)
	var can: Node3D
	if has_beer and not santtu:
		can = sauna_can()
		Ote.hold(hero, "_r", can, 0.033, Juomat.ote("tolkki"), {"pysty": 1.0})  # oma kalja kädessä alusta asti
	# Kädet IK:lla: vasen ohjaa kauhan kuppia (cup). Kalja on oikeassa kädessä sylinteriotteella (Ote): levossa pystyssä
	# reiden päällä, hörpyssä (sip 0..1) käsi tuo tölkin suun suulle ja tölkki kallistuu kasvoja kohti (set_grip_up).
	# reach 0..1: oikea käsi ojentuu kohtaan reach_to (Santun ojentama kalja).
	var st := {"cup": Vector3.ZERO, "pour": 0.0, "lean": 0.0, "back": 0.0, "sip": 0.0, "t": 0.0, "shot": 0, "can": can,
		"reach": 0.0, "reach_to": Vector3.ZERO, "hand_rest": Vector3.ZERO, "lip_off": Vector3.ZERO, "sit_off": sit_off}
	var hiki := [0.0]  # ihon kiilto 0..1: kasvaa löylyistä (_hiki), hahmon ihon karheus laskee
	var hiki_nyt := [0.0]
	var rest_cup: Vector3 = at.call(L.rest_cup)  # kauha kiulun vieressä nojallaan
	st.cup = rest_cup
	var upd := func() -> void:
		if not is_instance_valid(hero):
			return
		st.t += get_process_delta_time()
		ember.light_energy = 1.5 + 0.18 * sin(st.t * 7.0) + 0.1 * sin(st.t * 17.3)
		if absf(hiki_nyt[0] - hiki[0]) > 0.01:  # hiki kihoaa iholle hitaasti
			hiki_nyt[0] = move_toward(hiki_nyt[0], hiki[0], get_process_delta_time() * 0.25 * pikakelaus)
			_hiki(hero, hiki_nyt[0])
			var vieras: Node3D = st.get("santtu")
			if is_instance_valid(vieras):
				_hiki(vieras, hiki_nyt[0])
		hero.set_override("spine_01", Vector3.RIGHT, st.lean * 0.35 - st.back * 0.12)
		hero.set_override("neck_01", Vector3.RIGHT, st.back * 0.4 + st.sip * 0.3)
		var sh: Vector3 = hero.to_global(hero.bone_position("upperarm_l"))
		var cup: Vector3 = st.cup
		var hand := cup - (cup - sh).normalized() * ladle_len
		var side: Vector3 = hero.global_basis.x * -0.45
		var cn: Node3D = st.get("can")  # oma tai Santun tuoma kalja
		hero.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", hero.to_local(hand), hero.to_local(sh + side + Vector3(0, -0.4, 0)))
		var grip: Vector3 = hero.to_global(hero.bone_position("hand_l"))
		ladle.global_position = grip
		if grip.distance_to(cup) > 0.05:
			ladle.look_at(cup, Vector3.UP)
			ladle.rotate_object_local(Vector3.FORWARD, st.pour)
		var hand_r: Vector3 = hero.to_global(hero.bone_position("hand_r"))
		var shr: Vector3 = hero.to_global(hero.bone_position("upperarm_r"))
		var pole: Vector3 = hero.to_local(shr + hero.global_basis.x * 0.4 + Vector3(0, -0.4, 0))
		if is_instance_valid(cn) and hero.has_grip("_r"):
			# Kalja kädessä: levossa tölkin pohja oikean reiden päällä, hörpyssä (sip) tölkin suu suulla ja tölkki
			# kallistuu kasvoja kohti (hahmon +Z = taakse). Käden paikka = kohde - (tölkin kohta - käsi); ero riippuu
			# ranteen asennosta (pysty), joten se haetaan muutamalla kierroksella samassa ruudussa (ei riipu ruudun
			# tahdista). Tölkin paikka luusta eikä solmusta: BoneAttachment3D päivittyy vasta ruudun lopussa.
			var tilt := (Vector3.UP * cos(1.05) + hero.global_basis.z * sin(1.05)).normalized()
			hero.set_grip_up("_r", Vector3.UP.slerp(tilt, st.sip))
			var head: Vector3 = hero.to_global(hero.bone_position("Head"))
			var mouth := head + hero.global_basis.z * -0.11 + Vector3(0, -0.05, 0)
			var thigh: Vector3 = hero.to_global(_thigh_top(hero, st))
			var sk: Skeleton3D = hero.skeleton
			var hi := sk.find_bone("hand_r")
			var base_local: Vector3 = cn.transform * Vector3.ZERO  # tölkin pohja käden luun avaruudessa (Ote.hold)
			var lip_local: Vector3 = cn.transform * Vector3(0, Juomat.korkeus("tolkki"), 0)  # tölkin suu
			# Levossa IK:n vihje alas ja hieman taakse: kyynärpää riippuu vartalon vieressä ja kyynärvarsi on
			# loiva, reiden suuntainen. Sivulle osoittava vihje nosti kyynärpään sivulle ja kyynärvarsi osoitti
			# n. 30° alas nivusiin, eikä ranne (peukalon puolelle 18°; IK:n käsivarressa pysty ei koukista
			# kyynärpäätä) jaksanut nostaa tölkkiä pystyyn, koska otteen akseli on vinossa sormia kohti (Ote
			# oblique): tölkki jäi 21-22° vinoon (V-302). Hörpyssä ja ojennuksessa kyynärpää sivulle kuten ennen.
			var rest_off: Vector3 = hero.global_basis.x * 0.1 + hero.global_basis.z * 0.25 + Vector3(0, -0.5, 0)
			var pole_rest: Vector3 = hero.to_local(shr + rest_off)
			var pole_can: Vector3 = pole_rest.lerp(pole, maxf(float(st.sip), float(st.reach)))
			for _k in 3:
				var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(hi)
				var rest_goal: Vector3 = thigh - (hg * base_local - hg.origin)
				st.lip_off = hg * lip_local - hg.origin
				# Juuri otettu kalja: käsi palaa ojennuksesta (reach 1 -> 0) reidelle.
				var goal: Vector3 = rest_goal.lerp(mouth - st.lip_off, st.sip).lerp(st.reach_to, st.reach)
				hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hero.to_local(goal), pole_can)
				hero.refresh_pose()
			st.hand_rest = hero.to_global(hero.bone_position("hand_r"))
		elif st.reach > 0.0:
			# Ojennus Santun kaljaan: lepopaikasta kohti kaljaa.
			hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hero.to_local((st.hand_rest as Vector3).lerp(st.reach_to, st.reach)), pole)
		else:
			# Tyhjä oikea käsi animaation varassa: muistetaan lepopaikka, josta ojennus alkaa.
			hero.clear_ik_chain("arm_r")
			st.hand_rest = hand_r
	get_tree().process_frame.connect(upd)
	sauna_cast = {"hero": hero, "st": st}  # testikoukku (arki_kuvat): Santtu on st.santtu, kun hän istuu
	var glide := func(key: String, to: Variant, sec: float) -> Tween:
		var t := _tween()
		t.tween_method(func(v: Variant) -> void: st[key] = v, st[key], to, sec).set_trans(Tween.TRANS_SINE)
		return t
	# Löylyhöyry: kiukaalta purkautuva pilvi ja hiljalleen leijuva usva katon rajassa.
	# Pehmeät höyrytupsut: kameraan kääntyvä taso, jossa säteittäin häipyvä valkoinen.
	var puff_tex := GradientTexture2D.new()
	puff_tex.fill = GradientTexture2D.FILL_RADIAL
	puff_tex.fill_from = Vector2(0.5, 0.5)
	puff_tex.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 0.55))
	pg.set_color(1, Color(1, 1, 1, 0.0))
	pg.add_point(0.45, Color(1, 1, 1, 0.25))
	puff_tex.gradient = pg
	var steam_mat := StandardMaterial3D.new()
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.vertex_color_use_as_albedo = true
	steam_mat.albedo_texture = puff_tex
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # varjostettuna hiilloksen vastavalo tummentaa
	steam_mat.albedo_color = Color(0.62, 0.55, 0.5)
	steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var make_steam := func(amount: int, life: float, vel: float, sz: float, burst: bool) -> CPUParticles3D:
		var p := CPUParticles3D.new()
		p.one_shot = burst
		p.emitting = not burst
		p.visible = not burst
		p.amount = amount
		p.lifetime = life
		p.direction = Vector3.UP
		p.spread = 40.0
		p.initial_velocity_min = vel * 0.5
		p.initial_velocity_max = vel
		p.gravity = Vector3(0, 0.15, 0)
		p.damping_min = vel * 0.4
		p.damping_max = vel * 0.7
		p.scale_amount_min = sz * 0.6
		p.scale_amount_max = sz
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.3))
		curve.add_point(Vector2(1, 1.6))
		p.scale_amount_curve = curve
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.0))
		ramp.set_color(1, Color(1, 1, 1, 0.0))
		ramp.add_point(0.15, Color(1, 1, 1, 0.8))
		p.color_ramp = ramp
		var qm := QuadMesh.new()
		qm.size = Vector2(0.5, 0.5)
		qm.material = steam_mat
		p.mesh = qm
		_props.add_child(p)
		return p
	# Usva katon rajassa: tilavuussumu lauteiden yläpuolella (pehmeät reunat), joka sakenee löylystä ja kerääntyy
	# kerta kerralta. Hiukkastupsut näkyivät erillisinä harmaina palloina.
	var haze_ext: Vector3 = L.haze_ext
	# Pyörteinen höyry: 3D-kohina tiheyteen (ilman sitä pilvi oli tasainen pallo ja usva tasainen kerros).
	var kohina := FastNoiseLite.new()
	kohina.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	kohina.frequency = 0.09
	kohina.fractal_octaves = 3
	var pyorre := NoiseTexture3D.new()
	pyorre.width = 48
	pyorre.height = 48
	pyorre.depth = 48
	pyorre.seamless = true
	pyorre.noise = kohina
	var usva := FogVolume.new()
	usva.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	usva.size = Vector3(haze_ext.x * 2.0 + 0.6, haze_ext.y * 2.0 + SAUNA_USVA_KORKEUS, haze_ext.z * 2.0 + 0.6)
	var usva_mat := FogMaterial.new()
	var usva_k: float = L.get("usva", 1.0)  # huoneen usvakerroin: pienessä huoneessa kamera on usvan sisällä
	usva_mat.density = SAUNA_USVA.x * usva_k
	usva_mat.albedo = Color(1.0, 0.97, 0.93)
	usva_mat.edge_fade = 0.6
	usva_mat.density_texture = pyorre
	usva.material = usva_mat
	_props.add_child(usva)
	usva.global_transform = Transform3D(frame.basis, at.call(L.haze + Vector3(0, haze_ext.y - usva.size.y * 0.5 + 0.1, 0)))
	# Löylypilvi: kiukaalta nouseva ja laajeneva höyrypallo (tilavuussumu), jonka hiilloksen valo värjää lämpimäksi.
	var pilvi := FogVolume.new()
	pilvi.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	pilvi.size = Vector3.ONE * 0.3
	var pilvi_mat := FogMaterial.new()
	pilvi_mat.density = 0.0
	pilvi_mat.albedo = Color(1.0, 0.98, 0.95)
	pilvi_mat.edge_fade = 0.9
	pilvi_mat.density_texture = pyorre
	pilvi_mat.emission = Color(0.16, 0.13, 0.11)  # oma heikko hehku: vaalealla seinällä pilvi ei näytä harmaalta savulta
	pilvi.material = pilvi_mat
	_props.add_child(pilvi)
	pilvi.global_position = at.call(L.stones)
	pilvi.visible = false
	var loylypilvi := func() -> void:
		pilvi.visible = true
		var tw := _tween().set_parallel(true)
		tw.tween_method(func(v: float) -> void:
			pilvi.size = Vector3(1.0, 0.8, 1.0) * lerpf(0.25, SAUNA_PILVI.x, v)
			pilvi.global_position = at.call((L.stones as Vector3).lerp(L.haze, v * 0.8))
			pilvi_mat.density = SAUNA_PILVI.y * (1.0 - v) * smoothstep(0.0, 0.08, v), 0.0, 1.0, SAUNA_PILVI.z).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		# Usva sakenee ja jää hieman edellistä sakeammaksi (löyly kerääntyy kattoon).
		var pohja := minf(usva_mat.density + SAUNA_USVA.z * usva_k, SAUNA_USVA.y * usva_k)
		var tu := _tween()
		tu.tween_property(usva_mat, "density", SAUNA_USVA.y * 1.5 * usva_k, 0.9).set_delay(0.3)
		tu.tween_property(usva_mat, "density", pohja, 3.0)
		hiki[0] = minf(hiki[0] + 0.45, 1.0)
	# Ikkunan valokeila höyryssä: viileä valo ikkunasta kohti lauteita (ei varjoa: kärki jää seinän taakse).
	if L.get("keila", true) and L.window != null:
		var keila := SpotLight3D.new()
		keila.light_color = Color(0.72, 0.82, 1.0)
		keila.light_energy = 0.3  # pinnoille vähän (ikkunan pieli paloi valkoisena), höyryssä näkyvä keila
		keila.light_volumetric_fog_energy = 5.0
		keila.spot_range = 4.5
		keila.spot_angle = 13.0
		keila.spot_attenuation = 0.6
		_props.add_child(keila)
		var kohde: Vector3 = at.call(Vector3(L.hero.x, (L.hero as Vector3).y + 0.2, L.hero.z))
		var ikkuna: Vector3 = at.call(L.window)
		var suunta := (kohde - ikkuna).normalized()
		keila.global_position = ikkuna - suunta * 0.35
		keila.look_at(kohde, Vector3.UP if absf(suunta.y) < 0.95 else Vector3.FORWARD)
	# Kipinät hiilloksesta: pieniä hehkuvia pisteitä, jotka nousevat lämmön mukana ja sammuvat.
	if L.coals != null:
		var kipinat := CPUParticles3D.new()
		kipinat.amount = 16
		kipinat.lifetime = 1.6
		kipinat.preprocess = 1.6
		kipinat.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		kipinat.emission_box_extents = Vector3(0.12, 0.02, 0.15)
		kipinat.direction = Vector3.UP
		kipinat.spread = 25.0
		kipinat.initial_velocity_min = 0.25
		kipinat.initial_velocity_max = 0.6
		kipinat.gravity = Vector3(0, 0.25, 0)
		kipinat.damping_min = 0.1
		kipinat.damping_max = 0.3
		kipinat.scale_amount_min = 0.5
		kipinat.scale_amount_max = 1.0
		var kr := Gradient.new()
		kr.set_color(0, Color(2.2, 1.1, 0.35, 1.0))
		kr.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
		kipinat.color_ramp = kr
		var kq := QuadMesh.new()
		kq.size = Vector2.ONE * 0.018
		var km := StandardMaterial3D.new()
		km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		km.vertex_color_use_as_albedo = true
		km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		km.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		km.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		kq.material = km
		kipinat.mesh = kq
		_props.add_child(kipinat)
		kipinat.global_position = at.call(L.coals + Vector3(0.1, 0.06, 0.15))
	var puff: CPUParticles3D = make_steam.call(40, 3.4, 1.3, 1.8, true)
	puff.explosiveness = 1.0
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.2
	puff.global_position = at.call(L.stones)
	var drops := CPUParticles3D.new()
	drops.amount = 18
	drops.lifetime = 0.45
	drops.one_shot = true
	drops.emitting = false
	drops.explosiveness = 0.6
	drops.direction = Vector3.DOWN
	drops.spread = 15.0
	drops.initial_velocity_min = 0.3
	drops.initial_velocity_max = 0.8
	drops.gravity = Vector3(0, -9.0, 0)
	var dm := SphereMesh.new()
	dm.radius = 0.012
	dm.height = 0.024
	dm.material = B.unshaded(Color(0.75, 0.85, 1.0, 0.8))
	drops.mesh = dm
	_props.add_child(drops)
	var throw := func(lines: Array) -> void:
		glide.call("lean", 1.0, 0.8)
		await (glide.call("cup", at.call(L.kiulu), 0.8) as Tween).finished
		Sfx.play("airo", -8.0, 1.2)
		await _wait(0.25)
		var over: Vector3 = at.call(L.over)
		await (glide.call("cup", over, 0.8) as Tween).finished
		await _testikohta("sauna_kauha")
		glide.call("pour", 2.2, 0.3)
		drops.global_position = over
		drops.restart()
		await _wait(0.22)
		puff.visible = true
		puff.restart()
		loylypilvi.call()
		get_tree().create_timer(puff.lifetime - 0.05, true, false, true).timeout.connect(func() -> void:
			if is_instance_valid(puff):
				puff.visible = false)
		Sfx.play("loyly", -5.0)
		_sub.text = lines[0]
		var flare := _tween()
		flare.tween_property(env, "glow_intensity", 1.3, 0.15)
		flare.tween_property(env, "glow_intensity", 0.8, 1.2)
		await _wait(0.5)
		glide.call("pour", 0.0, 0.4)
		glide.call("lean", 0.0, 0.9)
		await (glide.call("cup", rest_cup, 0.9) as Tween).finished
	# Kameraliike sec sekunnissa; uusi kuva (shot-laskuri) katkaisee edellisen liikkeen.
	# rajaus (valinn.): func() kääntää kameran laskettuun rajaukseen joka ruudussa (_rajaa_kuva) look_atin jälkeen.
	var cam_move := func(from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, sec: float, rajaus := Callable()) -> void:
		st.shot += 1
		var my: int = st.shot
		var t0 := _now_ms()
		while my == st.shot and busy:  # _end vapauttaa hahmon ennen kuin busy laskee
			var u := clampf((_now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			_cam.global_position = at.call(from.lerp(to, e))
			_cam.look_at(at.call(look_from.lerp(look_to, e)), Vector3.UP)
			if rajaus.is_valid():
				rajaus.call()
			if u >= 1.0 or not busy:
				break
			await get_tree().process_frame
	# Pää kuvassa: pään yläpinta yläpalkin alla (V-647). Aloituskuvassa hahmo sivuun ja otsikko tyhjälle puolelle.
	var paa := func() -> Vector3: return hero.to_global(hero.bone_position("Head")) + Vector3(0, SAUNA_PAA_YLA, 0)
	var sivu := [0.0]  # aloituskuvan pään vaakapaikka (osuus ruudusta), valitaan ensimmäisestä ruudusta
	# Päät palkin alle: oma (oma = true) ja vieraan (Santtu tai Helena, st.vieras ovelta alkaen).
	var paat_rajaus := func(oma: bool) -> void:
		if oma:
			_rajaa_kuva(paa.call(), Vector2(0.5, SAUNA_PAA_MIN_Y), true)
		var vieras: Node3D = st.get("vieras")
		if is_instance_valid(vieras):
			_rajaa_kuva(vieras.to_global(vieras.bone_position("Head")) + Vector3(0, SAUNA_PAA_YLA, 0), Vector2(0.5, SAUNA_PAA_MIN_Y), true)
	var shot := func(k: int) -> void:
		var sh: Array = L.shots[k] if k >= 0 else L.santtu_shot
		var rajaus := Callable()
		if k == 0:
			rajaus = func() -> void:
				if sivu[0] == 0.0:
					var s := _cam.unproject_position(paa.call()).x / get_viewport().get_visible_rect().size.x
					sivu[0] = SAUNA_ALKU_RAJAUS.x if s >= 0.5 else 1.0 - SAUNA_ALKU_RAJAUS.x
					_otsikko_x = Vector2(0.03, 0.47) if sivu[0] > 0.5 else Vector2(0.5, 0.47)
					_otsikko_y = SAUNA_ALKU_RAJAUS.y - 0.02
					_layout_titles()
				_rajaa_kuva(paa.call(), Vector2(sivu[0], SAUNA_ALKU_RAJAUS.y))
		elif k >= 2:  # kuva 1 on kauhan ja kivien tasolta: hahmon pää saa jäädä pois
			rajaus = paat_rajaus.bind(true)
		else:  # ovikuva (-1): tulijan pää kuvaan (matalasta kamerasta näkyi vain vartalo), oma pää saa rajautua
			rajaus = paat_rajaus.bind(false)
		cam_move.call(sh[0], sh[1], sh[2], sh[3], sh[4], rajaus)
	_title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	_title.add_theme_font_size_override("font_size", 70)
	# 1. Yleiskuva oven pielestä: hämärä, hiillos hehkuu, hahmo ylälauteella.
	shot.call(0)
	await _fade_to(0.0, 0.8)
	_title.text = L.title
	_sub.text = L.intro
	await _wait(2.6)
	await _testikohta("sauna_alku")
	_title.text = ""
	_otsikko_x = Vector2(0.0, 1.0)
	_otsikko_y = 0.36
	_layout_titles()
	# 2. Kauhallinen kiukaalle: kuva sivusta kivien ja kauhan tasolta.
	shot.call(1)
	_sub.text = "Kauhallinen vettä kiukaalle..."
	await throw.call(["Tsssshhhh!"])
	# 3. Lähikuva: nojaa taaksepäin, silmät kiinni, löyly laskeutuu hartioille.
	shot.call(2)
	glide.call("back", 1.0, 1.4)
	_sub.text = "Löyly laskeutuu hartioille. Aaahh."
	await _wait(2.4)
	_sub.text = SAUNA_LINES.pick_random()
	await _wait(2.2)
	if santtu:
		# 3b. Santtu tulee ovesta (alasti, paljain jaloin), ojentaa kylmän kaljan ja istuu viereen.
		glide.call("back", 0.0, 0.6)
		shot.call(-1)
		# Kuva 4 alkaa jo, kun vieras istuu: ovikuvassa (santtu_shot) istumapaikka jää kuvan ulkopuolelle ja etualalle
		# hahmon olkapää, joten istuessa sanottu repliikki jäisi ilman puhujaa. Liike alkaa puolivälistä: kuvan 4 alussa
		# istujan pää jää kuvan yläreunan yli.
		var sit_shot := func() -> void:
			var s4: Array = L.shots[3]
			cam_move.call((s4[0] as Vector3).lerp(s4[1], 0.5), s4[1], (s4[2] as Vector3).lerp(s4[3], 0.5), s4[3], s4[4], paat_rajaus.bind(true))
		await _sauna_santtu(frame, L, hero, st, sit_shot)
		await _testikohta("sauna_santtu")
		has_beer = true
		if sauna_guest == "" and not juttu.is_empty():
			var kaksikko := [_cam.global_position, _cam.global_basis, _cam.fov]
			var puhuja := [""]
			await _juttu(juttu, st.get("santtu"), func(ryhma: String, teksti: String) -> void:
				var kuka := "kaksikko" if ArkiRepliikit.nauru(teksti) else ryhma  # nauru: molemmat kuvaan
				if kuka == puhuja[0]:
					return
				puhuja[0] = kuka
				_sauna_puhekuva(st, null if kuka == "kaksikko" else (st.get("santtu") if ryhma == "santtu" else hero), kaksikko))
			await _sauna_puhekuva(st, null, kaksikko)
	# 4. Toinen kauhallinen ja hörppy kaljaa, kamera vetäytyy hitaasti.
	glide.call("back", 0.0, 0.6)
	if not santtu:
		shot.call(3)
	await throw.call(["Toinen kauhallinen. Lämpö nousee korviin."])
	if has_beer:
		_sub.text = "Hörppy kylmää kaljaa löylyn päälle."
		await (glide.call("sip", 1.0, 0.7) as Tween).finished
		Sfx.play("cloth", -14.0, 1.2)
		await _wait(0.6)
		await (glide.call("sip", 0.0, 0.7) as Tween).finished
		await _wait(0.4)
	else:
		glide.call("back", 0.8, 1.2)
		_sub.text = SAUNA_LINES.pick_random()
		await _wait(2.0)
	_sub.text = ""
	await _end(func() -> void:
		get_tree().process_frame.disconnect(upd)
		for n in hidden:
			if is_instance_valid(n):
				n.visible = true
		sun.light_energy = saved[0]
		env.ambient_light_energy = saved[1]
		env.glow_intensity = saved[2]
		env.glow_bloom = saved[3]
		env.reflected_light_source = saved[4]
		env.volumetric_fog_enabled = saved[5]
		env.volumetric_fog_density = saved[6]
		env.volumetric_fog_length = saved[7]
		env.volumetric_fog_temporal_reprojection_amount = saved[8]
		env.volumetric_fog_ambient_inject = saved[9]
		env.volumetric_fog_albedo = saved[10]
		_cam.fov = 50.0
		sauna_cast = {}
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Oikean reiden yläpinta hahmon avaruudessa (kalja reiden päällä): 60 % lonkasta polveen, pinnan korkeus paistetusta
## verkosta (Pose.limb_points, top_y), ei luista. Kerran laskettuna välimuistiin st.thigh_top (istuma-asento ei muutu).
func _thigh_top(hero: Node3D, st: Dictionary) -> Vector3:
	if st.has("thigh_top"):
		return st.thigh_top
	var p: Vector3 = (hero.bone_position("thigh_r") as Vector3).lerp(hero.bone_position("calf_r"), 0.6)
	var pts := Pose.limb_points(hero, hero, ["thigh_r"])
	var top := Pose.top_y(pts, p, 0.03)
	var out := Vector3(p.x, (top if top > -INF else p.y + 0.07) + 0.003, p.z)
	st.thigh_top = out
	return out


## Istuja lauteelle laskemalla (Sitting_Idle): lantio (pelvis-luu) vaakatasossa kohtaan hip ja pakaroiden alin piste
## paistetusta verkosta (Pose.limb_points, kuten Asento.seat_report) pefletin päälle (lauteen pinta + 12 mm). Palauttaa
## juuren siirtymän lantion pintapisteestä (juuri - (lantio.x, bench_top, lantio.z)), jolla toinen istuja osuu samoin.
func _istu_laudelle(ch: Node3D, hip: Vector3, bench_top: float) -> Vector3:
	ch.anim.advance(0.0)
	ch.refresh_pose()
	var pel: Vector3 = ch.to_global(ch.bone_position("pelvis"))
	var lo := INF
	for ql in Pose.limb_points(ch, _props, ["pelvis", "thigh_l", "thigh_r"]):
		var q := _props.to_global(ql)
		if Vector2(q.x - pel.x, q.z - pel.z).length() < 0.15:
			lo = minf(lo, q.y)
	if lo == INF:
		lo = pel.y - Pose.HIP_OVER_SEAT  # ei verkkoa (headless): arvio luusta
	ch.global_position += Vector3(hip.x - pel.x, bench_top + 0.012 - lo, hip.z - pel.z)
	ch.refresh_pose()
	print("ISTU lauteelle %s: lantio %s, pakarat %.3f -> %.3f, juuri %s" % [ch.name, Vector3(hip.x, 0, hip.z).snapped(Vector3.ONE * 0.01),
		lo, bench_top + 0.012, ch.global_position.snapped(Vector3.ONE * 0.01)])
	return ch.global_position - Vector3(hip.x, bench_top, hip.z)


## Pefletti (istuinliina) istujan alle: suomalaisessa saunassa istutaan alasti liinan päällä. Paikka ja suunta istujan
## asennosta: lonkkien keskeltä polvia kohti (etusuunta), yläpinta pakaroiden alapinnan kohdalla (paistettu verkko,
## Pose.limb_points). Kutsu Sitting_Idlen jälkeen.
func _pefletti(ch: Node3D, bench_top := NAN, col := Color(0.88, 0.84, 0.74), stripe := Color(0.62, 0.22, 0.16)) -> Node3D:
	ch.anim.advance(0.0)
	ch.refresh_pose()
	var hip: Vector3 = ch.to_global(((ch.bone_position("thigh_l") as Vector3) + ch.bone_position("thigh_r")) * 0.5)
	var knee: Vector3 = ch.to_global(((ch.bone_position("calf_l") as Vector3) + ch.bone_position("calf_r")) * 0.5)
	var fwd := Vector3(knee.x - hip.x, 0, knee.z - hip.z).normalized()
	# Liina lauteen pinnalle: asettelun bench_y (bench_top, maailman y) tai säde lonkasta alas; muuten pakaroiden
	# alapinta verkosta.
	var under := hip.y - 0.1
	var lo := INF
	for ql in Pose.limb_points(ch, _props, ["thigh_l", "thigh_r", "pelvis"]):
		var q := _props.to_global(ql)  # pisteet _props-avaruudessa, lonkka maailmassa
		if Vector2(q.x - hip.x, q.z - hip.z).length() < 0.12:
			lo = minf(lo, q.y)
	if lo < INF:
		under = lo
	var rq := PhysicsRayQueryParameters3D.create(hip, hip - Vector3(0, 0.6, 0))
	var hit := (_props.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D).intersect_ray(rq)
	var on_bench := not hit.is_empty() or not is_nan(bench_top)
	if not is_nan(bench_top):
		under = bench_top + 0.005
	elif on_bench:
		under = (hit.position as Vector3).y + 0.005
	var liina := Node3D.new()
	_props.add_child(liina)
	liina.global_position = Vector3(hip.x, under, hip.z) - fwd * 0.03  # pakarat lonkkanivelen takana, reidet edessä
	liina.global_rotation.y = B.yaw_to(fwd)
	B.mesh(liina, B.boxm(Vector3(0.46, 0.008, 0.4)), Vector3.ZERO, col)
	for sx: float in [-0.17, 0.17]:  # kudotut raidat reunoilla
		B.mesh(liina, B.boxm(Vector3(0.03, 0.009, 0.4)), Vector3(sx, 0.0005, 0), stripe)
	print("PEFLETTI lonkka y %.3f, pakarat %.3f, liina %.3f (%s)" % [hip.y, lo, under, "laude" if on_bench else "verkko"])
	return liina


## Avattu kaljatölkki sylinteriotteeseen: origo pohjassa, +Y ylös (Ote.hold(..., 0.033, Juomat.ote("tolkki"))).
func sauna_can(merkki := "kontio") -> Node3D:
	return Juomat.tee("tolkki:" + merkki, {"auki": true, "seg": 40})


## Santtu löylyihin: ovelta sisään (L.door), ojentaa kaljan hahmolle (st.can, IK:n kalja) ja istuu viereen (L.seat)
## oma kalja kädessä.
func _sauna_santtu(frame: Transform3D, L: Dictionary, hero: Node3D, st: Dictionary, on_sit := Callable()) -> void:
	var at := func(p: Vector3) -> Vector3: return frame * p
	var helena := sauna_guest == "helena"
	var who := "Helena" if helena else "Santtu"
	var s: Node3D = Looks.make(_props, sauna_look(HELENA if helena else load("res://scripts/mokki.gd").SANTTU_LOOK))
	st.vieras = s  # kameran rajaus (sauna_relax shot): vieraan pää kuvaan jo ovelta
	if helena:
		_hoops(s)
	var path: Array = L.door + [L.stand]
	s.global_position = at.call(path[0])
	s.play("Walk", 0.0)
	# Kaljat sylinteriotteella (Ote): oma vasemmassa, ojennettava oikeassa (Interact ojentaa oikean käden).
	Ote.hold(s, "_l", sauna_can("lapin_kuuma"), 0.033, Juomat.ote("tolkki"), {"pysty": 1.0})
	var gift := sauna_can()
	Ote.hold(s, "_r", gift, 0.033, Juomat.ote("tolkki"), {"pysty": 1.0})
	# Ensimmäisessä ruudussa luuranko on vielä lepoasennossa (vasen käsi vaakasuorassa ovikuvassa, tölkit lanteilla):
	# näkyviin vasta, kun animaatio ja ote ovat asettuneet.
	s.visible = false
	for _i in 2:
		await get_tree().process_frame
	s.visible = true
	Sfx.play("door", -6.0, 0.9)
	_sub.text = "Ovi narahtaa..."
	for i in range(1, path.size()):
		var a: Vector3 = at.call(path[i - 1])
		var b: Vector3 = at.call(path[i])
		s.global_rotation.y = B.yaw_to(b - a)
		var tw := _tween()
		tw.tween_property(s, "global_position", b, a.distance_to(b) / 1.3)
		await tw.finished
	var hp := hero.global_position
	s.global_rotation.y = B.yaw_to(Vector3(hp.x, 0, hp.z) - Vector3(s.global_position.x, 0, s.global_position.z))
	s.play("Interact", 0.25)
	var tulo: String = (SAUNA_HELENA_IN if helena else SAUNA_SANTTU_IN).pick_random()
	_sub.text = "%s: \"%s\"" % [who, tulo]
	Sfx.speak(who.to_lower(), tulo, s)
	var tulo_loppu := _now_ms() + 1000.0 * Sfx.voice_length(who.to_lower(), tulo)
	await _wait(0.9)
	# Hahmo ojentaa oikean kätensä Santun ojentamaan kaljaan ja ottaa sen otteeseensa; käsi palaa reidelle.
	st.reach_to = gift.global_position
	var tw2 := _tween()
	tw2.tween_method(func(v: float) -> void:
		st.reach = v
		st.reach_to = gift.global_position, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	var can: Node3D = Ote.release(s, "_r", true)
	Ote.hold(hero, "_r", can, 0.033, Juomat.ote("tolkki"), {"pysty": 1.0})
	st.can = can
	s.play("Idle", 0.3)
	Sfx.nappi("poiminta")
	var tw4 := _tween()
	tw4.tween_method(func(v: float) -> void: st.reach = v, 1.0, 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(1.0)
	# Viereen lauteelle.
	s.play("Walk", 0.2)
	var seat: Vector3 = at.call(L.seat)
	var bench_w: float = (frame * Vector3(0, L.get("bench_y", 0.0), 0)).y
	if L.has("seat_hip"):  # juuri hahmon sovituksen mukaan (sama luuranko ja suunta), lopuksi tarkka sovitus
		var sh: Vector3 = at.call(L.seat_hip)
		seat = Vector3(sh.x, bench_w, sh.z) + (st.get("sit_off", Vector3.ZERO) as Vector3)
	s.global_rotation.y = B.yaw_to(seat - s.global_position)
	var tw3 := _tween()
	tw3.tween_property(s, "global_position", seat, 0.9).set_trans(Tween.TRANS_SINE)
	await tw3.finished
	s.global_rotation.y = frame.basis.get_euler().y + B.yaw_to(L.face)
	s.play("Sitting_Idle", 0.3)
	sauna_polvet(s)
	# Liina vasta, kun istumisen sekoitus on päättynyt (lonkka ei enää laskeudu), muuten se jäisi reisien päälle.
	var hip_y := INF
	for k in 120:
		await get_tree().process_frame
		var y: float = s.to_global(s.bone_position("pelvis")).y
		if absf(y - hip_y) < 0.001:
			break
		hip_y = y
	if L.has("seat_hip"):
		_istu_laudelle(s, at.call(L.seat_hip), bench_w)
	_pefletti(s, (frame * Vector3(0, L.bench_y, 0)).y if L.has("bench_y") else NAN, Color(0.8, 0.86, 0.9),
		Color(0.2, 0.35, 0.6))
	st.santtu = s
	Sfx.play("cloth", -6.0, 0.9)
	if on_sit.is_valid():
		on_sit.call()  # kamera kuvaan, jossa istuva puhuja näkyy
	var santun: Array = L.get("istuu", SAUNA_SANTTU_SIT_MUUALLA if L.get("muualla", false) else SAUNA_SANTTU_SIT)
	while _now_ms() < tulo_loppu:  # ovella sanottu loppuun ennen seuraavaa
		await get_tree().process_frame
	var istuu: String = (SAUNA_HELENA_SIT if helena else santun).pick_random()
	_sub.text = "%s: \"%s\"" % [who, istuu]
	Sfx.speak(who.to_lower(), istuu, s)
	await _say_wait(istuu, 2.4, who.to_lower())


## Kuistin iltaruoka (#161): pelaaja ja Santtu istuvat kuistin penkillä iltavalossa, pelaaja syö oman ruoan (ruoka "kala" =
## lämminsavustettu ahven, "makkara" = grillimakkara; ruoka_mallit.gd) kolmella haukulla oikealla kädellä ja he juttelevat
## (lines = [ryhmä, teksti], ArkiRepliikit.KUISTI_JUTTU). lay = Mokki.kuisti_lay(): frame (mökin kehys), hero ja santtu
## (istujien juuret, globaali), face (istujien etusuunta, yksikkövektori, vaaka), deck_y (kuistin kansi), seat_y (penkin
## istuimen yläpinta). Kuvat: aloitus pihalta, keskikohta kuistilta syöjän edestä, loppu vetäytyy pihalle ja häivyttää.
## Ei kirjoita pelin tilaa (liput asettaa arki.gd).
var kuisti_cast := {}  # testikoukku: {"hero", "santtu", "food", "mouth", "st"}


func kuisti_ilta(lay: Dictionary, ruoka: String, lines: Array, done: Callable, hide: Array = []) -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 50.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var hidden: Array = []
	for n in hide:
		if is_instance_valid(n) and n.visible:
			n.visible = false
			hidden.append(n)
	var frame: Transform3D = lay.frame
	var face: Vector3 = Vector3((lay.face as Vector3).x, 0, (lay.face as Vector3).z).normalized()
	var deck_y: float = lay.deck_y
	var seat_y: float = lay.seat_y
	# Kannen pinta mitataan jalkojen kohdalta (törmäyslaatikon yläpinta = kannen yläpinta): lay.deck_y on rungon
	# perustason korkeus, kansilevy on muutaman sentin sen yllä (jalkapohjat menivät 4 cm kannen sisään).
	var foot_at: Vector3 = (lay.hero as Vector3) + face * 0.35
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(foot_at + Vector3(0, 0.6, 0), foot_at - Vector3(0, 0.4, 0)))
	if not hit.is_empty() and absf((hit.position as Vector3).y - deck_y) < 0.15:
		deck_y = (hit.position as Vector3).y
	# Iltavalo: matala lämmin aurinko, himmeä taivaan valo ja lamppu istujien takana seinällä (oven päällä).
	var saved := [sun.light_energy, sun.light_color, env.ambient_light_energy]
	sun.light_energy = 0.35
	sun.light_color = Color(1.0, 0.66, 0.4)
	env.ambient_light_energy = 0.35
	var mid: Vector3 = ((lay.hero as Vector3) + (lay.santtu as Vector3)) / 2.0
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.46)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.5
	lamp.shadow_enabled = true
	_props.add_child(lamp)
	lamp.global_position = mid - face * 0.75 + Vector3(0, 2.05, 0)
	# Istujat: lantio istuimelle, jalat kannelle. Mokki.kuisti_lay: juuri on istuimen etureunan edessä ja Sitting_Idlen
	# lantio 0,33 m juuren takana (Mokki.SANTTU_SEAT), joten lantio istuimen pintaan siihen kohtaan.
	var hero: Node3D = Looks.make(_props, Looks.player())
	var santtu: Node3D = Looks.make(_props, load("res://scripts/mokki.gd").SANTTU_LOOK)
	for e in [[hero, lay.hero], [santtu, lay.santtu]]:
		var ch: Node3D = e[0]
		var root: Vector3 = e[1]
		ch.play("Sitting_Idle", 0.0)
		var seat_pt := root - face * absf((load("res://scripts/mokki.gd").SANTTU_SEAT as Vector3).z)
		seat_pt.y = seat_y
		Pose.seat(ch, face, seat_pt)
		Pose.feet_to_floor(ch, deck_y, face)
	await get_tree().process_frame
	await get_tree().process_frame
	# Sormet ruoan ympärille (pelaajan oikea, _nyrkki). Vapaat kädet (Santun molemmat, pelaajan vasen) avoimina polvilla;
	# nyrkkiversio hylättiin (näytti OK-merkiltä, V-208).
	_nyrkki(hero, "_r")
	hero.set_open_hand("_l", 1.0)
	santtu.set_open_hand("_l", 1.0)
	santtu.set_open_hand("_r", 1.0)
	Pose.hands_on_thighs(santtu, _props)
	Pose.hands_on_thighs(hero, _props)
	# Ruoka oikeaan käteen: tarttumakohta kämmenessä, ruoka jatkuu -Z:aan suuta kohti (ruoka_mallit.gd).
	var food: Node3D = Ruoka.savukala() if ruoka == "kala" else Ruoka.makkara()
	_props.add_child(food)
	# Kädessä pidettävä ruoka: sormet ovat sen ympärillä, joten käden ja ruoan sisäkkäisyys on tarkoituksellinen
	# (Asento.solids ohittaa "pehmea"-osat). Ote tarkistetaan kuvasta (arki_kuvat: haukku_suurennos).
	for mi in food.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("pehmea", true)
	var palat: Array = food.get_meta("palat")
	var kala := ruoka == "kala"
	# Makkara haukataan kärjestä (palan kärki kädestä); kala kyljestä (palan keskikohta, ruoka_mallit.gd palan_z).
	var reach: Array = (food.get_meta("palan_z") as Array).map(func(z: float) -> float: return -z) if kala \
		else [0.15, 0.1, 0.05]
	var st := {"eat": 0.0, "bite": 0, "suulla": 0, "look": 0.0, "shot": 0}
	var fwd := -hero.global_basis.z  # kasvojen suunta
	var right := hero.global_basis.x  # hahmon oikea (kasvot -Z:aan: oikea = +X, kuten sauna_relaxin oikean käden pole)
	var sh_r: Vector3 = hero.to_global(hero.bone_position("upperarm_r"))
	var rest: Vector3 = sh_r + fwd * 0.3 + Vector3(0, -0.16, 0) - right * 0.04  # rinnan edessä, katse ruokaan
	# Ote: ruoka kulkee nyrkin läpi kämmenen poikki (sormet sen ympärillä) ja jatkuu peukalon puolelta suuta kohti. Kämmenen
	# keskikohta on rannenivelestä PALM sormien suuntaan ja ruoan keskilinja GRIP kämmenen edessä; ruoasta GRIP_Z jää nyrkin
	# sisään. Sormien suunta F on kohtisuoraan ruokaan ja kyynärvarren jatke: levossa F eteen (ruoka pystyssä),
	# haukatessa F vasemmalle (kyynärvarsi vaakana leuan edessä, ruoka pystyssä suuhun). Kyynärpää (pole) asetetaan
	# F:n taakse, jotta ranne pysyy suorana.
	const PALM := 0.07
	const GRIP := 0.03
	const GRIP_Z := 0.03
	var upd := func() -> void:
		if not is_instance_valid(hero):
			return
		var head: Vector3 = hero.to_global(hero.bone_position("Head"))
		var mouth: Vector3 = head + fwd * 0.12 + Vector3(0, -0.06, 0)
		var shr: Vector3 = hero.to_global(hero.bone_position("upperarm_r"))
		var e: float = st.eat
		var r: float = reach[mini(st.bite, 2)]
		var d: Vector3
		var f_ref: Vector3
		if kala:
			# Kala vaakana, kylki eteen (näkyy edestä koko muotonaan): pää nyrkissä kämmen alaspäin, sormet eteen,
			# pyrstö peukalon puolelta vasemmalle. Haukatessa kala poikittain suun edessä kuin maissintähkä, ja suu
			# osuu palan keskikohtaan kyljessä.
			d = (-right + Vector3(0, 0.22, 0) - fwd * 0.08).normalized().slerp((-right + Vector3(0, 0.04, 0)).normalized(), e)
			f_ref = (fwd - Vector3(0, 0.2, 0)).lerp(fwd, e)
		else:
			# Ruoan suunta D: levossa pystyssä nyrkistä ylös ja vähän vasemmalle (näkyy edestä koko pituudeltaan),
			# haukatessa kädestä suuhun.
			var dir_rest := (fwd * 0.25 + Vector3(0, 0.8, 0) - right * 0.45).normalized()
			var bite_from: Vector3 = shr + fwd * 0.22 + Vector3(0, -0.12, 0)
			d = dir_rest.slerp((mouth - bite_from).normalized(), e)
			f_ref = (fwd - Vector3(0, 0.25, 0)).lerp(-right + Vector3(0, -0.15, 0), e)
		# Kämmen osoittaa ruokaan N = D x F (silloin palm_on:n kolmas akseli, peukalon puoli, on D).
		var f: Vector3 = (f_ref - d * f_ref.dot(d)).normalized()
		var n := d.cross(f).normalized()
		var palm_off := f * PALM + n * GRIP - d * GRIP_Z  # rannenivelestä ruoan tarttumakohtaan (ruoan origo)
		# Kalan kylki (puolipaksuus 1,2 cm) huulten eteen ja palan keskikohta hieman suun alle (nenä jää yläpuolelle).
		var bite_at: Vector3 = mouth + fwd * 0.014 + Vector3(0, -0.012, 0) if kala else mouth
		var goal := rest.lerp(bite_at - d * r - palm_off, e)
		var pole: Vector3 = goal - f * 0.3 + right * 0.12 + Vector3(0, -0.12, 0)
		if kala:
			pole = goal - f * 0.2 + right * 0.2 + Vector3(0, -0.25, 0)  # kyynärpää alas sivulle, kyynärvarsi sormien takana
		hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hero.to_local(goal), hero.to_local(pole))
		var gi := hero.global_basis.orthonormalized().inverse()
		hero.set_ik_orient("arm_r", Pose.palm_on(gi * f, gi * n, false), 1.0)
		var hand: Vector3 = hero.to_global(hero.bone_position("hand_r"))
		food.global_position = hand + palm_off
		if kala:
			food.global_basis = Basis(f, -n, -d)  # -Z pyrstöön, kylki (X) sormien suuntaan, selkä (+Y) kämmentä vasten
		else:
			food.global_basis = Basis(n, (-d).cross(n), -d)  # -Z suuhun, kylki (X) kämmentä vasten
		# Katse ruokaan: pää painuu levossa (negatiivinen = eteen-alas, vrt. sauna_relax back/sip), haukatessa suoraan.
		hero.set_override("neck_01", Vector3.RIGHT, -st.look * (1.0 - e) * 0.3)
		kuisti_cast.mouth = mouth
		kuisti_cast.goal = goal
	get_tree().process_frame.connect(upd)
	kuisti_cast = {"hero": hero, "santtu": santtu, "food": food, "mouth": Vector3.ZERO, "st": st}
	var glide := func(key: String, to: float, sec: float) -> Tween:
		var t := _tween()
		t.tween_method(func(v: float) -> void: st[key] = v, st[key], to, sec).set_trans(Tween.TRANS_SINE)
		return t
	var bite := func() -> void:
		await (glide.call("eat", 1.0, 0.8) as Tween).finished
		var i: int = st.bite
		st.suulla = i + 1  # testikoukku: pala suulla, vielä näkyvissä
		await _wait(0.15)
		if i < palat.size():
			(palat[i] as Node3D).visible = false
		Sfx.play("cloth", -14.0, 1.3)
		st.bite = i + 1
		await _wait(0.25)
		await (glide.call("eat", 0.0, 0.7) as Tween).finished
	# Kamerat mökin kehyksessä istujien keskikohdan (m) ympärillä: etu +Z kuten kuisti_lay (kasvot järvelle).
	var inv := frame.affine_inverse()
	var m: Vector3 = inv * mid
	var hx: float = (inv * (lay.hero as Vector3)).x - m.x
	var at := func(p: Vector3) -> Vector3: return frame * (m + p)
	var cam_move := func(from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, sec: float) -> void:
		st.shot += 1
		var my: int = st.shot
		var t0 := _now_ms()
		while my == st.shot and busy:  # _end vapauttaa hahmon ennen kuin busy laskee
			var u := clampf((_now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
			var k := u * u * (3.0 - 2.0 * u)
			_cam.global_position = at.call(from.lerp(to, k))
			_cam.look_at(at.call(look_from.lerp(look_to, k)), Vector3.UP)
			if u >= 1.0 or not busy:
				break
			await get_tree().process_frame
	_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.5))
	_title.add_theme_font_size_override("font_size", 70)
	# 1. Aloitus kuistin päästä kaiteen sisäpuolelta (kaide ja tolpat ovat 1,4 m istujien edessä): kuisti illassa,
	# kaksi istujaa penkillä.
	cam_move.call(Vector3(1.5, 1.55, 1.25), Vector3(1.2, 1.4, 1.15), Vector3(-0.1, 0.8, -0.3), Vector3(-0.15, 0.8, -0.3), 5.0)
	await _fade_to(0.0, 0.8)
	_otsikko_nosta()
	_title.text = "ILTA KUISTILLA"
	_sub.text = "Oma savustettu kala, ihan itse pyydetty." if ruoka == "kala" else "Makkara, itse ostettu ja itse paistettu."
	glide.call("look", 1.0, 1.0)
	await _wait(2.2)
	_title.text = ""
	await bite.call()
	# 2. Keskikohta kuistilta: syöjän edestä vinosti, ruoka ja kasvot kuvassa, Santtu vieressä.
	cam_move.call(Vector3(hx * -0.5, 1.15, 1.25), Vector3(hx * -0.4, 1.12, 1.15), Vector3(hx * 0.45, 0.85, -0.2),
		Vector3(hx * 0.4, 0.85, -0.2), 7.0)
	if lines.size() > 0:
		await _repliikki(lines[0][0], lines[0][1])
	await bite.call()
	for k in range(1, lines.size()):
		await _repliikki(lines[k][0], lines[k][1])
		if k == 1:
			await bite.call()
	_sub.text = ""
	# 3. Loppu: kamera vetäytyy pihalle, ilta jää kuistille.
	cam_move.call(Vector3(hx * -0.4, 1.12, 1.15), Vector3(1.1, 1.9, 1.3), Vector3(hx * 0.4, 0.85, -0.2), Vector3(0, 0.7, -0.2), 4.0)
	_sub.text = "Ilta hämärtyy. Järveltä kuuluu kuikka."
	await _wait(3.0)
	_sub.text = ""
	await _end(func() -> void:
		get_tree().process_frame.disconnect(upd)
		for n in hidden:
			if is_instance_valid(n):
				n.visible = true
		sun.light_energy = saved[0]
		sun.light_color = saved[1]
		env.ambient_light_energy = saved[2]
		kuisti_cast = {}
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Repliikki tekstitykseen puhujan nimellä ja ääneen; palaa, kun ääni on loppunut (vähintään 2,4 s).
## Sormet ja peukalo nyrkkiin ruoan ympärille. Koukistusakseli käden omassa kehyksessä on +Z oikealla ja -Z
## vasemmalla (Pose.palm_on: vasen = oikea kierrettynä sormiakselin ympäri), mutta ohitus tehdään ennen IK:ta animaation
## käden asennossa (character.gd _update_pose), joten akseli viedään animaation käden kehykseen. Kutsu ennen käsien IK:ta.
func _nyrkki(ch: Node3D, lr: String) -> void:
	var sk: Skeleton3D = ch.skeleton
	var to_char: Basis = (ch.model.transform * sk.transform).basis.orthonormalized()
	var h_pre: Basis = to_char * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).basis.orthonormalized()
	# Koukistusakseli jokaisen sormen omasta kehyksestä (Nivelet.flex_axis): käden luun akselit eroavat Quaterniuksen ja
	# MPFB:n välillä, joten käden +Z taivutti MPFB-hahmon sormia sivulle (V-205).
	for f in ["index", "middle", "ring", "pinky"]:
		ch.set_override(f + "_01" + lr, Nivelet.flex_axis(ch, f + "_01" + lr), 1.35)
		ch.set_override(f + "_02" + lr, Nivelet.flex_axis(ch, f + "_02" + lr), 1.45)
		ch.set_override(f + "_03" + lr, Nivelet.flex_axis(ch, f + "_03" + lr), 0.9)
	# Peukalo nyrkin päälle kuten bar_game.gd _fist: nivel taipuu kämmenen puolelle (akseli = jänne x kämmenen normaali,
	# kämmen -X oikealla ja +X vasemmalla), ettei se sojota sivulle.
	var palm := h_pre * Vector3(-1.0 if lr == "_r" else 1.0, 0, 0)
	for k in ["02", "03"]:
		var i := sk.find_bone("thumb_%s%s" % [k, lr])
		var j := sk.find_bone(("thumb_03" if k == "02" else "thumb_04_leaf") + lr)
		if i < 0 or j < 0:
			continue
		var seg := to_char * (sk.get_bone_global_pose(j).origin - sk.get_bone_global_pose(i).origin)
		ch.set_override("thumb_%s%s" % [k, lr], seg.cross(palm).normalized(), 0.9)


func _repliikki(ryhma: String, teksti: String) -> void:
	_sub.text = "%s: \"%s\"" % [ArkiRepliikit.nimi(ryhma), teksti]
	Sfx.speak(ryhma, teksti)
	await _say_wait(teksti, 2.4, ryhma)


## Keskustelu välianimaatiossa: jokainen [ryhmä, teksti] tekstitykseen puhujan nimellä ja ääneen (Sfx.speak), seuraava
## vasta kun ääni on loppunut (_say_wait). Naururivillä (ArkiRepliikit.nauru) Santun ylävartalo hytkyy 1,2 s.
## kuva(ryhmä, teksti): kameran vaihto ennen repliikkiä (ei odoteta; saunassa puhujan lähikuva, _sauna_puhekuva).
func _juttu(lines: Array, santtu: Node3D = null, kuva := Callable()) -> void:
	for l: Array in lines:
		var ryhma: String = l[0]
		var teksti: String = l[1]
		if kuva.is_valid():
			kuva.call(ryhma, teksti)
		if ArkiRepliikit.nauru(teksti) and is_instance_valid(santtu):
			_nauru(santtu)  # rinnakkain repliikin kanssa
		await _repliikki(ryhma, teksti)
	_sub.text = ""


## Saunan keskustelun kamera (V-672: 30 s samaa kaksikkokuvaa): kamera pysyy kaksikkokuvan paikalla ja vaihtaa puhujan
## lähikuvaan zoomaamalla (fov niin, että pää ja hartiat, SAUNA_LAHI_M, täyttävät SAUNA_LAHI_OSUUS ruudun korkeudesta,
## pää kohtaan SAUNA_LAHI_PAA). Naururivillä ja lopuksi takaisin kaksikkoon (alku = [paikka, basis, fov]). Vaihto
## SAUNA_LAHI_S sekunnissa, sitten hidas lisäzoomi. st.shot katkaisee edellisen liikkeen (kuten cam_move).
const SAUNA_LAHI_M := 0.6
const SAUNA_LAHI_OSUUS := 0.42
const SAUNA_LAHI_PAA := Vector2(0.5, 0.34)
const SAUNA_LAHI_S := 0.7


func _sauna_puhekuva(st: Dictionary, ch: Node3D, alku: Array) -> void:
	st.shot += 1
	var my: int = st.shot
	var b0 := _cam.global_basis
	var f0 := _cam.fov
	var b1: Basis = alku[1]
	var f1: float = alku[2]
	if is_instance_valid(ch):
		var paa := ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.05, 0)
		var d := _cam.global_position.distance_to(paa)
		f1 = clampf(rad_to_deg(2.0 * atan(SAUNA_LAHI_M / SAUNA_LAHI_OSUUS * 0.5 / d)), 18.0, float(alku[2]))
		_cam.fov = f1
		_cam.look_at(paa, Vector3.UP)
		_rajaa_kuva(paa, SAUNA_LAHI_PAA)
		b1 = _cam.global_basis
		_cam.global_basis = b0
		_cam.fov = f0
	var t0 := _now_ms()
	while my == st.shot and busy:
		var s := (_now_ms() - t0) / 1000.0
		var u := clampf(s / SAUNA_LAHI_S, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		_cam.global_basis = b0.slerp(b1, e)
		_cam.fov = lerpf(f0, f1, e) * (1.0 - 0.012 * maxf(s - SAUNA_LAHI_S, 0.0) if is_instance_valid(ch) else 1.0)
		if is_instance_valid(ch) and s > 6.0 or not is_instance_valid(ch) and u >= 1.0:
			break
		await get_tree().process_frame


## Nauru: ylävartalo hytkyy eteen ja taakse 1,2 s ja palaa.
func _nauru(ch: Node3D) -> void:
	var t0 := _now_ms()
	while is_instance_valid(ch) and _now_ms() - t0 < 1200.0:
		var u := (_now_ms() - t0) / 1200.0
		ch.set_override("spine_01", Vector3.RIGHT, (0.12 * sin(u * TAU * 4.0) + 0.08) * (1.0 - u))
		await get_tree().process_frame
	if is_instance_valid(ch):
		ch.set_override("spine_01", Vector3.RIGHT, 0.0)


## Välianimaation saunahuone (sisätiloissa ilman kattoa ja matalin seinin): tummat paneeliseinät, oviaukko ja katto.
## shell = [Rect2(x, z, leveys, syvyys), korkeus, oviaukko Vector2(x alku, x loppu) seinässä z = rect.position.y].
func _sauna_shell(frame: Transform3D, shell: Array) -> void:
	var r: Rect2 = shell[0]
	var h: float = shell[1]
	var door: Vector2 = shell[2]
	var col := Color(0.24, 0.17, 0.11)
	var t := 0.06
	var x0 := r.position.x - t / 2.0
	var x1 := r.end.x + t / 2.0
	var z0 := r.position.y - t / 2.0
	var z1 := r.end.y + t / 2.0
	var part := func(size: Vector3, c: Vector3) -> void:
		var m := B.mesh(_props, B.boxm(size), frame * c, col)
		m.global_basis = frame.basis
	part.call(Vector3(x1 - x0, h, t), Vector3((x0 + x1) / 2.0, h / 2.0, z1))
	part.call(Vector3(t, h, z1 - z0), Vector3(x0, h / 2.0, (z0 + z1) / 2.0))
	part.call(Vector3(t, h, z1 - z0), Vector3(x1, h / 2.0, (z0 + z1) / 2.0))
	part.call(Vector3(door.x - x0, h, t), Vector3((x0 + door.x) / 2.0, h / 2.0, z0))
	part.call(Vector3(x1 - door.y, h, t), Vector3((door.y + x1) / 2.0, h / 2.0, z0))
	part.call(Vector3(door.y - door.x, h - 2.0, t), Vector3((door.x + door.y) / 2.0, (h + 2.0) / 2.0, z0))
	part.call(Vector3(x1 - x0, t, z1 - z0), Vector3((x0 + x1) / 2.0, h, (z0 + z1) / 2.0))


## Tynnyrisaunan sisusta välianimaatioon (tynnyrin ulkokuori on jo mökin mallissa): vaalea haapapaneeli kaarelle
## ja päätyihin, lautalattia, laude takapäädyssä, kiuas kivineen ja hehkuvine luukkuineen, piippu
## kattoon, takapäädyn ikkuna ja ovesta päivänvalo. barrel = [säde, keskiviiva y, puolipituus].
func _barrel_room(frame: Transform3D, barrel: Array) -> void:
	tynnyrihuone(_props, frame, barrel)


## Sama sisusta mihin tahansa solmuun (löylykisa tynnyrissä: tynnyri_loyly_game.gd). Väliseinä ja lasiovi ovat lapsi
## "Kuori/Valiseina": kisassa kamera katsoo pukuhuoneesta väliseinän läpi.
static func tynnyrihuone(parent: Node3D, frame: Transform3D, barrel: Array) -> Node3D:
	# Kuten tavallinen tynnyrisauna, tässä 3,2 m kuoressa ilman terassia: löylyhuone takapäädystä väliseinään
	# (TYN_PART_Z, 1,8 m) ja pukuhuone väliseinästä ulko-oveen tynnyrin päädyssä (TYN_DOOR_WALL_Z, 1,4 m).
	# Löylyhuoneessa pitkä ylälaude -X-kyljellä (istujat kasvot +X:ään), alalaude +X-kyljellä ja kiuas takanurkassa
	# +X-puolella piipun alla. Lapset: "Kuori" (seinät, katto, väliseinä), "Lauteet", "Kiuas" (testi
	# piilottaa kuoren kuvatessaan istujat sivuilta).
	var r: float = barrel[0] - 0.07
	var cy: float = barrel[1]
	var hl: float = barrel[2] - 0.06
	var floor_y := cy - 0.87  # matala lattia: istuvan pää ei osu kattoon
	var front_z := TYN_DOOR_WALL_Z - 0.03
	var part_z := TYN_PART_Z
	var room := Node3D.new()
	room.name = "Tynnyrihuone"
	parent.add_child(room)
	room.global_transform = frame
	var shell := Node3D.new()
	shell.name = "Kuori"
	room.add_child(shell)
	var vali := Node3D.new()
	vali.name = "Valiseina"
	shell.add_child(vali)
	var benches := Node3D.new()
	benches.name = "Lauteet"
	room.add_child(benches)
	var pine := Color(0.82, 0.63, 0.41)
	var n := 34
	var len_z := hl + front_z
	for k in n:
		var a := k * TAU / n
		if sin(a) < -0.86:
			continue  # lattian alla
		B.mesh(shell, B.boxm(Vector3(r * TAU / n + 0.01, 0.03, len_z)), Vector3(cos(a) * r, cy + sin(a) * r, (front_z - hl) / 2.0),
			pine.darkened(0.05 * (k % 3)), Vector3(0, 0, rad_to_deg(a + PI / 2.0)))
	var fw := 2.0 * sqrt(r * r - 0.87 * 0.87) + 0.12
	B.mesh(shell, B.boxm(Vector3(fw, 0.05, len_z)), Vector3(0, floor_y - 0.025, (front_z - hl) / 2.0), Color(0.5, 0.38, 0.26))
	for sx: float in [-1.0, 1.0]:  # jalkalista lattian ja kaarevan seinän rakoon
		B.mesh(shell, B.boxm(Vector3(0.07, 0.06, len_z)), Vector3(sx * (fw / 2.0 + 0.01), floor_y + 0.012, (front_z - hl) / 2.0), pine.darkened(0.3))
	for k in 7:  # lattiaritilä löylyhuoneessa
		B.mesh(benches, B.boxm(Vector3(0.09, 0.025, hl + part_z - 0.08)), Vector3(-0.33 + k * 0.11, floor_y + 0.0125, (part_z - hl) / 2.0),
			pine.darkened(0.12 + 0.03 * (k % 2)))
	# Päädyt ja väliseinä pystylaudoista: takana ikkuna, väliseinässä lasiovi, edessä ulko-ovi (päivänvalo raosta).
	# Laudan päät kaaren jänteinä (B.plank_quad): kuoren kaari ja lattia reunoilla ilman porrasta.
	var wall := func(into: Node3D, z: float, hole: Rect2, col: Color) -> void:
		var x := -r
		while x < r - 0.005:
			var x0 := x + 0.0025
			var x1 := minf(x + 0.1175, r)
			var xc := (x0 + x1) / 2.0
			var s0 := sqrt(maxf(r * r - x0 * x0, 0.0))
			var s1 := sqrt(maxf(r * r - x1 * x1, 0.0))
			var b0 := maxf(floor_y, cy - s0)
			var b1 := maxf(floor_y, cy - s1)
			var spans := [[b0, b1, cy + s0, cy + s1]]
			if xc > hole.position.x and xc < hole.end.x:
				spans = [[b0, b1, maxf(b0, hole.position.y), maxf(b1, hole.position.y)],
					[minf(cy + s0, hole.end.y), minf(cy + s1, hole.end.y), cy + s0, cy + s1]]
			for sp: Array in spans:
				if maxf(sp[2] - sp[0], sp[3] - sp[1]) > 0.02:
					B.plank_quad(into, x0, x1, sp[0], sp[1], sp[2], sp[3], z, 0.03, col.darkened(0.04 * (absi(int(x * 10.0)) % 3)))
			x += 0.12
	wall.call(shell, -hl, Rect2(0, 0, 0, 0), pine)
	wall.call(vali, part_z, Rect2(-0.36, floor_y, 0.62, 1.9), pine.darkened(0.04))
	wall.call(shell, front_z, Rect2(-0.26, floor_y, 0.62, 1.6), pine.darkened(0.08))
	var day := B.mesh(shell, B.boxm(Vector3(0.62, 1.6, 0.01)), Vector3(0.05, floor_y + 0.8, front_z + 0.03), Color.WHITE)
	day.material_override = B.unshaded(Color(1.0, 0.96, 0.86))
	var glass := B.mesh(shell, B.boxm(Vector3(0.42, 0.3, 0.01)), Vector3(0, 1.85, -hl + 0.03), Color.WHITE)
	glass.material_override = B.unshaded(Color(0.62, 0.78, 0.9))
	B.mesh(shell, B.boxm(Vector3(0.5, 0.04, 0.04)), Vector3(0, 1.85, -hl + 0.05), pine.darkened(0.3))
	B.mesh(shell, B.boxm(Vector3(0.04, 0.38, 0.04)), Vector3(0, 1.85, -hl + 0.05), pine.darkened(0.3))
	# Lasiovi väliseinässä: sarana x -0,36, auki pukuhuoneeseen päin (-75°), pronssinen lasi puukehyksessä.
	var gdoor := Node3D.new()
	gdoor.name = "Lasiovi"
	vali.add_child(gdoor)
	gdoor.position = Vector3(-0.36, floor_y + 0.95, part_z + 0.02)
	gdoor.rotation.y = -1.3
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.32, 0.18, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	var pane := B.mesh(gdoor, B.boxm(Vector3(0.56, 1.8, 0.01)), Vector3(0.3, 0, 0), Color.WHITE)
	pane.material_override = gm
	B.mesh(gdoor, B.boxm(Vector3(0.05, 0.3, 0.05)), Vector3(0.52, 0, 0.03), pine.darkened(0.3))  # puukahva
	# Ylälaude -X-kyljellä koko löylyhuoneen pituudelta: rimat pitkittäin, poikkipuut ja etujalat (ei etulautaa:
	# istujien sääret ja jalat ovat lauteen etureunan edessä). Kaikki mitat TYN_BENCH_*:sta.
	var bench := Color(0.88, 0.72, 0.5)
	var bz0 := -hl + 0.04
	var bz1 := part_z - 0.04
	var bx_front := TYN_BENCH_FRONT
	var bx_back := -sqrt(r * r - pow(TYN_BENCH_Y - cy, 2.0)) + 0.02
	var nb := int(floor((bx_front - bx_back) / 0.1))
	for i in nb:
		B.mesh(benches, B.boxm(Vector3(0.09, 0.035, bz1 - bz0)), Vector3(bx_front - 0.045 - i * 0.1, TYN_BENCH_Y - 0.0175, (bz0 + bz1) / 2.0), bench.darkened(0.03 * (i % 2)))
	for zz: float in [bz0 + 0.06, (bz0 + bz1) / 2.0, bz1 - 0.06]:
		B.mesh(benches, B.boxm(Vector3(bx_front - bx_back, 0.05, 0.05)), Vector3((bx_front + bx_back) / 2.0, TYN_BENCH_Y - 0.06, zz), bench.darkened(0.2))
		B.mesh(benches, B.boxm(Vector3(0.05, TYN_BENCH_Y - 0.085 - floor_y, 0.05)), Vector3(bx_front - 0.04, (TYN_BENCH_Y - 0.085 + floor_y) / 2.0, zz),
			bench.darkened(0.25))
	# Alalaude +X-kyljellä kiukaan ja väliseinän välissä.
	var low_y := floor_y + 0.42
	var lx_back := sqrt(r * r - pow(low_y - cy, 2.0)) - 0.02
	for i in 4:
		B.mesh(benches, B.boxm(Vector3(0.09, 0.035, bz1 - (-0.95))), Vector3(lx_back - 0.045 - i * 0.1, low_y - 0.0175, (bz1 - 0.95) / 2.0), bench.darkened(0.05))
	for zz: float in [-0.9, bz1 - 0.06]:
		B.mesh(benches, B.boxm(Vector3(0.05, low_y - 0.05 - floor_y, 0.05)), Vector3(lx_back - 0.36, (low_y - 0.05 + floor_y) / 2.0, zz), bench.darkened(0.25))
	# Pukuhuone: penkki -X-kyljellä, naulakko ja pyyhkeet +X-seinällä.
	for i in 4:
		B.mesh(benches, B.boxm(Vector3(0.09, 0.035, front_z - part_z - 0.12)), Vector3(-lx_back + 0.045 + i * 0.1, low_y - 0.0175, (part_z + front_z) / 2.0),
			bench.darkened(0.08))
	var naulakko := Node3D.new()
	naulakko.name = "Naulakko"
	shell.add_child(naulakko)
	B.mesh(naulakko, B.boxm(Vector3(0.04, 0.05, 0.6)), Vector3(0.82, 1.75, (part_z + front_z) / 2.0), pine.darkened(0.3))
	for k in 2:
		B.mesh(naulakko, B.boxm(Vector3(0.03, 0.55, 0.22)), Vector3(0.8, 1.48, (part_z + front_z) / 2.0 - 0.15 + k * 0.3),
			[Color(0.85, 0.3, 0.25), Color(0.3, 0.5, 0.75)][k])
	# Kiuas takanurkassa: musta pesä, kivikori, hehkuva luukku istujiin päin (-X) ja piippu kattoon (ulkona mokki.gd).
	var stove := Node3D.new()
	stove.name = "Kiuas"
	room.add_child(stove)
	var iron := Color(0.12, 0.12, 0.13)
	var sp: Vector3 = TYN_KIUAS
	B.mesh(stove, B.boxm(Vector3(0.4, 0.55, 0.42)), Vector3(sp.x, floor_y + 0.275, sp.z), iron)
	for k in 4:  # kivikorin pinnat
		var side := Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0))
		B.mesh(stove, B.boxm(Vector3(0.02 if absf(side.x) > 0.5 else 0.4, 0.16, 0.42 if absf(side.x) > 0.5 else 0.02)),
			Vector3(sp.x, floor_y + 0.63, sp.z) + Vector3(side.x * 0.19, 0, side.z * 0.2), iron.lightened(0.08))
	for k in 12:  # kivet kahtena kerroksena: 8 reunoilla, 4 päällä
		var low := k < 8
		var ang := k * TAU / (8.0 if low else 4.0) + (0.0 if low else 0.4)
		var rr := 0.12 if low else 0.055
		B.mesh(stove, B.sphere(0.065 + (k % 3) * 0.01, 8), Vector3(sp.x + cos(ang) * rr, floor_y + (0.61 if low else 0.69), sp.z + sin(ang) * rr),
			Color(0.42, 0.4, 0.38).darkened(0.08 * (k % 3)))
	var hatch := B.mesh(stove, B.boxm(Vector3(0.01, 0.1, 0.18)), Vector3(sp.x - 0.205, floor_y + 0.18, sp.z), Color.WHITE)
	hatch.material_override = B.unshaded(Color(1.6, 0.55, 0.12))
	var top_y := cy + sqrt(r * r - 0.38 * 0.38)
	B.mesh(stove, B.cyl(0.06, 0.06, top_y - (floor_y + 0.55), 10), Vector3(0.38, (top_y + floor_y + 0.55) / 2.0, sp.z), Color(0.7, 0.7, 0.72))
	return room


# --- Salmisen uinti ja sukeltelu ----------------------------------------------------

const SWIM_LINES := ["Vesi on silkkiä. Ei tarvitse olla missään muualla.", "Aurinko lämmittää selkää, varpaat ei ylety pohjaan.",
	"Kaislikossa ruikuttaa sorsa. Muuten hiljaista.", "Tätä vartenhan kesä on keksitty."]
const DIVE_LINES := ["Hiekkapohja aaltoilee kuin pyykkilauta.", "Ahvenparvi kääntyy kuin yksi kala.",
	"Auringon säteet huojuvat pohjalla.", "Pohjassa kiiltää simpukankuori."]
const UNDERWATER_POS := Vector3(9000, -600, 9000)  # oma tasku: vedenalainen hiekkapohja
## Uintianimaatioiden juuren korkeus vedenpinnasta: Swim_Fwd on vaakatasossa juuren korkeudella (pää +0,02 m),
## Swim_Idle polskii pystyssä (pää +0,31 m). Pää ja hartiat jäävät pinnalle.
const SWIM_Y := -0.1
const TREAD_Y := -0.22


## Uima-asu: paljas iho ja siniset uimahousut (saunavaatteiden pohjalta).
static func swim_look(base: Dictionary) -> Dictionary:
	var look := sauna_look(base)
	# Yleisellä uimarannalla uimahousut (saunan alastomuus ei koske rantaa), paljain jaloin.
	look.merge({"pants": Color(0.1, 0.28, 0.62), "shorts_y": 0.72, "mpfb_pants": "short", "bare_skin": Color(0.93, 0.74, 0.62)},
		true)
	return look


## Salmisen uimarannalla: kahlaus hiekkapohjalle, rintauintia ja sukellus kirkkaaseen veteen (vedenalainen kuva:
## aaltoileva hiekkapohja, kaisloja, ahvenparvi, valokiilat ja kuplat), sitten pinnalle polskimaan. frame =
## rannan kehys vesirajassa (+Z järvelle, Mokki.beach_frame), wl = vedenpinnan korkeus maailmassa, ground(p) = maan
## korkeus maailman pisteessä p (kahlaus).
func swim_dive(frame: Transform3D, wl: float, ground: Callable, done: Callable, title := "SALMINEN",
		sub := "Maailman paras uimaranta. Hiekka lämmittää jalkapohjia.", sub_end := "Maailman paras uimaranta. Ei epäilystäkään.") -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	_cam.current = true
	_cam.fov = 55.0
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var fwd := frame.basis * Vector3(0, 0, 1)
	var side := frame.basis * Vector3(1, 0, 0)
	# Paikka rannan kehyksessä: z järvelle, y vedenpinnasta (kahlatessa maan tasosta).
	var at := func(x: float, z: float, y: float) -> Vector3:
		var g := frame * Vector3(x, 0, z)
		return Vector3(g.x, wl + y, g.z)
	var hero := Looks.make(_props, swim_look(Looks.player()))
	var st := {"x": 0.0, "z": -5.0, "y": 0.0, "pitch": 0.0, "yaw": 0.0, "wade": true, "pocket": false, "t": 0.0}
	var base_yaw := frame.basis.get_euler().y
	var upd := func() -> void:
		if not is_instance_valid(hero):
			return
		st.t += get_process_delta_time()
		var p: Vector3
		if st.pocket:
			p = UNDERWATER_POS + Vector3(st.x, st.y, st.z)
		elif st.wade:
			# Hiekalla maan tasossa, vedessä pohja laskee vyötärölle asti.
			p = frame * Vector3(st.x, 0, st.z)
			p.y = maxf(ground.call(p), wl - 1.2)
		else:
			p = at.call(st.x, st.z, st.y)
		hero.global_transform = Transform3D(Basis(Vector3.UP, (0.0 if st.pocket else base_yaw) + PI + st.yaw) * Basis(Vector3.RIGHT, st.pitch), p)
	get_tree().process_frame.connect(upd)
	var glide := func(key: String, to: float, sec: float, trans := Tween.TRANS_SINE) -> Tween:
		var t := _tween()
		t.tween_method(func(v: float) -> void: st[key] = v, float(st[key]), to, sec).set_trans(trans)
		return t
	var follow := func(off: Vector3, look_off: Vector3, sec: float) -> void:
		var t0 := _now_ms()
		while busy and _now_ms() - t0 < sec * 1000.0:
			var hp := hero.global_position
			var o: Vector3 = (fwd * off.z + side * off.x) if not st.pocket else Vector3(off.x, 0, off.z)
			_cam.global_position = hp + o + Vector3(0, off.y, 0)
			_cam.look_at(hp + Vector3(0, look_off.y, 0) + ((fwd * look_off.z) if not st.pocket else Vector3(0, 0, look_off.z)), Vector3.UP)
			await get_tree().process_frame
	# Roiskeet: valkoiset pisarat pinnalta.
	var splash := CPUParticles3D.new()
	splash.amount = 110
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	splash.emission_sphere_radius = 0.16
	splash.scale_amount_min = 0.35
	splash.scale_amount_max = 1.3
	splash.lifetime = 0.9
	splash.one_shot = true
	splash.emitting = false
	splash.explosiveness = 0.85
	splash.direction = Vector3.UP
	splash.spread = 35.0
	splash.initial_velocity_min = 1.5
	splash.initial_velocity_max = 3.2
	splash.gravity = Vector3(0, -9.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.014
	sm.height = 0.028
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = B.unshaded(Color(0.9, 0.95, 1.0, 0.85))
	splash.mesh = sm
	_props.add_child(splash)
	var splash_at := func(p: Vector3) -> void:
		splash.global_position = Vector3(p.x, wl + 0.05, p.z)
		splash.restart()
		Sfx.play("molskahdus", 0.0, randf_range(0.95, 1.05))
	_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_title.add_theme_font_size_override("font_size", 80)
	# 1. Rannalta: ensin sankarin takaa järvelle, sitten vedestä kohti: kasvot ja ranta.
	hero.play("Walk", 0.0)
	_otsikko_nosta()
	_title.text = title
	_sub.text = sub
	_fade_to(0.0, 0.8)
	var wade := glide.call("z", 4.5, 5.6, Tween.TRANS_LINEAR) as Tween
	await follow.call(Vector3(-1.9, 1.75, -3.4), Vector3(0, 1.05, 2.4), 2.9)
	_title.text = ""
	_sub.text = "Varpaat veteen... ihan lämmintä!"
	Sfx.play("roiske", -10.0)
	await follow.call(Vector3(1.5, 1.35, 3.6), Vector3(0, 1.1, 0.0), 2.7)
	if wade.is_running():
		await wade.finished
	# 2. Rintauintia: kamera vedenpinnan tasolla sivusta.
	st.wade = false
	st.y = 0.05  # leuka juuri pinnan yllä (pään nivel mitattu: 0,07–0,12 m juuresta, piirretty aalto n. 0,08 m)
	hero.play("Swim_Fwd", 0.3)
	for luu: String in ["neck_01", "Head"]:
		hero.set_override(luu, Vector3.RIGHT, 0.45)  # rintauinnissa pää on pystyssä ja kasvot eteenpäin
	splash_at.call(hero.global_position)
	_sub.text = "Pari vetoa rintauintia ulapalle."
	glide.call("z", 13.0, 5.5, Tween.TRANS_LINEAR)
	await follow.call(Vector3(1.5, 0.5, 2.3), Vector3(0, 0.02, 0.4), 2.8)
	_sub.text = SWIM_LINES.pick_random()
	await follow.call(Vector3(-1.7, 0.75, 2.6), Vector3(0, 0.05, -0.2), 2.7)
	# 3. Sukellus: henkäys, nokka alas ja pinnan alle.
	_sub.text = "Syvä henkäys... ja sukellus!"
	for luu: String in ["neck_01", "Head"]:
		hero.set_override(luu, Vector3.RIGHT, 0.0)
	glide.call("pitch", -1.1, 0.7)
	glide.call("y", SWIM_Y - 1.8, 1.0, Tween.TRANS_QUAD)
	get_tree().create_timer(0.35, true, false, true).timeout.connect(func() -> void: splash_at.call(hero.global_position))
	_cam.global_position = at.call(st.x + 2.0, st.z + 2.4, 0.8)  # kamera jää pinnan päälle, kun sankari sukeltaa
	_cam.look_at(at.call(st.x, st.z + 0.4, 0.0), Vector3.UP)
	await _wait(1.1)
	await _fade_to(1.0, 0.35)
	# 4. Pinnan alla: oma tasku, sininen sumu, hiekkapohja ja kalat.
	var saved := [env.fog_enabled, env.fog_light_color, env.fog_density, env.fog_mode, env.fog_sky_affect, env.fog_sun_scatter,
		sun.light_energy, env.adjustment_saturation]
	var deep := _underwater()
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.16, 0.42, 0.42)
	env.fog_density = 0.12
	env.fog_sky_affect = 1.0
	env.fog_sun_scatter = 0.0
	env.adjustment_saturation = 1.05
	st.pocket = true
	st.x = 0.0
	st.z = 6.0
	st.y = 1.4
	st.yaw = PI  # kohti -Z:aa (tasku ilman rannan kiertoa)
	st.pitch = -0.5
	hero.play("Swim_Fwd", 0.0, 0.8)
	var bubbles := _bubbles()
	hero.add_child(bubbles)
	bubbles.position = Vector3(0, 0.6, -0.6)
	_cam.fov = 62.0
	_fade_to(0.0, 0.6)
	_sub.text = DIVE_LINES.pick_random()
	glide.call("z", -6.0, 8.0, Tween.TRANS_LINEAR)
	glide.call("pitch", 0.0, 1.5)
	glide.call("y", 0.9, 2.0)
	await follow.call(Vector3(-2.2, 0.4, -2.5), Vector3(0, 0.2, 0.5), 3.4)
	_sub.text = DIVE_LINES.pick_random()
	await follow.call(Vector3(1.6, -0.3, 1.8), Vector3(0, 0.4, -1.2), 3.0)
	# Ylös kohti valoa.
	_sub.text = "Keuhkot vaativat ilmaa. Ylös valoa kohti!"
	glide.call("pitch", 1.0, 0.8)
	glide.call("y", 4.6, 2.2, Tween.TRANS_QUAD)
	await follow.call(Vector3(0.8, -0.5, 2.6), Vector3(0, 0.8, -0.5), 2.0)  # kamera pysyy pohjan yllä
	await _fade_to(1.0, 0.3)
	deep.queue_free()
	env.fog_enabled = saved[0]
	env.fog_light_color = saved[1]
	env.fog_density = saved[2]
	env.fog_mode = saved[3]
	env.fog_sky_affect = saved[4]
	env.fog_sun_scatter = saved[5]
	env.adjustment_saturation = saved[7]
	_cam.fov = 55.0
	# 5. Pinnalle polskimaan, kasvot järvelle ja kameraan: lähikuva vedenpinnasta, ranta ja kyltti taustalla.
	bubbles.visible = false
	st.pocket = false
	st.x = 0.0
	st.z = 13.0
	st.y = TREAD_Y - 1.2
	st.pitch = 0.0
	st.yaw = 0.0
	if hero.ilmeet != null:
		hero.ilmeet.aseta("nauru", 0.9, true)
	hero.play("Swim_Idle", 0.0)
	_fade_to(0.0, 0.3)
	glide.call("y", -0.04, 0.5, Tween.TRANS_BACK)  # hartiat pinnassa, koko kasvot näkyvissä
	get_tree().create_timer(0.3, true, false, true).timeout.connect(func() -> void: splash_at.call(hero.global_position))
	Sfx.play("whoosh", -8.0, 1.3)
	_cam.global_position = at.call(0.45, 14.9, 0.42)
	_cam.look_at(at.call(0.0, 13.0, 0.3), Vector3.UP)
	_sub.text = "Pinnalle! Pwaah. Hiukset silmillä, iso virne."
	await _wait(2.6)
	# Kamera nousee ja kääntyy rannalle: kyltti ja hiekkaranta taustalla.
	var t0 := _now_ms()
	_title.text = title
	_sub.text = sub_end
	while busy and _now_ms() - t0 < 4200:
		var u := clampf((_now_ms() - t0) / 4200.0, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		_cam.global_position = at.call(lerpf(0.45, 2.2, e), lerpf(14.9, 16.8, e), lerpf(0.42, 1.5, e))
		_cam.look_at(at.call(0.0, lerpf(13.0, 8.0, e), lerpf(0.3, 0.6, e)), Vector3.UP)
		await get_tree().process_frame
	_title.text = ""
	_sub.text = ""
	await _end(func() -> void:
		get_tree().process_frame.disconnect(upd)
		_cam.fov = 50.0
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Vedenalainen hiekkapohja omassa taskussaan (UNDERWATER_POS): aaltoileva hiekka, kiviä, kaisloja ja vesikasveja,
## ahvenparvi, valokiilat ja alapuolelta nähty vedenpinta.
func _underwater() -> Node3D:
	var root := Node3D.new()
	_props.add_child(root)
	root.global_position = UNDERWATER_POS
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	# Hiekkapohja harjanteineen ja liikkuvine valoverkkoineen (jarvenpohja.gdshader); kaukana sumu peittää reunat.
	var pohja := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(44, 44)
	pm.subdivide_width = 60
	pm.subdivide_depth = 440
	pohja.mesh = pm
	pohja.material_override = B.shader_mat("res://shaders/jarvenpohja.gdshader")
	root.add_child(pohja)
	for k in 14:  # pyöristyneet luonnonkivet puoliksi hiekassa
		var r := rng.randf_range(0.15, 0.6)
		var kivi := B.mesh(root, B.kivi_mesh(k, r), Vector3(rng.randf_range(-9, 9), r * 0.12, rng.randf_range(-16, 16)), Color.WHITE)
		kivi.scale = Vector3(1.25, 0.6, 1.0)
		kivi.rotation.y = k * 1.7
		var harmaa := rng.randf_range(0.36, 0.5)
		kivi.material_override = B.shader_mat("res://shaders/kallio.gdshader", {"savy": Color(harmaa, harmaa, harmaa * 0.92), "sammal": 0.3})
	# Kaislat: kaarevat, kärkeä kohti kapenevat lehdet tuppaina. Uintilinja ja kameran reitit (x -2,2, 0,8 ja 1,6) jäävät vapaiksi.
	var lehdet := [_kaisla(0.18), _kaisla(0.34), _kaisla(0.5)]
	var vihreat: Array = []
	for k in 4:
		var wm := B.mat(Color(0.23, 0.4, 0.16).lerp(Color(0.42, 0.5, 0.2), k / 3.0)).duplicate() as StandardMaterial3D
		wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		vihreat.append(wm)
	for k in 34:
		var x := rng.randf_range(2.6, 10.0) * (1.0 if k % 2 else -1.0) - (0.3 if k % 2 == 0 else 0.0)
		var tupas := Vector3(x, 0, rng.randf_range(-16, 16))
		for m in rng.randi_range(4, 8):
			var w := MeshInstance3D.new()
			w.mesh = lehdet[rng.randi() % 3]
			w.material_override = vihreat[rng.randi() % 4]
			root.add_child(w)
			w.position = tupas + Vector3(rng.randf_range(-0.22, 0.22), 0, rng.randf_range(-0.22, 0.22))
			w.rotation.y = rng.randf() * TAU
			w.scale = Vector3(1.0, rng.randf_range(0.7, 2.3), 1.0)
			w.set_meta("sway", k * 0.7 + m * 0.2)
	# Ulpukat: varsi pohjasta pintaan ja lehti pinnassa.
	for k in 9:
		var ux := Vector3(rng.randf_range(2.4, 6.0) * (1.0 if k % 2 else -1.0), 0, rng.randf_range(-11, 7))
		B.tube(root, ux, ux + Vector3(rng.randf_range(-0.5, 0.5), 4.9, rng.randf_range(-0.5, 0.5)), 0.012, Color(0.36, 0.44, 0.2))
		B.mesh(root, B.cyl(0.19, 0.19, 0.015, 20), ux + Vector3(0, 4.93, 0), Color(0.24, 0.42, 0.16)).scale = Vector3(1.25, 1.0, 1.0)
	var shell := B.mesh(root, B.sphere(0.06, 8), Vector3(0.6, 0.02, -2.0), Color(0.95, 0.92, 0.85))
	shell.scale = Vector3(1.0, 0.35, 0.8)
	# Vedenpinta alhaalta: kirkas, huojuva taso.
	var surf := B.mesh(root, B.boxm(Vector3(80, 0.02, 80)), Vector3(0, 5.0, 0), Color.WHITE)
	surf.material_override = B.unshaded(Color(0.55, 0.85, 0.85))
	# Valokiilat: läpikuultavat vinot tasot.
	var ray_mat := StandardMaterial3D.new()
	ray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ray_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ray_mat.albedo_color = Color(0.85, 1.0, 0.9, 0.2)
	ray_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ray_mat.albedo_texture = _pehmea_kiekko()  # reunat häipyvät: terävä suorakaide näytti levyltä
	ray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for k in 9:
		var ray := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(0.5, 1.3), 7.5)
		ray.mesh = q
		ray.material_override = ray_mat
		root.add_child(ray)
		ray.position = Vector3(rng.randf_range(-5, 5), 2.6, rng.randf_range(-10, 8))
		ray.rotation = Vector3(0.25, rng.randf_range(0, PI), 0.15)
		ray.set_meta("sway", rng.randf() * TAU)
	# Pinnan läpi siivilöityvä valo: muuten uimari ja kalat ovat mustia siluetteja sumua vasten.
	var valo := OmniLight3D.new()
	valo.light_color = Color(0.72, 1.0, 0.9)
	valo.light_energy = 2.2
	valo.omni_range = 16.0
	valo.omni_attenuation = 0.6
	valo.shadow_enabled = false
	root.add_child(valo)
	valo.position = Vector3(1.6, 4.4, -1.5)
	# Aurinko pinnan läpi: pehmeä hehku ylhäällä.
	var kehra := MeshInstance3D.new()
	var kq := QuadMesh.new()
	kq.size = Vector2(9, 9)
	kehra.mesh = kq
	var km := ray_mat.duplicate() as StandardMaterial3D
	km.albedo_color = Color(1.0, 1.0, 0.86, 0.75)
	kehra.material_override = km
	root.add_child(kehra)
	kehra.position = Vector3(1.2, 4.85, -4.5)
	kehra.rotation.x = PI / 2.0
	# Ahvenparvi: raidalliset kalat kiertävät kehää.
	var school := Node3D.new()
	root.add_child(school)
	school.position = Vector3(1.5, 1.6, -3.0)
	var mallit: Array = []  # kolme kokoa kalastuksen ahvenmallista (kala3d.gd); parvi jakaa verkot
	for pit: float in [0.27, 0.32, 0.37]:
		var pesa := Node3D.new()
		var kala: Node3D = Kala3D.luo(pesa, "ahven", pit)
		kala.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0))  # pää (-Y) eteen (+Z), selkä (-Z) ylös
		kala.position = Vector3(0, 0, -pit / 2.0)
		mallit.append(pesa)
	for k in 16:
		var f: Node3D = mallit[k % 3] if k < 3 else (mallit[k % 3] as Node3D).duplicate()
		school.add_child(f)
		var a := k * TAU / 16.0 + rng.randf_range(-0.2, 0.2)
		var rr := rng.randf_range(1.6, 2.6)
		f.position = Vector3(cos(a) * rr, rng.randf_range(-0.5, 0.5), sin(a) * rr)
		f.rotation.y = -a
		f.set_meta("uinti", [-a, rng.randf() * TAU])
	# Hauki väijyy paikallaan kaislikon reunassa.
	var hauki := Node3D.new()
	root.add_child(hauki)
	var hk: Node3D = Kala3D.luo(hauki, "hauki", 0.85)
	hk.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0))
	hauki.position = Vector3(2.7, 0.55, 0.6)
	hauki.rotation.y = -2.1
	var sway := func() -> void:
		if not is_instance_valid(root):
			return
		var t := _now_ms() / 1000.0
		school.rotation.y = -t * 0.45
		surf.position.y = 5.0 + sin(t * 1.3) * 0.05
		for f in school.get_children():
			var u: Array = f.get_meta("uinti")
			f.rotation.y = float(u[0]) + sin(t * 7.0 + float(u[1])) * 0.09  # potku pyrstöllä
		for c in root.get_children():
			if c.has_meta("sway"):
				c.rotation.z = sin(t * 0.9 + float(c.get_meta("sway"))) * 0.18
	get_tree().process_frame.connect(sway)
	root.tree_exiting.connect(func() -> void: get_tree().process_frame.disconnect(sway))
	return root


## Kaislan lehti (korkeus 1 m, skaalataan): kaartuu kaaren verran ja kapenee kärkeen.
static func _kaisla(kaari: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 10:
		var u := i / 9.0
		var lev := 0.022 * (1.0 - u * u * 0.92)
		for sx: float in [-1.0, 1.0]:
			st.set_normal(Vector3(sx * 0.35, -kaari * u, 1.0).normalized())
			st.add_vertex(Vector3(sx * lev, u, kaari * u * u))
	return st.commit()


## Pehmeä valkoinen kiekko (alfa häipyy reunaan): valokiilat ja hehkut.
static func _pehmea_kiekko() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.width = 64
	tx.height = 64
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	return tx


## Kuplat suusta: pienet kirkkaat pallot nousevat huojuen.
func _bubbles() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var m := SphereMesh.new()
	m.radius = 0.03
	m.height = 0.06
	var bm := B.unshaded(Color(0.85, 1.0, 1.0, 0.7))
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = bm
	p.mesh = m
	p.local_coords = false
	return p


# --- Taksireissu Kajaanin baariin ----------------------------------------------------------

const TAXI_ROAD := Vector3(-3400, 0, -3400)
const TAXI_OUT_LINES := ["Kajaaniin vai? No mennään.", "Kuutonen jää kotiin, baarissa juodaan hanasta.",
	"Siellä on paperitehtaan porukka taas liikkeellä..."]
## Paluukyyti retkeltä tai varuskunnasta (ei kotimatka: TAXI_HOME_LINES puhuu Paapelin pihasta).
const TAXI_BACK_LINES := ["No, oliko reissu rahan arvoinen?", "Samaa tietä takasin, ei tarvi neuvoa.",
	"Kertokaa sitten kavereille, kuka ajoi."]
const TAXI_HOME_LINES := ["No, oliko reissu rahan arvoinen?", "Paapelin pihaan asti. Onnea vaan.", "Santtu taitaa olla hereillä..."]


## Menomatka: taksi kaahaa katuvalojen alla kohti Kajaanin valoja, kuski juttelee ja radiosta soi biisi.
func taxi_to_taneli(done: Callable) -> void:
	taxi_ride("KAJAANIIN", "Taksi kaahaa kohti Kajaanin valoja.", TAXI_OUT_LINES, done)


## Matkojen välianimaatiot (mopo, taksi, bussi, oma auto, juna) ovat omassa tiedostossaan: leikatut kuvat ja maisema.
func _matka() -> RefCounted:
	return load("res://scripts/matkakohtaus.gd").new(self)


## Taksimatka (title ja sub ruudulla, kuskin repliikit lines): Kajaaniin, Hoikankankaalle, retkelle ja retkeltä takaisin.
func taxi_ride(title: String, sub: String, lines: Array, done: Callable, truck := false) -> void:
	await _matka().taksi(title, sub, lines, done, truck)


## Paluumatka Kajaanista mökin pihaan. stats näytetään matkalla.
func taxi_home(_home: Vector3, stats: String, done: Callable) -> void:
	await _matka().taksi_kotiin(get_parent().mokki, stats, TAXI_HOME_LINES, done)


# --- Junamatka Vaalan ja Kajaanin välillä (main.gd _juna_*) --------------------------------------------------------

## Konnarin ja matkan repliikit suunnan mukaan (Oulu–Kontiomäki-rataa Kontiomäelle ja siellä suunnanvaihto Kajaaniin).
const TRAIN_LINES := {
	"kajaani": ["Konnari: \"Liput, olkaa hyvä. Kajaaniin? Kontiomäellä veturi vaihtaa päätä.\"",
		"Paltamon kohdalla Oulujärvi välkkyy puiden takaa.", "Kontiomäki. Veturi irrotetaan ja kytketään toiseen päähän.",
		"Paperitehtaan piiput siintää taivaanrannassa.", "Kajaanin asema."],
	"vaala": ["Konnari: \"Vaalaan? Vaihto ei tarvita, mutta Kontiomäellä seistään hetki.\"",
		"Kajaaninjoki jää taakse. Tehtaan savu nousee suoraan ylös.", "Kontiomäki. Veturi kiertää junan toiseen päähän.",
		"Oulujärvi oikealla, sitten Vaala.", "Vaalan asema."],
}


## Junamatka: dieseljuna (Dv12 ja siniset vaunut) järven rantaa, välissä kuva vaunun sisältä (sankari ja konnari).
## kohde = "kajaani" tai "vaala". nayta (valinn.): tuo kohdekartan näkyviin ja palauttaa sen, jolloin matka päättyy kuvaan oikealta
## asemalta (matkakohtaus.gd _saapuminen).
func train_ride(kohde: String, done: Callable, ready := Callable(), nayta := Callable()) -> void:
	await _matka().juna(kohde, TRAIN_LINES.get(kohde, TRAIN_LINES.kajaani), done, ready, nayta)


# --- Bussimatka Kajaanin ja Vaalan välillä (main.gd _bussi_*) ---------------------------------------------------

## Matkan repliikit suunnan mukaan (vt 22 Oulujärven pohjoisrantaa: Paltamo, Kivesjärvi, Mieslahti).
const BUS_LINES := {
	"vaala": ["Kuski leimaa lipun ja nyökkää: \"Istu vaan.\"", "Paltamon kirkko vilahtaa. Oulujärvi välkkyy vasemmalla.",
		"Mieslahden kohdalla tie mutkittelee rantaa pitkin.", "VAALA 5. Kuski ottaa kaasua pois.", "Vaalan matkakeskus."],
	"kajaani": ["Kuski repäisee lipun: \"Kajaaniin. Asema on päätepysäkki.\"", "Oulujärvi oikealla, laineet harmaina.",
		"Paltamon jälkeen metsää ja peltoa, kuski kuuntelee Radio Kajaania.", "Paperitehtaan piiput siintää taivaanrannassa.", "Kajaanin linja-autoasema."],
}


## Bussimatka: 90-luvun pikavuoroauto valtatiellä 22 järven ja metsän välissä, pelaaja ikkunapaikalla järven puolella.
## kohde = "vaala" tai "kajaani".
func bus_ride(kohde: String, done: Callable, ready := Callable(), nayta := Callable()) -> void:
	await _matka().bussi(kohde, BUS_LINES.get(kohde, BUS_LINES.vaala), done, ready, nayta)


# --- Oma auto (#131, rikos/oma_auto.gd) ---------------------------------------------------------------------------

const AUTO_KARRY := 1.1  # peräkärryn keskikohta auton perästä taaksepäin (vetoaisa välissä)
## Testikoukku (oma_auto): {"st", "hero", "myyja", "avaimet", "auto", "karry", "mopo"} ja kuvat helena_linna_cast.kuvat.
var oma_auto_cast := {}


## Omalla autolla Kajaanin ja Vaalan väliä (rikos/oma_auto.gd vaalaan/kajaaniin): pelaaja ratissa ja mopo perässä
## peräkärryssä. auto: {"malli", "vari", "kilpi", "title", "repliikit"}; done pimeässä (saapuminen main.gd:ssä).
func oma_auto_ajo(kohde: String, auto: Dictionary, done: Callable, ready := Callable()) -> void:
	await _matka().oma_auto(kohde, auto, done, ready)


## Yksiakselinen peräkärry auton perään (vetoaisa, lavan laidat, pyörät lokasuojineen) ja Paapelin mopo lavalla
## kuljetusliinoin. back = auton perän z (Vehicles.TUUNAUS_MITAT). Pyörät metatiedossa "pyorat".
func _perakarry(car: Node3D, back: float) -> Node3D:
	var k := Node3D.new()
	car.add_child(k)
	var lava_pit := 1.9
	k.position = Vector3(0, 0, back + AUTO_KARRY + lava_pit / 2.0)
	var harmaa := Color(0.5, 0.52, 0.55)
	var musta := Color(0.06, 0.06, 0.06)
	B.mesh(k, B.boxm(Vector3(1.25, 0.06, lava_pit)), Vector3(0, 0.52, 0), Color(0.42, 0.33, 0.22))  # vanerilava
	for sx: float in [-0.64, 0.64]:  # laidat
		B.mesh(k, B.boxm(Vector3(0.03, 0.28, lava_pit)), Vector3(sx, 0.68, 0), harmaa)
	for sz: float in [-lava_pit / 2.0, lava_pit / 2.0]:
		B.mesh(k, B.boxm(Vector3(1.3, 0.28, 0.03)), Vector3(0, 0.68, sz), harmaa)
	# Vetoaisa kolmiona auton vetokoukulle.
	var koukku := Vector3(0, 0.45, -lava_pit / 2.0 - AUTO_KARRY + 0.05)
	for sx: float in [-0.5, 0.5]:
		B.tube(k, Vector3(sx, 0.5, -lava_pit / 2.0 + 0.05), koukku, 0.03, harmaa)
	B.mesh(k, B.sphere(0.05, 8), koukku, musta)
	var pyorat: Array = []
	for sx: float in [-0.74, 0.74]:
		var w := Node3D.new()
		w.position = Vector3(sx, 0.28, 0.1)
		k.add_child(w)
		B.mesh(w, B.cyl(0.28, 0.28, 0.16, 14), Vector3.ZERO, musta, Vector3(0, 0, 90))
		B.mesh(w, B.cyl(0.15, 0.15, 0.17, 10), Vector3.ZERO, Color(0.7, 0.7, 0.72), Vector3(0, 0, 90))
		pyorat.append(w)
		B.mesh(k, B.boxm(Vector3(0.22, 0.03, 0.7)), Vector3(sx, 0.62, 0.1), harmaa)  # lokasuoja
	k.set_meta("pyorat", pyorat)
	# Mopo lavalla keula eteen (auton suuntaan), kuljetusliinat ohjaustankoon.
	var mopo := Node3D.new()
	k.add_child(mopo)
	mopo.position = Vector3(0, 0.55, 0.02)
	(load("res://scripts/mopo.gd") as GDScript).build_model(mopo)
	for sx: float in [-0.35, 0.35]:
		B.tube(k, Vector3(sx * 0.3, 1.5, -0.5), Vector3(sx * 1.7, 0.83, -0.9), 0.012, Color(0.95, 0.6, 0.1))
	k.set_meta("mopo", mopo)
	return k


## Avaimet käteen: myyjä ojentaa oman auton avaimet keulan edessä, lähikuva avaimista, avaimet siirtyvät pelaajan käteen
## ja otsikko OMA AUTO (auton nimi ja vuosimalli). at = lavan origo keulan edessä (maailma), ulos = auton keulan suunta,
## maa = piste -> maan pinta, auto_tr = auton paikka (maailma; auto on pelimaailman propi). Rajaus lasketaan (_hl_kuva):
## molemmat hahmot ja auton katto kuvaan, kupla ylös.
func auton_avaimet(at: Vector3, ulos: Vector3, maa: Callable, myyja_look: Dictionary, a: Dictionary, auto_tr: Transform3D,
		done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 45.0
	var auto_fwd: Vector3 = -(auto_tr.basis.z)
	auto_fwd.y = 0.0
	auto_fwd = auto_fwd.normalized()
	var st := _farm_stage(at, auto_fwd, maa)
	# Paikallinen kehys: -Z = auton keulan suunta (pihalle), origo keulan edessä (oma_auto.gd avaimet). Pelaaja ja myyjä
	# vastakkain auton akselin poikki; rivin autojen välissä (1,6 m) ei ole tilaa kahdelle hahmolle.
	var hl := Vector3(-0.5, 0, 0.0)
	var ml := Vector3(0.55, 0, -0.1)
	var hero := _farm_person(st, Looks.player(), hl, ml, true)
	var myyja := _farm_person(st, myyja_look, ml, hl)
	var keys := _avainnippu()
	myyja.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	oma_auto_cast = {"st": st, "hero": hero, "myyja": myyja, "avaimet": keys, "kuvat": {}}
	helena_linna_cast = {"kuvat": oma_auto_cast.kuvat}  # _hl_kuva kirjaa rajaukset tähän
	_hl_tolppa = Vector3.INF
	# Rajauspisteet törmäyslaatikon yläpuolelta (oma_auto.gd AUTO_LAATIKKO: yläpinta 1,5 m): laatikon sisällä oleva piste
	# on _hl_vapaa:lle aina peitossa.
	var katto: Vector3 = auto_tr * Vector3(0, 1.58, 0)
	var rivi := "Tässä avaimet. Ajele nätisti."  # lyhyt kupla: rajaus mahtuu pihalle (auton nimi on otsikossa)
	_fade_to(0.0, 0.6)
	myyja.play("Idle_Talking", 0.2)
	_farm_say(st, myyja, "Myyjä", rivi, KUPLA_YLOS)
	var hahmot := [hero, myyja]
	var pts: Array = []
	for ch: Node3D in hahmot:
		pts.append(ch.global_position + Vector3(0, 0.1, 0))
		pts.append(ch.global_position + Vector3(0, 1.85, 0))
	pts.append([myyja.to_global(Vector3(0, KUPLA_YLOS, 0)), _kupla_osuus("Myyjä: " + rivi)])
	var mid: Vector3 = (hero.global_position + myyja.global_position) / 2.0
	var sivu: Vector3 = (st.g as Node3D).global_transform.basis.x
	# Kamera pihan puolelta kohti autoa (katsesuunta -auto_fwd): auto hahmojen takana.
	var k1 := _hl_kuva("auto_avaimet", mid + Vector3(0, 1.1, 0), _hl_suunnat(-auto_fwd + sivu * 0.35 + Vector3(0, -0.25, 0), 0.6),
		pts, Rect2(0.12, 0.2, 0.76, 0.62), 2.4, 12.0)
	await _hl_ajo(k1, 0.05, maxf(3.6, Sfx.voice_length("myyja", rivi) + VOICE_TAIL))
	await _testikohta("avaimet")
	# Lähikuva: avaimet myyjän kädessä vähintään n. 40 px (CLAUDE.md: toiminnan kohde näkyviin), kädet ja kasvot rajautuvat.
	myyja.play("Idle", 0.2)
	_farm_say(st, myyja, "", "")
	# Luun kiinnitys seuraa animaation kättä ennen IK:ta: avaimet irti kädestä ja kämmenelle laskettuun kohtaan (_ojenna).
	keys.reparent(st.g as Node3D)
	keys.scale = Vector3.ONE * 1.6  # lähikuvassa vähän oikeaa isompi (CLAUDE.md: pienet esineet näkyviin)
	myyja.set_meta("ojennus", keys)
	var pito := myyja.create_tween().set_loops()  # käsi ojennettuna joka ruutu (animaatio kirjoittaisi sen yli)
	pito.tween_method(func(_v: float) -> void: _ojenna(myyja, hero), 0.0, 1.0, 1.0)
	_ojenna(myyja, hero)
	await get_tree().process_frame
	_ojenna(myyja, hero)
	var kp: Vector3 = keys.global_position
	var k3 := _hl_kuva("auto_avainlahi", kp, _hl_suunnat(-auto_fwd + sivu * 0.5 + Vector3(0, -0.2, 0), 0.6),
		[kp + Vector3(0, 0.03, 0), kp + Vector3(0, -0.13, 0)], Rect2(0.25, 0.25, 0.5, 0.5), 0.6, 2.0)  # roikkuvat renkaasta
	await _hl_ajo(k3, 0.02, 1.8)
	await _testikohta("avaimet_lahi")
	pito.kill()
	myyja.remove_meta("ojennus")
	keys.scale = Vector3.ONE
	myyja.clear_ik_chain("arm_r")
	keys.get_parent().remove_child(keys)
	hero.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	Sfx.nappi("poiminta", 2.0)
	# Otsikkokuva: auto kokonaan, hahmot sen vieressä.
	_farm_title("OMA AUTO", "%s, vm %d" % [a.get("nimi", ""), int(a.get("vm", 0))])
	_band.visible = true
	# Päät ja vyötäröt: jalat jäävät hintalapun taakse (_hl_vapaa näkee sen törmäyksen).
	var p2: Array = [pts[1], pts[3], hero.global_position + Vector3(0, 1.0, 0), myyja.global_position + Vector3(0, 1.0, 0)]
	for q: Vector3 in [auto_tr * Vector3(-0.75, 1.0, -2.3), auto_tr * Vector3(0.75, 1.0, -2.3), katto]:
		p2.append(q)
	# Edestä, kamera pihan viirinauhan sisäpuolella (viirit 8 m autorivin edessä, ilman törmäystä: _hl_vapaa ei näe niitä),
	# hahmot ja auton keula otsikkonauhan alle kuten loppukohtauksissa.
	# Katsepiste hahmojen yllä: kuvan keskikohta osuu otsikkonauhaan, ja hahmot ja auto jäävät sen alle (puolivälissä
	# kattoa se oli auton törmäyslaatikon sisällä, ja hahmojen keskellä kaikki ei mahtunut ruudun alaosaan).
	var k2 := _hl_kuva("auto_otsikko", mid + Vector3(0, 2.4, 0), _hl_suunnat(-auto_fwd + sivu * 0.25 + Vector3(0, -0.3, 0), 0.6),
		p2, Rect2(0.06, 0.48, 0.88, 0.38), 2.5, 12.0)  # alareuna palkin yläpuolelle (0,89); 7 m ei riittänyt
	await _hl_ajo(k2, 0.04, 3.4)
	await _testikohta("auto_otsikko")
	st.bubble.queue_free()
	await _end(done)


## Ojentaa oikean käden esineineen (avaimet) kohti vastaanottajaa: käsi rinnan korkeudella edessä, kämmen ylös
## (IK kuten _hl_pida). Kutsutaan joka ruutu (tween), koska animaatio kirjoittaa käden yli.
func _ojenna(ch: Node3D, kohde: Node3D) -> void:
	if not is_instance_valid(ch) or not is_instance_valid(kohde):
		return
	var to: Vector3 = ch.to_local(kohde.global_position)
	var f := Vector3(to.x, 0, to.z).normalized()  # vastaanottajaa kohti (hahmon avaruudessa)
	var right := f.cross(Vector3.UP).normalized()  # hahmon oikea
	var head: Vector3 = ch.bone_position("Head")
	var hold := Vector3(head.x, head.y - 0.36, head.z) + f * 0.42 + right * 0.12  # rinnan korkeus (−0,5 jäi vyötärölle)
	# Kämmen alas: animaation sormet ovat koukussa, joten esine roikkuu sormenpäistä (kämmenen päällä se leijui nyrkin yllä).
	var fingers := f
	var wrist := hold - fingers * 0.08
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", wrist, wrist + right * 0.35 + Vector3(0, -0.5, 0) - f * 0.1)
	ch.set_ik_orient("arm_r", Pose.palm_down(fingers, false), 1.0)
	var esine: Variant = ch.get_meta("ojennus", null)  # ojennettava esine (luun kiinnitys ei seuraa IK:ta)
	if esine is Node3D and is_instance_valid(esine):
		var e := esine as Node3D
		# Rengas peukalon ja etusormen kärkien väliin (luut IK:n jälkeen, edellisen ruudun asento), avaimet roikkuvat alas.
		# Avainten lape (paikallinen Z) hahmon oikealle: sivulta katsova kamera näkee lappeen, ei syrjää.
		var tip: Vector3 = (ch.bone_position("thumb_03_r") + ch.bone_position("index_03_r")) / 2.0
		var gb: Basis = ch.global_basis.orthonormalized()
		var s := e.scale
		e.global_basis = Basis(gb * f, Vector3.UP, (gb * right).normalized()).orthonormalized().scaled(s)
		e.global_position = ch.to_global(tip) + Vector3(0, -0.01, 0)


# --- Kajaanin omakotitalo: avaimet (#130, rikos/omakotitalo.gd) --------------------------------------------------

var talo_cast := {}


## Välittäjä ojentaa talon avaimet oven edessä: yleiskuva kadulta talo taustalla, lähikuva avaimista (vähintään n. 40 px)
## ja otsikkokuva "OMA TALO". p: at (oven edusta), fwd (ovelta kadulle), maa, kyltti (oven kyltin keskipiste),
## pelaaja ja valittaja (Looks). Testikohdat talo_avaimet, talo_avaimet_lahi ja talo_otsikko.
func talon_avaimet(p: Dictionary, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 45.0
	var fwd: Vector3 = p.fwd
	fwd.y = 0.0
	fwd = fwd.normalized()
	var st := _farm_stage(p.at, fwd, p.maa)
	# Paikallinen kehys: -Z = ovelta kadulle, origo oven edustalla. Pelaaja ja välittäjä vastakkain oven edessä.
	var hl := Vector3(0.55, 0, -0.3)
	var vl := Vector3(-0.5, 0, -0.2)
	var hero := _farm_person(st, p.get("pelaaja", Looks.player()), hl, vl, true)
	var va := _farm_person(st, p.valittaja, vl, hl)
	var keys := _avainnippu()
	va.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	talo_cast = {"st": st, "hero": hero, "valittaja": va, "avain": keys, "kuvat": {}}
	helena_linna_cast = {"kuvat": talo_cast.kuvat}  # _hl_kuva kirjaa rajaukset tähän
	_hl_tolppa = Vector3.INF
	var rivi := "Avaimet. Tervetuloa kotiin."
	_fade_to(0.0, 0.6)
	va.play("Idle_Talking", 0.2)
	_farm_say(st, va, "Välittäjä", rivi, KUPLA_YLOS)
	var pts: Array = []
	for ch: Node3D in [hero, va]:
		pts.append(ch.global_position + Vector3(0, 0.1, 0))
		pts.append(ch.global_position + Vector3(0, 1.85, 0))
	pts.append([va.to_global(Vector3(0, KUPLA_YLOS, 0)), _kupla_osuus("Välittäjä: " + rivi)])
	var mid: Vector3 = (hero.global_position + va.global_position) / 2.0
	var sivu: Vector3 = (st.g as Node3D).global_transform.basis.x
	# Kadulta kohti taloa (katsesuunta -fwd): ovi ja seinä hahmojen takana.
	var k1 := _hl_kuva("talo_avaimet", mid + Vector3(0, 1.1, 0), _hl_suunnat(-fwd + sivu * 0.3 + Vector3(0, -0.2, 0), 0.6),
		pts, Rect2(0.12, 0.2, 0.76, 0.62), 2.4, 12.0)
	await _hl_ajo(k1, 0.05, maxf(3.4, Sfx.voice_length("valittaja", rivi) + VOICE_TAIL))
	await _testikohta("talo_avaimet")
	# Lähikuva: avaimet välittäjän ojennetussa kädessä (CLAUDE.md: toiminnan kohde näkyviin).
	va.play("Idle", 0.2)
	_farm_say(st, va, "", "")
	# Luun kiinnitys seuraa animaation kättä ennen IK:ta: avaimet irti kädestä ja kämmenelle laskettuun kohtaan (_ojenna).
	keys.reparent(st.g as Node3D)
	keys.scale = Vector3.ONE * 1.6  # lähikuvassa vähän oikeaa isompi (CLAUDE.md: pienet esineet näkyviin)
	va.set_meta("ojennus", keys)
	var pito := va.create_tween().set_loops()  # käsi ojennettuna joka ruutu (animaatio kirjoittaisi sen yli)
	pito.tween_method(func(_v: float) -> void: _ojenna(va, hero), 0.0, 1.0, 1.0)
	_ojenna(va, hero)
	await get_tree().process_frame
	_ojenna(va, hero)
	var kp: Vector3 = keys.global_position
	# Avaimet roikkuvat renkaasta alas (1,6 × 8 cm): rajauspisteet renkaasta avainten kärkeen.
	var k3 := _hl_kuva("talo_avainlahi", kp, _hl_suunnat(-fwd + sivu * 0.5 + Vector3(0, -0.2, 0), 0.6),
		[kp + Vector3(0, 0.03, 0), kp + Vector3(0, -0.13, 0)], Rect2(0.25, 0.25, 0.5, 0.5), 0.6, 2.0)
	await _hl_ajo(k3, 0.02, 1.8)
	await _testikohta("talo_avaimet_lahi")
	pito.kill()
	va.remove_meta("ojennus")
	keys.scale = Vector3.ONE
	va.clear_ik_chain("arm_r")
	keys.get_parent().remove_child(keys)
	hero.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	Sfx.nappi("poiminta", 2.0)
	# Otsikkokuva: hahmot oven edessä, ovi ja osoitekyltti näkyvissä.
	_farm_title("OMA TALO", "Hakakatu 14, Lehtikangas")
	_band.visible = true
	# Päät ja vyötäröt (jalat saavat jäädä nauhan ja alareunan väliin rajautumaan).
	var p2: Array = [pts[1], pts[3], hero.global_position + Vector3(0, 1.0, 0), va.global_position + Vector3(0, 1.0, 0)]
	# Oven nimikyltti (2,7 m) ei ole rajauspiste: se on katsepisteen tasolla ja jäisi aina ruudun alaosan rajauksen
	# yläpuolelle (osoite on otsikon alatekstissä).
	# Katsepiste hahmojen yllä kuten auto_otsikko: kuvan keskikohta otsikkonauhaan, hahmot ja ovi sen alle (hahmojen
	# korkeudelta 3–16 m ei löytynyt peitotonta rajausta).
	var k2 := _hl_kuva("talo_otsikko", mid + Vector3(0, 2.4, 0), _hl_suunnat(-fwd + sivu * 0.25 + Vector3(0, -0.3, 0), 0.6),
		p2, Rect2(0.06, 0.57, 0.88, 0.16), 2.5, 12.0)  # nauhan (0,36–0,56) ja alatekstin (0,74–) väliin: jalat tekstin alle
	await _hl_ajo(k2, 0.04, 3.4)
	await _testikohta("talo_otsikko")
	st.bubble.queue_free()
	await _end(done)


# --- Mopomatka Neittävän ja Vaalan välillä (kaksi karttaa, main.gd _on_mopo_raja) --------------------------------

## [otsikko, alateksti, kyltin teksti] suunnan mukaan.
const MOPO_RIDE_TEXT := {
	"vaala": ["VAALAAN", "Neittäväntie ja Vuolijoentie, 9 km. Kypärä on kotona.", "Vaala 9"],
	"neittava": ["NEITTÄVÄLLE", "Vuolijoentie ja Neittäväntie takaisin, 9 km.", "Neittävä 9"],
}


## Odottaa, kunnes ready() on tosi (kohdekartta rakentuu välianimaation aikana, V-08); ei tee mitään ilman ready-kutsua.
func _wait_ready(ready: Callable) -> void:
	_kartta_vaihtuu = ready.is_valid()
	if ready.is_valid() and not ready.call():
		var t0 := Time.get_ticks_msec()
		_sub.text = "Ladataan…"
		while not ready.call():
			await get_tree().process_frame
		_sub.text = ""
		if B.diag():
			print("KARTTA VAIHTUI: rakennusta odotettiin %d ms" % (Time.get_ticks_msec() - t0))


## Mopomatka kartalta toiselle (kuski ja kyytiläinen). done kutsutaan pimeässä (kartan vaihto ja saapuminen main.gd:ssä).
## ready (valinn.): palauttaa true, kun kohdekartta on rakennettu (Vaala rakentuu animaation aikana, V-08); animaation lopussa
## odotetaan sitä tarvittaessa.
func mopo_ride(suunta: String, passenger: Dictionary, done: Callable, ready := Callable()) -> void:
	await _matka().mopo(suunta, passenger, MOPO_RIDE_TEXT.get(suunta, MOPO_RIDE_TEXT.vaala), done, ready)


# --- Pentin kyyti (#299, rikos/pentti.gd) ---------------------------------------------------------------

const PENTTI_STAGE := Vector3(-6000, 0, 3000)
## Kyytikohtauksen kuplat autosta (ei näytetä mitään: vihjailu, heiluva auto, huurtuvat ikkunat ja kämmenen jälki riittävät).
const PENTTI_RIDE_LINES := ["Pentti: \"Penkit on lämpimät, sanoinhan!\"", "Pentti: \"Laitetaanpa vähän kovemmalle...\"",
	"(Radiosta soi humppa. Auto keinuu.)", "Pentti: \"Hups, vaihdekeppi!\"", "(Ikkunat on ihan huurussa.)",
	"Pentti: \"Tää on niin sanotusti ilmastoitu.\"", "(Kello lähenee puoltayötä. Auto keinuu yhä.)"]
## Kyydin kuvat auton kehyksessä (-Z keula, +X oikea kylki): [alku s, kamera alussa, kamera lopussa, katse alussa, katse
## lopussa, fov]. Pelimaailmassa auto on Zabukin parkissa keula ajokaistalle (vaala.gd pentti_spot), vasemmalla (-X)
## naapuriruudun auto ja oikealla tyhjä ruutu: yleiskuva keulan oikealta, takalasi oikealta takaa ja yläkuva ajokaistan yltä.
const PENTTI_RIDE_SHOTS := [
	[0.0, Vector3(4.4, 1.7, -7.4), Vector3(3.5, 1.55, -6.1), Vector3(-0.2, 1.15, 0.4), Vector3(-0.1, 1.2, 0.4), 50.0],
	[4.8, Vector3(1.75, 1.6, 5.2), Vector3(1.25, 1.56, 4.35), Vector3(0.12, 1.5, 2.2), Vector3(0.15, 1.5, 2.2), 40.0],
	[9.6, Vector3(6.0, 4.4, -9.0), Vector3(7.6, 6.2, -11.8), Vector3(0.0, 1.0, 0.3), Vector3(0.0, 0.9, 0.6), 50.0],
]
const PENTTI_RIDE_S := 14.5
const PENTTI_RIDE_REPLIIKKI := Vector2(3.6, 1.55)  # kuplat alkavat otsikon jälkeen (s), repliikin kesto (s)
## Aikaviive: pelin kello kyydin alussa ja lopussa (min). Aurinko laskee ja katuvalot syttyvät (main.gd _day_rhythm).
const PENTTI_RIDE_KELLO := Vector2(21.0 * 60.0, 24.6 * 60.0)
## Kämmen takalasissa: painallus ja liuku (s kyydin alusta).
const PENTTI_KASI := Vector3(6.2, 7.0, 8.8)
const PENTTI_PIILOON_R := 9.0  # ohikulkijat näin lähellä autoa piiloon kyydin ajaksi (eivät seiso takalasin edessä)


## Pelin päivänkierto kellonaikaan min välianimaation aikana (aurinko, taivas ja katuvalot pelimaailmassa).
func _kello_valo(min: float) -> void:
	var g: Node = get_parent()
	if g != null and "clock_min" in g and g.has_method("_day_rhythm"):
		g.clock_min = min
		g._day_rhythm(true)


## Kyydin oma lavaste kartan ulkopuolella (kun pelimaailman autoa ei ole, esim. testi): parkkipiha ja kaupan seinä.
func _pentti_lava() -> Dictionary:
	var stage := Node3D.new()
	stage.position = PENTTI_STAGE
	_props.add_child(stage)
	B.box(stage, Vector3(60, 0.1, 60), Vector3(0, -0.06, 0), Color(0.16, 0.2, 0.13), false)
	B.box(stage, Vector3(24, 0.02, 20), Vector3(0, 0.0, 2.0), Color(0.22, 0.22, 0.23), false)
	for x in [-5.2, -2.6, 2.6, 5.2]:
		B.box(stage, Vector3(0.12, 0.01, 5.0), Vector3(x, 0.02, 0.0), Color(0.85, 0.85, 0.8), false)
	B.box(stage, Vector3(26, 5.5, 0.4), Vector3(0, 2.75, 11.0), Color(0.82, 0.82, 0.8), false)
	B.box(stage, Vector3(26.2, 1.2, 0.5), Vector3(0, 4.9, 10.95), Kyltit.KK_KELTA, false)
	var van := Node3D.new()
	stage.add_child(van)
	var built: Dictionary = Vehicles.pentin_auto(van)
	return {"root": van, "huuru": built.huuru}


## Parkkipaikka illalla: Pentin pakettiauto keinuu humpan tahtiin, ikkunat huurtuvat ja sisältä kajastaa punainen valo,
## takalasiin painuu kämmen, ja ilta hämärtyy yöksi (aikaviive). stats ruudun alalaitaan. paikka (rikos/pentti.gd):
## pelimaailman auto {"root": auton juuri, "huuru": huurresolmu, "piilota": [solmut]}; tyhjä = oma lavaste.
func pentti_ride(stats: String, done: Callable, paikka := {}) -> void:
	_begin()
	_otsikko_y = 0.2  # otsikko auton yläpuolelle
	await _fade_to(1.0, 0.4)
	var d: Dictionary = paikka if not paikka.is_empty() and is_instance_valid(paikka.get("root")) else _pentti_lava()
	var van: Node3D = d.root
	var huuru: Node3D = d.huuru
	var piilossa: Array = []
	var piiloon: Array = d.get("piilota", []).duplicate()
	if van.get_parent() != null and not paikka.is_empty():
		for h in van.get_parent().find_children("*", "Node3D", true, false):
			if h.get_script() == Character and not van.is_ancestor_of(h) \
					and h.global_position.distance_to(van.global_position) < PENTTI_PIILOON_R:
				piiloon.append(h)
	for n in piiloon:
		if is_instance_valid(n) and n.visible:
			n.visible = false
			piilossa.append(n)
	var base := van.transform
	var isa: Node3D = van.get_parent()
	var maailma := func(p: Vector3) -> Vector3: return isa.global_transform * (base * p)  # auton kehys (keinumaton) maailmaan
	var g: Node = get_parent()
	var kello0: float = g.clock_min if g != null and "clock_min" in g else -1.0
	# Huurre omalla varjostimella (shaders/huurre.gdshader) kaikille huurrepinnoille.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/huurre.gdshader")
	var fog: Array = []
	for c: GeometryInstance3D in huuru.find_children("*", "GeometryInstance3D", true, false):
		c.material_override = mat
		fog.append(c)
	huuru.visible = true
	# Sisävalo: punainen kajo huurteen läpi ja auton ympärille asfaltille (ei varjoa: valo pääsee korin läpi).
	var sisa := OmniLight3D.new()
	sisa.light_color = Color(1.0, 0.2, 0.3)
	sisa.omni_range = 3.4
	sisa.omni_attenuation = 1.6
	sisa.light_energy = 0.0
	van.add_child(sisa)
	sisa.position = Vector3(0, 1.3, 0.9)
	# Humppa radiosta: lavabändin syntetisoima kappale, jos se on jo valmiina välimuistissa; muuten tunnusmusiikki.
	var synth := preload("res://scripts/humppa_synth.gd")
	var wav: AudioStream = synth.cached(synth.SONGS[0]) if not synth.SONGS.is_empty() else null
	if wav != null:
		Sfx.music_play(0.8, 0.0, "pentti_humppa", wav)
	else:
		Sfx.music_play(0.8)
	var bubble := B.bubble(_props, Vector3.ZERO, Color.WHITE, 1.0, false)
	_cam.current = true
	_title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	_title.add_theme_font_size_override("font_size", 90)
	var t0 := _now_ms()
	var faded := false
	var kuva := -1
	while _now_ms() - t0 < PENTTI_RIDE_S * 1000.0:
		var t := (_now_ms() - t0) / 1000.0
		var u := clampf(t / PENTTI_RIDE_S, 0.0, 1.0)
		var kello := lerpf(PENTTI_RIDE_KELLO.x, PENTTI_RIDE_KELLO.y, u)
		_kello_valo(kello)
		var yo := smoothstep(21.7 * 60.0, 23.6 * 60.0, kello)  # 0 ilta, 1 yö
		# Keinunta voimistuu, välillä tauko (humpan tahti noin 2,2 iskua sekunnissa); yöllä rajumpi.
		var amp := clampf((t - 1.0) / 2.0, 0.0, 1.0) * (0.35 if fmod(t, 4.0) > 3.4 else 1.0) * (1.0 + 0.35 * yo)
		var isku := absf(sin(t * TAU * 1.1))  # humpan isku 0..1
		var keinu := Transform3D(Basis.from_euler(Vector3(sin(t * TAU * 1.1 + 0.6) * 0.012 * amp, 0, sin(t * TAU * 2.2) * 0.04 * amp)),
			Vector3(0, absf(sin(t * TAU * 2.2)) * 0.025 * amp, 0))
		van.transform = base * keinu
		mat.set_shader_parameter("kehys", van.global_transform.affine_inverse())
		mat.set_shader_parameter("maara", smoothstep(0.8, 6.0, t))
		mat.set_shader_parameter("hehku", lerpf(0.25, 1.5, yo) * (0.75 + 0.25 * isku))
		mat.set_shader_parameter("kasi_n", clampf((t - PENTTI_KASI.x) / 0.15, 0.0, 1.0))
		mat.set_shader_parameter("kasi_y", 0.2 * smoothstep(PENTTI_KASI.y, PENTTI_KASI.z, t))
		sisa.light_energy = lerpf(0.4, 2.4, yo) * (0.7 + 0.3 * isku)
		# Kuvat: liike kuvan sisällä tasaisesti, kuvan vaihto leikkauksena.
		var k := 0
		for i in PENTTI_RIDE_SHOTS.size():
			if t >= float(PENTTI_RIDE_SHOTS[i][0]):
				k = i
		var sh: Array = PENTTI_RIDE_SHOTS[k]
		var loppu: float = float(PENTTI_RIDE_SHOTS[k + 1][0]) if k + 1 < PENTTI_RIDE_SHOTS.size() else PENTTI_RIDE_S
		var e := smoothstep(float(sh[0]), loppu, t)
		if k != kuva:
			kuva = k
			_cam.fov = sh[5]
		_cam.global_position = maailma.call((sh[1] as Vector3).lerp(sh[2], e))
		_cam.look_at(maailma.call((sh[3] as Vector3).lerp(sh[4], e)), Vector3.UP)
		bubble.global_position = van.global_transform * Vector3(0, 2.45, 0.2)  # katon lisävalojen yllä
		var r := int((t - PENTTI_RIDE_REPLIIKKI.x) / PENTTI_RIDE_REPLIIKKI.y)
		bubble.text = "" if t < PENTTI_RIDE_REPLIIKKI.x else PENTTI_RIDE_LINES[mini(r, PENTTI_RIDE_LINES.size() - 1)]
		if t > PENTTI_RIDE_REPLIIKKI.x - 0.2 and _title.text != "":
			_title.text = ""
		if not faded:
			faded = true
			_fade_to(0.0, 0.6)
			_title.text = "PENTIN KYYDISSÄ"
			_sub.text = stats
		await get_tree().process_frame
	await _end(func() -> void:
		if is_instance_valid(van):
			van.transform = base
		if is_instance_valid(sisa):
			sisa.queue_free()
		for c: GeometryInstance3D in fog:
			if is_instance_valid(c):
				c.material_override = null
		if is_instance_valid(huuru):
			huuru.visible = false
		for n in piilossa:
			if is_instance_valid(n):
				n.visible = true
		if kello0 >= 0.0:
			_kello_valo(kello0)
		_otsikko_y = 0.36
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Pentin kiertue (onnellinen loppu, joka kolmas kyyti): kuplat matkan varrelta.
const PENTTI_TOUR_LINES := ["Pentti: \"Kajaani! Torilla soitettiin humppaa kasetilta, ja mummot tanssi.\"",
	"Pentti: \"Kuhmon grillillä tarjosin kaikille makkarat. Sää maksoit.\"",
	"(Radiosta soi humppa, ja Pentti laulaa mukana. Väärin sanoin.)",
	"Pentti: \"Suomussalmella meitä luultiin bändiksi. Ei me korjattu.\"",
	"Pentti: \"Tää oli mun elämän paras kiertue. Ja ainoa.\"",
	"Pentti: \"Kotiin päin. Kerro Santulle, että olit kalassa.\""]


## Pentin kiertue: BangBus ajaa kesäyön läpi, Pentti ratissa ja pelaaja etupenkillä (matkakohtaus.gd pentti_kiertue). stats
## ruudun alalaitaan (sisältää onnellisen lopun rivin, _ending_line).
func pentti_tour(stats: String, done: Callable) -> void:
	await _matka().pentti_kiertue(stats, PENTTI_TOUR_LINES, done)



const Kala3D := preload("res://scripts/kala3d.gd")
const Pose := preload("res://scripts/pose.gd")  # kämmenen asento ja raajan sovitus pintaan


const HELENA := {
	"kuka": "helena",  # päähahmo: kasvot, joilla on ilmeet ja puhuva suu (character.gd _kasvot, docs/ilmeet.md)
	"model": "female", "shirt": Color(0.93, 0.9, 0.84), "pants": Color(0.8, 0.04, 0.1), "shoes": Color(0.78, 0.02, 0.08), "shoe": "sandaali",
	"asu": "raita", "raita": Color(0.07, 0.1, 0.28),  # merimiesraitainen neuletuubi ja punaiset shortsit käännetyin lahkein (asu.gd)
	"ripset": Color(0.03, 0.025, 0.025),
	"meikki": {"huulet": Color(0.74, 0.1, 0.16, 0.75), "luomi": Color(0.24, 0.13, 0.1, 0.45), "kynnet": Color(0.78, 0.05, 0.1, 1.0),
		"kulmat": Color(0.1, 0.06, 0.04, 0.8)},
	"hair": "ponytail", "kampaus": "ponnari", "hair_color": Color(0.24, 0.14, 0.09), "height": 1.72, "shine": 0.9, "tube_y": 1.41, "sleeve_x": 0.2,
	"shorts_y": 0.8, "bare_skin": Color(0.84, 0.62, 0.5), "curves": 1.0, "bulk": -0.2,
	"mpfb_kind": "f_bust",  # iso rintakehä (luo_hahmot.py f_bust, cupsize 1,0)
	"bust": 2.7,  # kuten Sinikalla: hyllyntä (Elastic.jiggle_gain) vaatii rinnan painon, joka tulee bust-muodosta
	"tyyli": "viehkea",  # liiketyyli täydellä painolla: keinuva kävely ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
}


static func _hoops(c: Node3D) -> void:
	for s in [-1.0, 1.0]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.022
		tm.outer_radius = 0.027
		tm.rings = 16
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = B.mat(Color(0.95, 0.75, 0.25)).duplicate()
		(ring.material_override as StandardMaterial3D).metallic = 0.9
		(ring.material_override as StandardMaterial3D).roughness = 0.25
		ring.rotation = Vector3(0, 0, PI / 2.0)
		c.attach("Head", ring, Vector3(s * 0.072, 0.0, 0.005))


# --- Autotalli ja karburaattori ---------------------------------------------------

func garage(title: String, stats: String, done: Callable) -> void:
	_begin()
	Sfx.music_play(0.8, Sfx.MUSIC_CHORUS)
	await _fade_to(1.0, 0.5)
	_build_garage()
	_cam.current = true
	_cam.global_position = GARAGE_POS + Vector3(3.2, 1.9, 5.4)
	_cam.look_at(GARAGE_POS + Vector3(0.6, 0.9, 1.4), Vector3.UP)
	_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	_title.add_theme_font_size_override("font_size", 90)
	await _fade_to(0.0, 0.8)
	_title.text = title
	_sub.text = stats
	var t0 := _now_ms()
	while _now_ms() - t0 < 7500:
		var u := (_now_ms() - t0) / 7500.0
		_cam.global_position = GARAGE_POS + Vector3(lerpf(3.2, 2.2, u), lerpf(1.9, 1.5, u), lerpf(5.4, 4.3, u))
		_cam.look_at(GARAGE_POS + Vector3(0.6, 0.9, 1.4), Vector3.UP)
		await get_tree().process_frame
	await _end(done)
	_title.add_theme_font_size_override("font_size", 150)


# --- Viinibileet ja hatarat muistikuvat ------------------------------------------------

## Takaumat illasta: [kuvateksti, kameran paikka, katseen kohde (tallin koordinaateissa)]. Asetelmat _wine_pose.
const WINE_FLASHBACKS := [
	["...Pekka seisoi saavin päällä ja piti juhlapuheen kotiviinin kunniaksi...", Vector3(-0.6, 0.5, 1.6), Vector3(-2.6, 1.6, -0.4)],
	["...Sinikka ja sinä tanssitte tangoa radion tahtiin. Vai oliko se humppa?", Vector3(1.6, 1.2, 4.4), Vector3(0.0, 1.0, 2.6)],
	["...Arto halasi karburaattoria ja itki, että SLN-73 on hänen paras ystävänsä...", Vector3(2.2, 1.1, 3.6), Vector3(0.6, 0.6, 1.8)],
	["...joku lupasi, ettei viiniä tehdä enää IKINÄ.", Vector3(-1.2, 1.4, 1.2), Vector3(-2.6, 0.6, -0.4)],
]
var _party := {}


## Paapelin mökkibileet pihalla (center = maailman piste kuistin edessä, yaw = kuistilta pihalle): Santtu,
## Sinikka ja Korpi-Kalle, kokko ja viinisangot. Juhlakuva ja hatarat muistikuvat kuten viinibileissä.
const MOKKI_FLASHBACKS := [
	["...Santtu nosti PA-kaiuttimet kuistille ja soitti Eräitä Jormia koko Neittävälle...", Vector3(-3.0, 1.2, 3.5), Vector3(0, 1.2, -1.5)],
	["...Korpi-Kalle ja Sinikka tanssivat humppaa kokon ympäri...", Vector3(3.5, 1.4, 3.0), Vector3(0.8, 1.0, 1.5)],
	["...joku hyppäsi järveen vaatteet päällä. Taisit olla sinä.", Vector3(0, 2.2, 5.0), Vector3(0, 0.5, 14.0)],
	["...Santtu lupasi, ettei Paapelilla tehdä enää viiniä. Ikinä. Ehkä.", Vector3(-1.0, 1.5, 2.0), Vector3(-1.4, 1.3, -0.4)],
]


## porukka: myös Joni ja Esa (laavun porukka, rikos/porukka.gd): Joni tanssii Sandels kourassa, Esa seisoo ja katsoo tuleen.
## Pihan valosarja kahden kepin välissä: johto riippuu paraabelina, lamput neljässä värissä.
func _valosarja(g: Node3D, a: Vector3, b: Vector3) -> void:
	for p: Vector3 in [a, b]:
		B.tube(g, Vector3(p.x, -0.1, p.z), p + Vector3(0, 0.05, 0), 0.025, Color(0.42, 0.33, 0.24))
	var kohta := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, 0.45 * 4.0 * u * (1.0 - u), 0)
	const N := 15
	for i in N:
		B.tube(g, kohta.call(float(i) / N), kohta.call(float(i + 1) / N), 0.006, Color(0.06, 0.08, 0.06))
	for i in range(1, N):
		var v: Color = [Color(1.0, 0.72, 0.25), Color(1.0, 0.3, 0.22), Color(0.35, 0.85, 0.4), Color(0.35, 0.6, 1.0)][i % 4]
		var p: Vector3 = kohta.call(float(i) / N)
		B.mesh(g, B.cyl(0.014, 0.014, 0.035, 8), p - Vector3(0, 0.02, 0), Color(0.08, 0.08, 0.08))
		var l := B.mesh(g, B.sphere(0.034, 10), p - Vector3(0, 0.065, 0), v)
		l.scale.y = 1.25
		l.material_override = B.unshaded(v * 1.5)


func mokki_party(center: Vector3, yaw: float, stats: String, done: Callable, porukka := false) -> void:
	_begin()
	Sfx.music_play(0.8, Sfx.MUSIC_CHORUS)
	await _fade_to(1.0, 0.5)
	var g := Node3D.new()
	_props.add_child(g)
	g.global_position = center
	g.rotation.y = yaw
	var Mokki := load("res://scripts/mokki.gd")
	var Kalle := load("res://scripts/korpikeittaja.gd")
	# Kokko, pöytä ja sangot.
	B.nuotiokivet(g, Vector3(0.8, 0, 1.5), 0.6)
	var kokko := nuotio(g)
	kokko.position = Vector3(0.8, 0.0, 1.5)
	kokko.scale = Vector3.ONE * 1.35
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.0
	light.omni_range = 8.0
	light.position = Vector3(0.8, 0.8, 1.5)
	g.add_child(light)
	_valosarja(g, Vector3(-3.6, 2.5, -0.9), Vector3(3.4, 2.6, -0.9))
	B.mesh(g, B.boxm(Vector3(1.4, 0.06, 0.7)), Vector3(-2.0, 0.75, 0.6), Color(0.55, 0.4, 0.25))
	for k in 5:  # viinipullot pöydällä: kaksi ensimmäistä avattu
		var vp := Juomat.tee("viini:viini", {"auki": k < 2, "taso": 0.55 if k < 2 else 1.0})
		vp.transform = Juomat.pysty(Vector3(-2.5 + k * 0.22, 0.78, 0.6 + (k % 2) * 0.06), 0.5 + k * 0.2)
		g.add_child(vp)
	for k in 2:
		B.mesh(g, B.cyl(0.26, 0.22, 0.5, 14), Vector3(-2.9 + k * 0.6, 0.25, 1.4), Color(0.95, 0.95, 0.93))
	_party.clear()
	var cast := [["hero", Looks.player(), Vector3(-0.4, 0, 2.2), "Dance"], ["santtu", Mokki.SANTTU_LOOK, Vector3(-1.4, 0, -0.4), "Dance"],
		["sinikka", Looks.SINIKKA, Vector3(1.8, 0, 2.4), "Dance"], ["kalle", Kalle.KALLE, Vector3(2.2, 0, 1.2), "Dance"]]
	for c in cast:
		var ch := Looks.make(g, c[1])
		if c[0] == "hero":
			Looks.add_cap(ch)
		ch.position = c[2]
		ch.play(c[3], 0.0)
		_wine_glass(ch)
		_party[c[0]] = ch
	if porukka:
		for c: Array in [["joni", Looks.JONI, Vector3(0.45, 0, 0.0), "Dance"], ["esa", Looks.ESA, Vector3(-1.75, 0, 1.75), "Idle"]]:
			var ch := Looks.make(g, c[1])
			ch.position = c[2]
			ch.play(c[3], 0.0)
			_face(ch, Vector3(0.8, 0, 1.5))
			_party[c[0]] = ch
		var Leiri := load("res://scripts/laavu_porukka.gd")
		preload("res://scripts/ote.gd").hold(_party.joni, "_r", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
		preload("res://scripts/ote.gd").hold(_party.esa, "_r", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	_face(_party.hero, Vector3(0.8, 0, 1.5))
	_face(_party.santtu, Vector3(0.8, 0, 1.5))
	_face(_party.sinikka, _party.kalle.position)
	_face(_party.kalle, _party.sinikka.position)
	var tg := func(local: Vector3) -> Vector3: return g.to_global(local)
	_cam.current = true
	_title.add_theme_color_override("font_color", Color(0.85, 0.3, 0.55))
	_title.add_theme_font_size_override("font_size", 90)
	await _fade_to(0.0, 0.8)
	_otsikko_nosta()
	_title.text = "MÖKKIBILEET!"
	_sub.text = stats
	if test_pysayta.has("bileet"):
		_cam.global_position = tg.call(Vector3(3.5, 2.2, 5.8))
		_cam.look_at(tg.call(Vector3(0.2, 1.0, 1.2)), Vector3.UP)
		await _testikohta("bileet")
	var t0 := _now_ms()
	while _now_ms() - t0 < 6500:
		var u := (_now_ms() - t0) / 6500.0
		_cam.global_position = tg.call(Vector3(lerpf(4.5, 2.5, u), lerpf(2.6, 1.9, u), lerpf(6.5, 5.2, u)))
		_cam.look_at(tg.call(Vector3(0.2, 1.0, 1.2)), Vector3.UP)
		await get_tree().process_frame
	_title.text = ""
	_sub.text = ""
	await _fade_to(1.0, 0.8)
	env.adjustment_saturation = 0.25
	for i in MOKKI_FLASHBACKS.size():
		var fb: Array = MOKKI_FLASHBACKS[i]
		match i:
			0:
				_party.santtu.play("Dance", 0.0)
			1:
				_party.sinikka.position = Vector3(0.0, 0, 2.4)
				_party.kalle.position = Vector3(0.6, 0, 2.6)
				_face(_party.sinikka, _party.kalle.position)
				_face(_party.kalle, _party.sinikka.position)
			2:
				for k: String in _party:
					_party[k].visible = false
			3:
				_party.santtu.visible = true
				_party.santtu.play("Idle_Talking", 0.0)
				_face(_party.santtu, Vector3(-1.0, 0, 2.0))
		await _fade_to(0.15, 0.35)
		_sub.text = fb[0]
		var t1 := _now_ms()
		while _now_ms() - t1 < 2600:
			var w := (_now_ms() - t1) / 1000.0
			_cam.global_position = tg.call((fb[1] as Vector3) + Vector3(sin(w * 1.3) * 0.15, sin(w * 0.9) * 0.08, 0))
			_cam.look_at(tg.call(fb[2]), Vector3.UP)
			_cam.rotate_object_local(Vector3.FORWARD, 0.18 * sin(w * 0.7 + i))
			_fade.color.a = 0.15 + 0.25 * absf(sin(w * 2.1 + i))
			await get_tree().process_frame
		await _fade_to(1.0, 0.4)
	_sub.text = "...ja sitten kaikki pimeni."
	await _wait(1.6)
	_sub.text = ""
	await _end(done)
	_title.add_theme_font_size_override("font_size", 150)


## Takauman asetelma: hahmot ja asennot (i = WINE_FLASHBACKS-indeksi).
func _wine_pose(i: int) -> void:
	var pekka: Node3D = _party.get("pekka")
	var arto: Node3D = _party.get("arto")
	var sinikka: Node3D = _party.get("sinikka")
	var hero: Node3D = _party.get("hero")
	match i:
		0:
			pekka.position = Vector3(-2.6, 0.72, -0.4)
			_face(pekka, Vector3(0, 0, 2.0))
			pekka.play("Idle_Talking", 0.0)
		1:
			hero.position = Vector3(-0.25, 0, 2.6)
			sinikka.position = Vector3(0.3, 0, 2.6)
			_face(hero, sinikka.position)
			_face(sinikka, hero.position)
			hero.play("Dance", 0.0)
			sinikka.play("Dance", 0.0)
		2:
			arto.position = Vector3(0.6, 0, 1.9)
			_face(arto, Vector3(0.6, 0, 0.5))
			arto.play("Fixing_Kneeling", 0.0)
		3:
			for ch in [pekka, arto, sinikka, hero]:
				ch.visible = false


## Hahmo katsomaan kohti pistettä (tallin koordinaateissa).
func _face(ch: Node3D, at: Vector3) -> void:
	var d := at - ch.position
	ch.rotation.y = atan2(-d.x, -d.z)  # malli katsoo -Z:aan


## Viinilasi hahmon oikeaan käteen: ote maljan ympäri, jalka jää pikkurillin alle.
func _wine_glass(ch: Node3D) -> void:
	Ote.hold(ch, "_r", Juomalasit.tee("viinilasi", {"juoma": "punaviini"}), 0.0385, Vector3(0, 0.112, 0), {"pysty": 1.0})


func _build_garage(party := false) -> void:
	var g := Node3D.new()
	g.position = GARAGE_POS
	_props.add_child(g)
	var conc := Color(0.55, 0.55, 0.53)
	B.box(g, Vector3(7, 0.1, 8), Vector3(0, -0.05, 0), conc, false)
	for x in [-3.5, 3.5]:
		B.box(g, Vector3(0.2, 3, 8), Vector3(x, 1.5, 0), Color(0.82, 0.72, 0.52), false)
	B.box(g, Vector3(7, 3, 0.2), Vector3(0, 1.5, -4), Color(0.82, 0.72, 0.52), false)
	B.box(g, Vector3(7.2, 0.15, 8.2), Vector3(0, 3.05, 0), Color(0.3, 0.3, 0.3), false)
	# Työpöytä, työkalutaulu, rasvatahra.
	B.box(g, Vector3(2.4, 0.9, 0.7), Vector3(-2.1, 0.45, -3.4), Color(0.45, 0.3, 0.18), false)
	B.box(g, Vector3(2.2, 1.2, 0.05), Vector3(-2.1, 1.8, -3.88), Color(0.7, 0.6, 0.45), false)
	for i in 7:
		B.box(g, Vector3(0.05, 0.35, 0.03), Vector3(-3.0 + i * 0.3, 1.9, -3.84), Color(0.3, 0.3, 0.32), false)
	B.box(g, Vector3(0.5, 0.25, 0.3), Vector3(-1.6, 1.02, -3.4), Color(0.75, 0.1, 0.08), false)
	B.mesh(g, B.cyl(0.9, 0.9, 0.01, 18), Vector3(0.3, 0.005, -1.8), Color(0.12, 0.11, 0.1))
	# Vanha auto konepelti auki.
	var car := Node3D.new()
	car.position = Vector3(0.6, 0, -0.6)
	car.rotation.y = PI  # keula ovelle päin
	g.add_child(car)
	Vehicles.horizon(car, Color(0.55, 0.12, 0.1), "SLN-73", null, true)  # keskeneräinen projekti: konepelti auki, ovi irti
	if party:
		_build_wine_party(g)
	else:
		# Sankari kumarassa moottorin kimpussa, kalja kädessä.
		var hero := Looks.make(g, Looks.player())
		Looks.add_cap(hero)
		hero.position = Vector3(0.9, 0, 2.2)
		hero.play("Fixing_Kneeling", 0.0)
		hero.set_override("spine_01", Vector3.RIGHT, -0.35)
		Ote.hold(hero, "_l", sauna_can(), 0.033, Juomat.ote("tolkki"), {"pysty": 1.0})  # sylinteriote, tölkki pystyssä
	# Kuutonen työpöydällä ja lamppu katossa.
	Juomat.rivi(g, "tolkki:kontio", range(5).map(func(i: int) -> Transform3D:
		return Juomat.pysty(Vector3(-2.8 + i * 0.09, 0.9, -3.3 + (i % 2) * 0.03), 0.3 * (i - 2))), {"seg": 28})
	var bulb := OmniLight3D.new()
	bulb.position = Vector3(0, 2.8, -0.5)
	bulb.light_color = Color(1.0, 0.85, 0.6)
	bulb.light_energy = 2.2
	bulb.omni_range = 9.0
	bulb.shadow_enabled = true
	g.add_child(bulb)
	B.mesh(g, B.sphere(0.08, 8), Vector3(0, 2.8, -0.5), Color(1, 0.95, 0.8))
	B.guide(g, "Radio: Iskelmä", Vector3(-2.8, 1.25, -3.3), 30, Color(1, 1, 0.8), true)


## Viinibileiden väki: sankari ja Sinikka tanssivat, Pekka ja Arto maistelevat saavin vieressä, viinilasit käsissä.
func _build_wine_party(g: Node3D) -> void:
	var wood := Color(0.52, 0.34, 0.18)
	B.mesh(g, B.cyl(0.36, 0.31, 0.65, 18), Vector3(-2.6, 0.33, -0.4), wood)  # viinisaavi
	B.mesh(g, B.cyl(0.33, 0.33, 0.02, 18), Vector3(-2.6, 0.62, -0.4), Color(0.45, 0.05, 0.2))
	for k in 6:  # tyhjiä kotiviinipulloja lattialla
		var bt := Juomat.tee("viini:kotiviini", {"auki": true, "taso": 0.0})
		bt.transform = Juomat.maassa("viini", Vector3(-2.05 + k * 0.2, 0, -1.6 + (k % 2) * 0.12), PI / 2.0 + [0.2, -0.25, 0.1, 0.35, -0.15, 0.05][k], [1.4, 0.7, 2.2, 1.2, 1.9, 0.9][k])
		g.add_child(bt)
	var cast := [["hero", Looks.player(), Vector3(-0.3, 0, 2.6), "Dance"], ["sinikka", Looks.SINIKKA, Vector3(0.5, 0, 2.9), "Dance"],
		["pekka", Looks.PEKKA, Vector3(-1.9, 0, 0.9), "Idle_Talking"], ["arto", Looks.ARTO, Vector3(-1.3, 0, 1.7), "Idle_Talking"]]
	_party.clear()
	for c in cast:
		var ch := Looks.make(g, c[1])
		if c[0] == "hero":
			Looks.add_cap(ch)
		ch.position = c[2]
		ch.play(c[3], 0.0)
		_wine_glass(ch)
		_party[c[0]] = ch
	_face(_party.hero, _party.sinikka.position)
	_face(_party.sinikka, _party.hero.position)
	_face(_party.pekka, _party.arto.position)
	_face(_party.arto, _party.pekka.position)


## Luun kierto hahmon avaruudessa: kääntö (yaw, ympäri pystyakselin), kallistus (roll, z-akselin ympäri) ja nyökkäys
## (pitch, x-akselin ympäri; positiivinen = taakse).
func _bone_turn(ch: Node3D, bone: String, yaw: float, roll: float, pitch: float) -> void:
	var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3(0, 0, 1), roll) * Quaternion(Vector3(1, 0, 0), pitch)
	if q.get_angle() < 0.0005:
		ch.set_override(bone, Vector3.UP, 0.0)
	else:
		ch.set_override(bone, q.get_axis(), q.get_angle())


# --- Legendaariset hetket: maatila -------------------------------------------------------------------------------

## Kaisuan / Altaan sato (kaisua.gd legend_scene "sato", main.gd _farm_legend): kuivurin pihalla isäntä ottaa
## elevaattorin näyteluukusta kourallisen ohraa, nostaa sen nenälle ja haistaa, ja jyvät valuvat sormien välistä.
## Nyökkäys, sitten isäntä kääntyy pelaajaan (lines[1]) ja kamera nousee kuivurin ylle kertosäkeen soidessa.
## dryer = kuivurin juuri (kaisua_koneet.gd kuivuri: elevaattori x = 3,6, z = -1,2, ovi -Z-seinässä).
## Hahmot ovat kopioita (oikea isäntä ja pelaaja piilossa hide_nodesissa).
## ground: maailman piste -> sama piste tilan maan pinnalla (kaisua.gd _ground_g): hahmot seisovat maastolla, joka
## ei kuivurin ympärillä ole tasainen (Kaisua mökin rinteessä).
func maatila_sato(dryer: Node3D, ground: Callable, isanta_look: Dictionary, speaker: String, lines: Array, title: String, sub: String,
		done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var g := Node3D.new()
	_props.add_child(g)
	g.global_transform = dryer.global_transform
	var tg := func(local: Vector3) -> Vector3: return g.to_global(local)
	var on_ground := func(local: Vector3) -> Vector3: return g.to_local(ground.call(g.to_global(local)))
	# Näyteluukku elevaattorin juuressa (luukku auki, kouru ulos).
	var steel := Color(0.62, 0.62, 0.64)
	B.mesh(g, B.boxm(Vector3(0.36, 0.3, 0.12)), Vector3(3.6, 1.05, -1.42), steel)
	B.mesh(g, B.boxm(Vector3(0.3, 0.03, 0.22)), Vector3(3.6, 0.92, -1.56), steel.darkened(0.2))
	var flap := B.mesh(g, B.boxm(Vector3(0.32, 0.26, 0.02)), Vector3(3.6, 1.22, -1.52), steel.lightened(0.1))
	flap.rotation_degrees.x = -70.0
	var isa := Looks.make(g, isanta_look)
	isa.position = on_ground.call(Vector3(3.62, 0, -2.12))
	_face(isa, Vector3(3.62, 0, -1.2))
	isa.play("Idle", 0.0)
	var hero := Looks.make(g, Looks.player())
	Looks.add_cap(hero)
	hero.position = on_ground.call(Vector3(4.75, 0, -3.45))  # suppilon ritilän (z > -2,4) ulkopuolella
	_face(hero, isa.position)
	hero.play("Idle", 0.0)
	# Kourallinen ohraa kämmenellä: pieniä pitkulaisia jyviä keossa.
	var handful := Node3D.new()
	var grain_col := Color(0.86, 0.72, 0.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 34:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.035
		var gm := B.mesh(handful, B.capsule(0.0035, 0.011), Vector3(cos(a) * r, 0.006 + (0.035 - r) * 0.5, sin(a) * r),
			grain_col.lerp(Color(0.7, 0.55, 0.3), rng.randf() * 0.5))
		gm.rotation = Vector3(rng.randf() * PI, rng.randf() * PI, rng.randf() * PI)
	handful.visible = false
	isa.attach("hand_r", handful, Vector3(0, -0.035, 0.04))
	# Jyvät valuvat sormien välistä.
	var trickle := CPUParticles3D.new()
	trickle.emitting = false
	trickle.amount = 70
	trickle.lifetime = 0.7
	trickle.local_coords = false
	trickle.direction = Vector3.DOWN
	trickle.spread = 25.0
	trickle.initial_velocity_min = 0.1
	trickle.initial_velocity_max = 0.4
	trickle.gravity = Vector3(0, -9.0, 0)
	var tq := BoxMesh.new()
	tq.size = Vector3(0.005, 0.009, 0.005)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = grain_col
	tq.material = tm
	trickle.mesh = tq
	isa.attach("hand_r", trickle, Vector3(0, -0.05, 0.04))
	# Kuivuri käy: humina ja pöly elevaattorin päästä.
	var hum := Sfx.loop_on(g, "kone_puinti", -16.0)
	if hum != null:
		hum.pitch_scale = 0.55
	var dust := CPUParticles3D.new()
	dust.position = Vector3(3.6, 9.6, -1.2)
	dust.amount = 30
	dust.lifetime = 3.0
	dust.direction = Vector3(0.3, 1, 0)
	dust.spread = 30.0
	dust.initial_velocity_min = 0.3
	dust.initial_velocity_max = 0.8
	dust.gravity = Vector3(0.4, 0.1, 0)
	dust.angle_min = -180.0
	dust.angle_max = 180.0
	dust.scale_amount_min = 1.4
	dust.scale_amount_max = 2.6
	var pkasvu := Curve.new()
	pkasvu.add_point(Vector2(0.0, 0.3))
	pkasvu.add_point(Vector2(1.0, 1.0))
	dust.scale_amount_curve = pkasvu
	var phaipyy := Gradient.new()
	phaipyy.set_color(0, Color(1, 1, 1, 0.0))
	phaipyy.set_color(1, Color(1, 1, 1, 0.0))
	phaipyy.add_point(0.15, Color.WHITE)
	dust.color_ramp = phaipyy
	dust.preprocess = dust.lifetime
	var dq := QuadMesh.new()
	dq.size = Vector2(0.5, 0.5)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.85, 0.78, 0.6, 0.5)
	dm.albedo_texture = preload("res://scripts/tupru.gd").tekstuuri()
	dm.vertex_color_use_as_albedo = true
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.billboard_keep_scale = true
	dq.material = dm
	dust.mesh = dq
	g.add_child(dust)
	var bubble := B.bubble(_props, Vector3.ZERO, Color.WHITE, 1.0, false)
	bubble.no_depth_test = true
	_cam.current = true
	_cam.fov = 50.0
	_fade_to(0.0, 0.8)
	# 1. Yleiskuva: isäntä kurottaa näyteluukulle.
	var t0 := _now_ms()
	var reached := false
	while _now_ms() - t0 < 4200:
		var u := (_now_ms() - t0) / 4200.0
		# Sivulta päädyn edestä: isäntä profiilissa elevaattorin luukulla, pelaaja etualalla oikealla.
		_cam.global_position = tg.call(Vector3(lerpf(8.6, 7.4, u), lerpf(2.2, 1.9, u), lerpf(-6.0, -5.0, u)))
		_cam.look_at(tg.call(Vector3(3.9, 1.25, -1.9)), Vector3.UP)
		if not reached and _now_ms() - t0 > 1200:
			reached = true
			isa.play("Interact", 0.15)
			Sfx.play_on(isa, "rattle", -12.0, 1.4)
		if reached and not handful.visible and _now_ms() - t0 > 1200 + isa.anim_length("Interact") * 550.0:
			handful.visible = true
		await get_tree().process_frame
	handful.visible = true
	# 2. Lähikuva: isäntä kääntyy luukulta, koura nenälle, haistaa ja hieroo; jyvät valuvat.
	isa.play("Idle", 0.3)
	_face(isa, hero.position)
	var head0: Vector3 = isa.bone_position("Head")
	var t1 := _now_ms()
	var spoke := false
	var haistelu := 1000.0 * maxf(5.6, 2.6 + _puhekesto(3.0, speaker, lines[0]))
	while _now_ms() - t1 < haistelu:
		var s := (_now_ms() - t1) / 1000.0
		var up := clampf(s / 0.9, 0.0, 1.0)
		up = up * up * (3.0 - 2.0 * up)
		var low := Vector3(0.12, 1.0, -0.28)
		# Kohde on kämmen: haistaessa koura nenän edessä kämmen kasvoihin päin, puhuessa rinnan edessä kämmen ylöspäin (ennen
		# nyrkki meni parran läpi vasemmalle olalle). Ranne lasketaan kämmenestä sormien suunnan mukaan.
		var alas := smoothstep(2.2, 2.9, s)
		var sormet := Vector3(-0.85, 0.4, -0.15).lerp(Vector3(-0.35, 0.05, -0.93), alas).normalized()
		var kohti := Vector3(0.1, 0.1, 1.0).lerp(Vector3.UP, alas).normalized()
		var koura := (head0 + Vector3(0.02, -0.035, -0.23)).lerp(head0 + Vector3(0.08, -0.27, -0.42), alas)
		var tgt := low.lerp(koura - sormet * 0.09, up) + Vector3(sin(s * 7.0) * 0.008 * alas, sin(s * 7.0) * 0.006 * up, 0)
		isa.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tgt, tgt + Vector3(0.3, -0.6, 0.15))  # kyynärpää alas: ei silmien edessä
		isa.set_ik_orient("arm_r", Pose.palm_basis(isa, "_r", sormet, kohti), up)
		# Luun kiinnitys ei seuraa IK:ta: jyvät kämmenelle luiden paikoista.
		var kammen: Vector3 = isa.bone_position("hand_r").lerp(isa.bone_position("middle_01_r"), 0.85) + kohti * 0.03
		handful.global_transform = Transform3D(isa.global_basis.orthonormalized() * Basis(Quaternion(Vector3.UP, kohti)), isa.to_global(kammen))  # keko kämmenen päällä
		trickle.global_position = isa.to_global(kammen + Vector3(-0.045, -0.02, 0.0) * alas)
		# Pää painuu kouraan haistamaan, sitten nyökkäys.
		var nod := 0.0
		if s > 1.0 and s < 2.4:
			nod = 0.22
		elif s > 3.6:
			nod = 0.18 * absf(sin((s - 3.6) * 5.0)) * clampf(5.6 - s, 0.0, 1.0)
		_bone_turn(isa, "Head", 0.0, 0.0, nod)
		if s > 2.8 and not trickle.emitting:
			trickle.emitting = true
		if s > 2.6 and not spoke:
			spoke = true
			bubble.position = isa.to_global(head0 + Vector3(0.6, 0.12, 0))  # lähikuvassa pään vierellä, ei ruudun yli
			bubble.text = "%s: %s" % [speaker, lines[0]]
		var cp := isa.to_global(head0 + Vector3(-0.62, -0.04, -1.12))  # edestä vasemmalta: kasvot vapaana, oikea käsi takana
		_cam.global_position = cp
		_cam.look_at(isa.to_global(head0 + Vector3(0.05, -0.12, -0.14)), Vector3.UP)
		await get_tree().process_frame
	trickle.emitting = false
	handful.visible = false
	isa.clear_ik()
	isa.clear_overrides()
	# 3. Kaksoiskuva: isäntä kääntyy pelaajaan, kertosäe alkaa.
	Sfx.music_play(1.2, Sfx.MUSIC_CHORUS)
	_face(isa, hero.position)
	isa.play("Idle_Talking", 0.3)
	bubble.position = isa.to_global(Vector3(0, 2.0, 0))
	bubble.text = "%s: %s" % [speaker, lines[1]]
	var t2 := _now_ms()
	var second := false
	var vaihto := _puhekesto(3.4, speaker, lines[1])
	var kaksoiskuva := vaihto + (_puhekesto(3.6, speaker, lines[2]) if lines.size() > 2 else 0.0)
	while _now_ms() - t2 < kaksoiskuva * 1000.0:
		var s := (_now_ms() - t2) / 1000.0
		if not second and s > vaihto and lines.size() > 2:
			second = true
			bubble.text = "%s: %s" % [speaker, lines[2]]
		var mid: Vector3 = (isa.position + hero.position) * 0.5
		# Väljä kaksoiskuva: päät kuvan keskivaiheilla, kupla mahtuu niiden yläpuolelle.
		_cam.global_position = tg.call(mid + Vector3(lerpf(-1.2, -0.9, s / kaksoiskuva), 1.55, lerpf(-4.6, -4.2, s / kaksoiskuva)))
		_cam.look_at(tg.call(mid + Vector3(0, 1.75, 0)), Vector3.UP)
		_bone_turn(hero, "Head", 0.0, 0.0, 0.16 * absf(sin(maxf(s - 4.6, 0.0) * 4.0)) if s > 4.6 and s < 6.2 else 0.0)
		await get_tree().process_frame
	bubble.text = ""
	hero.clear_overrides()
	isa.play("Idle", 0.4)
	# 4. Kamera nousee kuivurin ja pellon ylle: hetken nimi ja tarina.
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	_title.add_theme_font_size_override("font_size", 78)
	var t3 := _now_ms()
	var named := false
	while _now_ms() - t3 < 7500:
		var u := (_now_ms() - t3) / 7500.0
		u = u * u * (3.0 - 2.0 * u)
		_cam.global_position = tg.call(Vector3(lerpf(8.0, 16.0, u), lerpf(2.0, 13.0, u), lerpf(-6.0, -20.0, u)))
		_cam.look_at(tg.call(Vector3(2.0, lerpf(1.4, 2.5, u), -1.0)), Vector3.UP)
		if not named and _now_ms() - t3 > 2600:
			named = true
			_title.text = title
			_sub.text = sub
		await get_tree().process_frame
	if hum != null:
		hum.queue_free()
	_title.text = ""
	_sub.text = ""
	await _end(done)
	_title.add_theme_font_size_override("font_size", 150)


## Maatilan kohtausten yhteinen lavastus: juurisolmu maailman pisteessä, -Z = fwd (vaakasuora). Palauttaa
## {"g", "tg" (paikallinen -> maailma), "on_ground" (paikallinen -> paikallinen maan pinnalla), "bubble"}.
func _farm_stage(at: Vector3, fwd: Vector3, ground: Callable) -> Dictionary:
	var g := Node3D.new()
	_props.add_child(g)
	var f := Vector3(fwd.x, 0, fwd.z).normalized()
	g.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), ground.call(at))
	var tg := func(local: Vector3) -> Vector3: return g.to_global(local)
	var on_ground := func(local: Vector3) -> Vector3: return g.to_local(ground.call(g.to_global(local)))
	var bubble := B.bubble(_props, Vector3.ZERO, Color.WHITE, 1.0, false)
	bubble.no_depth_test = true
	return {"g": g, "tg": tg, "on_ground": on_ground, "bubble": bubble}


## Hahmo kohtaukseen maan pinnalle, katse kohteeseen (paikallinen).
func _farm_person(st: Dictionary, look: Dictionary, local: Vector3, face_to: Vector3, cap := false) -> Node3D:
	var ch := Looks.make(st.g, look)
	if cap:
		Looks.add_cap(ch)
	ch.position = st.on_ground.call(local)
	_face(ch, face_to)
	ch.play("Idle", 0.0)
	return ch


func _farm_say(st: Dictionary, ch: Node3D, who: String, line: String, up := 2.0) -> void:
	var b: Label3D = st.bubble
	b.position = ch.to_global(Vector3(0, up, 0))
	b.text = "%s: %s" % [who, line] if line != "" else ""


## Kameran ajo paikallisesta pisteestä toiseen sec sekunnissa; kutsuu tick(s) joka ruutu (s = kulunut aika).
func _farm_move(st: Dictionary, from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, sec: float,
		tick: Callable = Callable()) -> void:
	var t0 := _now_ms()
	while true:
		var s := (_now_ms() - t0) / 1000.0
		var u := clampf(s / sec, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		_cam.global_position = st.tg.call(from.lerp(to, e))
		_cam.look_at(st.tg.call(look_from.lerp(look_to, e)), Vector3.UP)
		if tick.is_valid():
			tick.call(s)
		if u >= 1.0:
			break
		await get_tree().process_frame


## Katsepiste (paikallinen) nostettuna niin, että annetut pisteet (päälaet) jäävät kuvaan mustan palkin alle: kallistus
## lasketaan pystykulmista (palkit 11 % ruudun korkeudesta kummassakin reunassa ja 3 % ilmaa). Piste voi olla myös
## [piste, osuus]: pisteen yläpuolelle varataan osuus ruudun korkeudesta (ylöspäin kasvava puhekupla, _kupla_osuus).
func _farm_fit(cam_pos: Vector3, look: Vector3, tops: Array) -> Vector3:
	var th := tan(deg_to_rad(_cam.fov) * 0.5)
	var d := look - cam_pos
	var hd := Vector2(d.x, d.z).length()
	var pitch := atan2(d.y, hd)
	for t in tops:
		var p: Vector3 = t[0] if t is Array else t
		var varaus: float = t[1] if t is Array else 0.0
		var e := p - cam_pos
		# Kuvassa kulmassa a akselin yläpuolella oleva piste on korkeudella 0,5 - tan(a) / (2 tan(fov/2)) ruudusta.
		var half := atan((0.5 - 0.11 - 0.03 - varaus) * 2.0 * th)
		pitch = maxf(pitch, atan2(e.y, Vector2(e.x, e.z).length()) - half)
	return cam_pos + Vector3(d.x, tan(pitch) * hd, d.z)


## Puhekuplan (build.gd bubble: kiinteä koko, 520 px leveä, kasvaa ylöspäin) korkeus ruudun osuutena, arvio: noin 22
## merkkiä riville ja rivi 7,2 % ruudun korkeudesta (mitattu 720p-kuvasta).
func _kupla_osuus(text: String) -> float:
	return ceilf(text.length() / 22.0) * 0.072 + 0.01


## Otsikko ylös, ettei se peitä kasvoja; keskella = kuva on sommiteltu keskiotsikolle (kasvot sen yläpuolella) tai tekstikortti.
func _farm_title(title: String, sub: String, keskella := false) -> void:
	if keskella:
		_otsikko_y = 0.36
		_layout_titles()
	elif not _otsikko_ylos:
		_otsikko_nosta()
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	_title.add_theme_font_size_override("font_size", 78)
	_title.text = title
	_sub.text = sub


func _soft_particles(col: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = gt
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.0))
	ramp.add_point(0.2, Color(1, 1, 1, 0.8))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	return p


## Tynnyrisaunan tarvikkeet laavulle (#164, tynnyrisauna.gd): Kaisuan isäntä tulee traktorilla ja peräkärryllä mökin
## pihaan, tervatynnyri, laudat ja vanteet ovat kärryssä (lastaus), sitten traktori on Keskimmäisen laavulla rikkinäisen
## tynnyrisaunan vieressä, ja tavarat puretaan rantaan (unload: pelin oma tarvikekasa näkyviin). Santtu katsoo pihassa.
## piha = mökin pihan piste (maan tasolla) ja fwd = traktorin keula (vaaka); sauna = tynnyrisaunan kehys (mokki.gd
## barrel_frame: +Z ovelle ja järvelle, laavu -X-puolella, tarvikekasa +X-kyljessä). ground_m ja ground_l: maailman piste
## -> sama piste maan pinnalla (mökki, järviseutu). cast: isanta_look, isanta_name, santtu_look.
## Testikohdat (test_pysayta): "lastaus", "laavu", "purku".
func tynnyri_kuljetus(piha: Vector3, fwd: Vector3, ground_m: Callable, sauna: Transform3D, ground_l: Callable, cast: Dictionary,
		lines: Array, unload: Callable, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 50.0
	var who: String = cast.get("isanta_name", "Isäntä")
	# 1) Mökin pihassa: traktori keula tielle päin, kärryn perä pihaan; isäntä kärryn kyljellä kameran
	# puolella, pelaaja ja Santtu perässä.
	var st := _farm_stage(piha, fwd, ground_m)
	_tynnyri_rig(st)
	var isa := _farm_person(st, cast.isanta_look, Vector3(1.75, 0, 3.2), Vector3(3.4, 0, 9.0))
	_farm_person(st, Looks.player(), Vector3(0.7, 0, 8.3), Vector3(0, 0, 6.0), true)
	if not (cast.get("santtu_look", {}) as Dictionary).is_empty():
		_farm_person(st, cast.santtu_look, Vector3(2.3, 0, 8.7), Vector3(1.0, 1, 5.0))
	var hum := Sfx.loop_on(st.g, "traktori", -12.0)
	if hum != null:
		hum.pitch_scale = 0.62  # tyhjäkäynti
	_fade_to(0.0, 0.8)
	_farm_say(st, isa, who, lines[0][1])
	var t1 := _puhekesto(3.2, who, lines[0][1])
	await _farm_move(st, Vector3(6.4, 4.4, 11.6), Vector3(5.4, 3.9, 10.2), Vector3(0, 1.0, 5.2), Vector3(0, 1.0, 5.0),
		t1 + _puhekesto(3.5, who, lines[1][1]),
		func(sec: float) -> void:
			if sec > t1 and st.bubble.text.ends_with(lines[0][1]):
				_farm_say(st, isa, who, lines[1][1]))
	await _testikohta("lastaus")
	_farm_say(st, isa, who, "")
	await _fade_to(1.0, 0.6)
	st.g.queue_free()
	st.bubble.queue_free()
	# 2) Laavulla: traktori saunan +X-puolella keula pois rannasta, kärryn perä kasan kohdalla.
	var at := sauna.origin
	var lake := sauna.basis.z
	var side := sauna.basis.x
	var st2 := _farm_stage(at + side * 4.4 - lake * 7.6, -lake, ground_l)  # -Z = keula pois järveltä
	var rig2 := _tynnyri_rig(st2)
	var to_l := func(p_sauna: Vector3) -> Vector3: return st2.g.to_local(sauna * p_sauna)
	var isa2 := _farm_person(st2, cast.isanta_look, to_l.call(Vector3(4.0, 0, 2.3)), to_l.call(Vector3(0, 1.5, 0)))
	var hero2 := _farm_person(st2, Looks.player(), to_l.call(Vector3(1.4, 0, 3.7)), to_l.call(Vector3(0, 1.5, 0)), true)
	var hum2 := Sfx.loop_on(st2.g, "traktori", -14.0)
	if hum2 != null:
		hum2.pitch_scale = 0.62
	_farm_say(st2, isa2, who, lines[2][1])
	await get_tree().process_frame  # kuplan teksti rivitetty (koko rajausta varten), ruutu vielä musta
	# Kamera laskemalla puiden väliin (V-236): rungot eivät peitä hahmoja eivätkä saunaa eikä etualalla ole runkoa.
	var puut: PackedVector4Array = (cast.puut as Callable).call(sauna.origin, 24.0) if cast.has("puut") else PackedVector4Array()
	# Kohteet: hahmojen päät ja jalat, sauna, kärry (traktorin kehys 4,4 m sivulla ja 7,6 m rannasta, kärry rantaa kohti)
	# ja isännän puhekupla kokonaan mustan palkin alapuolella.
	var kohteet := [Vector3(4.0, 1.6, 2.3), Vector3(4.0, 0.3, 2.3), Vector3(1.4, 1.6, 3.7), Vector3(1.4, 0.3, 3.7), Vector3(0, 1.2, 0),
		Vector3(4.4, 1.0, -2.8)]
	var ka := _laavu_kamera("laavu", sauna, puut, ground_l, Vector3(0.6, 1.3, -0.2), kohteet, Vector3(8.6, 2.9, 7.8), 7.0, 12.5,
		st2.bubble, 0.9)
	_fade_to(0.0, 0.8)
	var ca_s: Vector3 = ka.cam
	var la0: Vector3 = ka.look
	var cam_a: Vector3 = to_l.call(ca_s)
	var cam_b: Vector3 = to_l.call(la0 + (ca_s - la0) * 0.9)
	var look_a: Vector3 = to_l.call(la0)
	var look_b: Vector3 = look_a  # lähennys suoraan katsepistettä kohti (rajaus tarkistettu alusta ja lopusta)
	await _farm_move(st2, cam_a, cam_b, look_a, look_b, _puhekesto(5.0, who, lines[2][1]))
	await _testikohta("laavu")
	# Purku: kuorma pois kärrystä, pelin oma kasa rantaan.
	await _fade_to(1.0, 0.4)
	(rig2.load as Node3D).visible = false
	unload.call()
	_face(hero2, to_l.call(Vector3(2.6, 0, 0.9)))
	isa2.position = st2.on_ground.call(to_l.call(Vector3(4.3, 0, 2.6)))
	_face(isa2, hero2.position)
	_farm_say(st2, isa2, who, lines[3][1])
	await get_tree().process_frame
	var pk := [Vector3(4.3, 1.6, 2.6), Vector3(4.3, 0.3, 2.6), Vector3(1.4, 1.6, 3.7), Vector3(1.4, 0.3, 3.7), Vector3(2.2, 0.7, 0.9)]
	var la_s := Vector3(2.2, 0.7, 0.9)
	var kp := _laavu_kamera("purku", sauna, puut, ground_l, la_s, pk, la_s + Vector3(ca_s.x - la_s.x, 0, ca_s.z - la_s.z).normalized() * 6.0
		+ Vector3(0, 1.3, 0), 5.0, 8.0, st2.bubble)
	_fade_to(0.0, 0.4)
	await _farm_move(st2, cam_b, to_l.call(kp.cam), look_b, to_l.call(kp.look), _puhekesto(5.5, who, lines[3][1]))
	await _testikohta("purku")
	_farm_say(st2, isa2, who, "")
	_farm_title("TYNNYRISAUNA", "Tarvikkeet laavulla. Korjaus odottaa.")
	_band.visible = true
	await _wait(2.5)
	await _end(done)


## Laavun kohtauksen kamera saunan kehyksessä (V-236): kiertää haluttua paikkaa (prefer) katsepisteen ympäri (kulma ±90°
## 5° välein, etäisyys d_min..d_max, korkeus -0,4..+1,2 m) ja nostaa tarvittaessa katsepistettä (0..1,5 m, jolloin
## hahmot laskevat ruudulla ja puhekupla mahtuu niiden ylle). Valitsee ensimmäisen paikan, jossa (1) puu ei peitä
## kohteita eikä ole etualalla (_laavu_vapaa), (2) kiinteä esine (kärry, traktori, sauna) ei ole hahmojen edessä
## (fysiikkasäteet, kohteet 0..3 = hahmojen pää ja jalat) ja (3) ajon alussa ja lopussa (lahenna: loppupaikka
## katsepisteen ja alun välissä) kohteet ovat ruudulla mustien palkkien välissä ja kuplan yläreuna palkin alla.
## Palauttaa {"cam", "look"} saunan kehyksessä; tulos testille myös tynnyri_kamera[nimi].
var tynnyri_kamera := {}


func _laavu_kamera(nimi: String, sauna: Transform3D, puut: PackedVector4Array, ground: Callable, look_s: Vector3, kohteet: Array,
		prefer: Vector3, d_min: float, d_max: float, kupla: Label3D = null, lahenna := 1.0) -> Dictionary:
	var kg: Array = kohteet.map(func(k: Vector3) -> Vector3: return sauna * k)
	var vs := get_viewport().get_visible_rect().size
	var tan_v := tan(deg_to_rad(_cam.fov) * 0.5)
	var hfov := atan(tan_v * vs.x / vs.y)
	var rel := Vector2(prefer.x - look_s.x, prefer.z - look_s.z)
	var a0 := rel.angle()
	var d0 := clampf(rel.length(), d_min, d_max)
	# Kuplan korkeus ruudun korkeudesta (fixed_size: vakio, alareuna ankkurissa): rivitetty teksti fontista
	# (Label3D:n AABB on billboardin kuutio), ääriviiva ja 8 % vara.
	var kupla_f := 0.0
	if kupla != null and kupla.text != "":
		var fnt: Font = kupla.font if kupla.font != null else ThemeDB.fallback_font
		var ts := fnt.get_multiline_string_size(kupla.text, HORIZONTAL_ALIGNMENT_CENTER, kupla.width, kupla.font_size)
		kupla_f = (ts.y + kupla.outline_size) * kupla.pixel_size * 1.08 * 0.5 / tan_v
	var keep := _cam.global_transform
	var tulos := {"cam": prefer, "look": look_s}
	var ok := false
	var syy := {}
	for ly: float in [0.0, 0.5, 1.0, 1.5]:
		var l_s := look_s + Vector3(0, ly, 0)
		var lg: Vector3 = sauna * l_s
		for ai in 37:
			var da := deg_to_rad(5.0 * floorf((ai + 1) / 2.0) * (1 if ai % 2 == 1 else -1))
			for di in 13:
				var d := d0 + 0.5 * floorf((di + 1) / 2.0) * (1 if di % 2 == 1 else -1)
				if d < d_min or d > d_max:
					continue
				for hy: float in [0.0, -0.4, 0.4, 0.8, 1.2]:
					var c_s := look_s + Vector3(cos(a0 + da) * d, 0, sin(a0 + da) * d)
					c_s.y = prefer.y + hy
					var vika := _laavu_arvio(sauna * c_s, lg, kg, puut, hfov, ground, kupla, kupla_f, lahenna, vs)
					if vika != "":
						syy[vika] = syy.get(vika, 0) + 1
						continue
					tulos = {"cam": c_s, "look": l_s}
					ok = true
					break
				if ok:
					break
			if ok:
				break
		if ok:
			break
	_cam.global_transform = keep
	tynnyri_kamera[nimi] = {"ok": ok, "cam": tulos.cam, "look": tulos.look, "puita": puut.size(), "hylatyt": syy}
	print("TYNNYRI_KAMERA %s %s" % [nimi, tynnyri_kamera[nimi]])
	return tulos


## Yksi kameran paikka (_laavu_kamera): "" kelpaa, muuten hylkäyksen syy. Jättää _cam:n viimeksi kokeiltuun paikkaan.
func _laavu_arvio(cg: Vector3, lg: Vector3, kg: Array, puut: PackedVector4Array, hfov: float, ground: Callable, kupla: Label3D,
		kupla_f: float, lahenna: float, vs: Vector2) -> String:
	if cg.y < (ground.call(cg) as Vector3).y + 1.4:
		return "maa"
	var pv := _laavu_vapaa(cg, lg, kg, puut, hfov)
	if pv != "":
		return pv
	for hi in range(0, mini(4, kg.size()), 2):  # hahmojen pää ja lantio kiinteiden esineiden takana?
		var pa: Vector3 = kg[hi]
		if not (_hl_vapaa(cg, pa) and _hl_vapaa(cg, pa.lerp(kg[hi + 1], 0.6))):
			return "este"
	for cp: Vector3 in [cg, lg + (cg - lg) * lahenna]:  # ajon alku ja loppu
		_cam.global_position = cp
		_cam.look_at(lg, Vector3.UP)
		if kupla_f > 0.0:
			var kp := kupla.global_position
			if _cam.is_position_behind(kp) or _cam.unproject_position(kp).y / vs.y - kupla_f < 0.13:
				return "kupla"
		for k: Vector3 in kg:
			var sp := _cam.unproject_position(k) / vs
			if _cam.is_position_behind(k) or sp.x < 0.06 or sp.x > 0.94 or sp.y < 0.13 or sp.y > 0.87:
				return "ruutu"
	return ""


## Puu ei peitä kohteita eikä ole etualalla (_laavu_kamera). Puut pystysuoria: vertailu vaakatasossa. Isot puut
## (w = pituus vähintään 6 m) peittävät rungolla (0,55 m), pienet puut ja pensaat latvuksella (0,95 m). Etualalla
## (kuvassa) ei saa olla puuta 6 m eikä pensasta (alle 2,5 m) 3 m sisällä kamerasta.
func _laavu_vapaa(cg: Vector3, lg: Vector3, kg: Array, puut: PackedVector4Array, hfov: float) -> String:
	var c2 := Vector2(cg.x, cg.z)
	var suunta := (Vector2(lg.x, lg.z) - c2).normalized()
	for tp in puut:
		var t2 := Vector2(tp.x, tp.z)
		var ct := t2 - c2
		var l := ct.length()
		var etu := 6.0 if tp.w >= 2.5 else 3.0
		if l < etu and l > 0.01 and absf(suunta.angle_to(ct / l)) < hfov + deg_to_rad(4.0):
			return "etu_puu" if tp.w >= 2.5 else "etu_pensas"
		var sade := 0.55 if tp.w >= 6.0 else 0.95
		for k: Vector3 in kg:
			if k.y > tp.y + tp.w:
				continue  # kohde puun latvan yllä
			var k2 := Vector2(k.x, k.z)
			var ab := k2 - c2
			var u := clampf(ct.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			if u > 0.02 and u < 0.97 and (c2 + ab * u).distance_to(t2) < sade:
				return "peitto_iso" if tp.w >= 6.0 else "peitto_pieni"
	return ""


## Traktori ja peräkärry kuormineen (tynnyrisauna.gd tarvikkeet kärryyn). Traktorin keula -Z, kärry +Z:ssa
## (vetoaisan silmä Koneet.T_HITCH). Palauttaa {"root", "load"}.
## Rinne: etupyörät (z -1,3) ja kärryn akseli (z T_HITCH.z + 4,3) maahan, kummastakin korkeampi kylki.
func _tynnyri_rig(st: Dictionary) -> Dictionary:
	var parent: Node3D = st.g
	var root := Node3D.new()
	parent.add_child(root)
	var z_rear := Koneet.T_HITCH.z + float(Koneet.IMPLEMENTS.perakarry.axle)
	var hy := func(z: float) -> float:
		return maxf((st.on_ground.call(Vector3(-1.0, 0, z)) as Vector3).y, (st.on_ground.call(Vector3(1.0, 0, z)) as Vector3).y)
	var y_f: float = hy.call(-1.3)
	var y_r: float = hy.call(z_rear)
	root.position.y = y_f + (y_r - y_f) * 1.3 / (z_rear + 1.3)  # kallistus kiertää origon (z 0) ympäri
	root.rotation.x = -atan2(y_r - y_f, z_rear + 1.3)  # +Z (perä) ylös, kun y_r > y_f
	Koneet.traktori(root)
	var karry: Dictionary = Koneet.implement(root, "perakarry")
	(karry.root as Node3D).position = Vector3(0, 0, Koneet.T_HITCH.z)
	var bed: Node3D = karry.parts.bed
	var load: Node3D = TynnyriSauna.tarvikkeet(true)
	load.position = Vector3(0, 0.03, -2.3)  # lavan pohja (y 0,03) ja keskikohta (lava z 0 .. -4,6)
	bed.add_child(load)
	return {"root": root, "load": load}


## Talkooruoan kattaus pöydälle (kannen pinta y0): keittokattila höyryineen, lautaset [[paikka, kierto], ...] lusikoineen (lusikka
## lautasen +X-puolella), reikäleipä, voi, kahvipannu ja pullat. Pihan talkoopöytä ja pirtti (talkooruoka).
func _talkooruoat(g: Node3D, y0: float, lautaset: Array, wood: Color, pannu := Vector3(0.75, 0, -0.2)) -> void:
	# Keittokattila (alumiini) ja keitto, höyry.
	B.mesh(g, B.cyl(0.16, 0.15, 0.2, 20), Vector3(0.3, y0 + 0.1, -0.18), Color(0.75, 0.76, 0.78))
	B.mesh(g, B.cyl(0.15, 0.15, 0.01, 20), Vector3(0.3, y0 + 0.1965, -0.18), Color(0.62, 0.38, 0.18))
	for k in 6:
		var a := k * 1.1
		B.mesh(g, B.boxm(Vector3(0.03, 0.02, 0.03)), Vector3(0.3 + cos(a) * 0.08, y0 + 0.2, -0.18 + sin(a) * 0.08),
			Color(0.9, 0.55, 0.15) if k % 2 == 0 else Color(0.85, 0.8, 0.6))
	for sx in [-1.0, 1.0]:
		B.mesh(g, B.boxm(Vector3(0.05, 0.02, 0.02)), Vector3(0.3 + sx * 0.18, y0 + 0.17, -0.18), Color(0.2, 0.2, 0.2))
	var steam := _soft_particles(Color(1, 1, 1, 0.5), 0.25)
	steam.position = Vector3(0.3, y0 + 0.22, -0.18)
	steam.amount = 18
	steam.lifetime = 2.2
	steam.direction = Vector3.UP
	steam.spread = 15.0
	steam.initial_velocity_min = 0.15
	steam.initial_velocity_max = 0.3
	steam.gravity = Vector3(0, 0.05, 0)
	steam.scale_amount_min = 0.8
	steam.scale_amount_max = 1.6
	g.add_child(steam)
	# Lautaset keittoineen, reikäleipä, voi, kahvipannu, pullat ja saunakaljat.
	for l: Array in lautaset:
		var p: Vector3 = l[0]
		B.mesh(g, B.cyl(0.11, 0.08, 0.04, 18), p + Vector3(0, y0 + 0.02, 0), Color(0.96, 0.96, 0.94))
		B.mesh(g, B.cyl(0.09, 0.09, 0.005, 18), p + Vector3(0, y0 + 0.0385, 0), Color(0.62, 0.38, 0.18))
		B.mesh(g, B.boxm(Vector3(0.015, 0.005, 0.16)), p + Vector3(0.14, 0, 0).rotated(Vector3.UP, l[1]) + Vector3(0, y0 + 0.003, 0),
			Color(0.7, 0.7, 0.72), Vector3(0, rad_to_deg(l[1]), 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.035
	ring.outer_radius = 0.14
	var loaf := B.mesh(g, ring, Vector3(-0.25, y0 + 0.03, -0.2), Color(0.32, 0.2, 0.12))
	loaf.scale = Vector3(1, 0.5, 1)
	B.mesh(g, B.boxm(Vector3(0.3, 0.02, 0.2)), Vector3(-0.25, y0 + 0.01, -0.2), wood.lightened(0.15))
	B.mesh(g, B.boxm(Vector3(0.09, 0.05, 0.06)), Vector3(0.0, y0 + 0.025, -0.25), Color(0.98, 0.9, 0.5))
	B.mesh(g, B.cyl(0.07, 0.09, 0.18, 14), pannu + Vector3(0, y0 + 0.09, 0), Color(0.85, 0.85, 0.82))
	B.mesh(g, B.cyl(0.0, 0.07, 0.06, 14), pannu + Vector3(0, y0 + 0.21, 0), Color(0.85, 0.85, 0.82))
	B.tube(g, pannu + Vector3(0.07, y0 + 0.08, 0), pannu + Vector3(0.15, y0 + 0.17, 0), 0.012, Color(0.85, 0.85, 0.82))
	for k in 5:
		B.mesh(g, B.sphere(0.035, 8), Vector3(0.05 + k * 0.06, y0 + 0.03, 0.05), Color(0.8, 0.55, 0.25))


## Palava myrskylyhty: öljysäiliö, lasi liekkeineen, hattu ja sanka. Valo on lyhdyn yläpuolella, jottei hattu varjosta kasvoja.
func _myrskylyhty(g: Node3D, at: Vector3) -> void:
	var pelti := Color(0.5, 0.12, 0.09)
	B.mesh(g, B.cyl(0.062, 0.068, 0.045, 20), at + Vector3(0, 0.0225, 0), pelti)
	B.mesh(g, B.cyl(0.035, 0.045, 0.02, 20), at + Vector3(0, 0.055, 0), pelti.lightened(0.15))
	B.mesh(g, B.sphere(0.016, 10), at + Vector3(0, 0.1, 0), Color.WHITE).material_override = B.unshaded(Color(1.0, 0.8, 0.4) * 1.6)
	B.mesh(g, B.cyl(0.03, 0.04, 0.09, 20), at + Vector3(0, 0.11, 0), Color.WHITE).material_override = Kalusteet.lasi(Color(1.0, 0.9, 0.7), 0.25)
	B.mesh(g, B.cyl(0.022, 0.045, 0.035, 20), at + Vector3(0, 0.172, 0), pelti)
	for sx: float in [-1.0, 1.0]:
		B.tube(g, at + Vector3(sx * 0.055, 0.04, 0), at + Vector3(sx * 0.055, 0.17, 0), 0.005, pelti)
		B.tube(g, at + Vector3(sx * 0.055, 0.17, 0), at + Vector3(0, 0.27, 0), 0.003, Color(0.3, 0.3, 0.3))
	for l: Array in [[at + Vector3(0, 0.75, 0.1), 1.5, 5.0, true], [at + Vector3(1.6, 1.6, 1.9), 0.6, 6.0, false]]:
		var v := OmniLight3D.new()
		v.light_color = Color(1.0, 0.78, 0.5)
		v.light_energy = l[1]
		v.omni_range = l[2]
		v.shadow_enabled = l[3]
		v.position = l[0]
		g.add_child(v)


## Talkooruoka Kaisuan pirtissä (V-636): pelaaja ja isäntä istuvat pöydän päissä, emäntä seisoo pöydän takana ja puhuu. kysy = emännän
## kysymys (main.gd _emanta_kysy avaa puheikkunan kohtauksen päälle; saa emännän hahmon, odotetaan loppuun), muuten rivi = emännän
## repliikki kuplana. kello = minuutteja keskiyöstä (ikkunan taivas ja seinäkello).
func talkooruoka(cast: Dictionary, rivi: String, kysy: Callable, kello: float, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.4)
	var p: Dictionary = Pirtti.rakenna(_props, GARAGE_POS, kello)
	var g: Node3D = p.root
	_talkooruoat(g, p.pinta_y, [[Vector3(-0.82, 0, 0.02), -PI / 2.0], [Vector3(0.84, 0, 0.13), PI / 2.0]], Color(0.55, 0.4, 0.25),
		Vector3(0.62, 0, -0.3))  # pannu irti isännän oikeasta kädestä
	var hero := Looks.make(g, Looks.player())
	var isa := Looks.make(g, cast.isanta_look)
	var em := Looks.make(g, cast.emanta_look)
	em.position = Vector3(0.12, 0, -0.92)
	_face(em, Vector3(-0.9, 0, 0.0))
	em.play("Idle", 0.0)
	for e: Array in [[hero, p.vasen], [isa, p.oikea]]:
		var ch: Node3D = e[0]
		var etu := Vector3(1, 0, 0) if ch == hero else Vector3(-1, 0, 0)
		ch.play("Sitting_Idle", 0.0)
		Pose.seat(ch, etu, e[1])
		Pose.feet_to_floor(ch, 0.0, etu)
	for i in 3:
		await get_tree().process_frame
	for e: Array in [[hero, p.vasen], [isa, p.oikea]]:
		Pose.pakarat_pintaan(e[0], g, (e[1] as Vector3).y)
		Pose.feet_to_floor(e[0], 0.0, Vector3(1, 0, 0) if e[0] == hero else Vector3(-1, 0, 0))
		(e[0] as Node3D).refresh_pose()
		# Kämmenet pöydälle lautasen kummallekin puolelle (hahmon avaruudessa -Z = pöytään päin).
		var ch: Node3D = e[0]
		var lautanen: Vector3 = ch.transform.affine_inverse() * (Vector3(-0.82, 0, 0.02) if ch == hero else Vector3(0.84, 0, 0.13))
		for lr: String in ["_l", "_r"]:
			var s := -1.0 if lr == "_l" else 1.0
			var olka: Vector3 = ch.bone_position("upperarm" + lr)
			# Lautasen säde 0,11 ja lusikka 0,14:ssä: 0,2:ssa sormet osuivat animaation vaiheesta riippuen lautaseen (V-767).
			var ranne := Vector3(lautanen.x + s * 0.225, float(p.pinta_y) - ch.position.y + 0.034, lautanen.z + 0.13)
			ch.set_open_hand(lr, 0.7, true)
			ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, Vector3(olka.x + s * 0.3, olka.y - 0.35, olka.z + 0.1))
			ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, Vector3(-0.25 * s, 0, -1), Vector3.DOWN), 1.0)
		ch.refresh_pose()
	_testikohta("talkooruoka")
	var st := {"g": g, "tg": func(local: Vector3) -> Vector3: return g.to_global(local)}
	_cam.current = true
	_cam.fov = 46.0
	_fade_to(0.0, 0.7)
	# 1. Koko pöytä. Kysymyksen aikana puheikkuna peittää kuvan alaosan: katse alemmas, jotta kasvot jäävät sen yläpuolelle.
	await _farm_move(st, Vector3(0.9, 1.75, 3.1), Vector3(0.45, 1.65, 2.6), Vector3(0, 0.95, -0.3), Vector3(-0.1, 1.0, -0.3), 2.6)
	em.play("Idle_Talking", 0.3)
	if kysy.is_valid():
		await _farm_move(st, Vector3(0.45, 1.65, 2.6), Vector3(0.35, 1.6, 2.3), Vector3(-0.1, 1.0, -0.3), Vector3(-0.25, 0.8, -0.3), 0.9)
		await kysy.call(em)
	else:
		_sub.text = "%s: \"%s\"" % [cast.emanta_name, rivi]  # tekstityksenä: pitkä kupla peittäisi emännän kasvot
		var aani := Sfx.aaniryhma(cast.emanta_name)
		Sfx.speak(aani, rivi, em)
		await _say_wait(rivi, maxf(3.5, rivi.length() * 0.055), aani)
		_sub.text = ""
	em.play("Idle", 0.3)
	await _wait(0.5)
	await _end(done)


## Kaisuan / Altaan heinätalkoot (kaisua.gd legend kind "heina"): talkoopöytä pihalla pirtin edessä. Emäntä kauhoo
## lihakeittoa, pöydässä ruisleipä, voi, kahvipannu ja saunakaljat; isäntä nostaa pullon talkoomiehelle, ja kamera
## nousee pihan ja ladon ylle. door/yard maailmassa: pöytä pirtin oven ja pihan väliin, +Z kohti pihaa.
func maatila_talkoot(door: Vector3, yard: Vector3, ground: Callable, cast: Dictionary, lines: Array, title: String, sub: String,
		done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var dir := Vector3(yard.x - door.x, 0, yard.z - door.z).normalized()
	var st := _farm_stage(door + dir * 5.0, -dir, ground)  # -Z kohti pirttiä
	var g: Node3D = st.g
	var top := 0.76
	# Pöytä, liina ja penkit.
	var wood := Color(0.55, 0.4, 0.25)
	B.mesh(g, B.boxm(Vector3(2.1, 0.05, 0.9)), Vector3(0, top - 0.025, 0), wood)
	for sx in [-0.95, 0.95]:
		for sz in [-0.36, 0.36]:
			B.mesh(g, B.boxm(Vector3(0.07, top - 0.05, 0.07)), Vector3(sx, (top - 0.05) / 2.0, sz), wood.darkened(0.2))
	B.mesh(g, B.boxm(Vector3(2.16, 0.012, 0.96)), Vector3(0, top + 0.006, 0), Color(0.95, 0.94, 0.9))
	for i in 7:
		B.mesh(g, B.boxm(Vector3(0.05, 0.014, 0.97)), Vector3(-0.9 + i * 0.3, top + 0.008, 0), Color(0.75, 0.15, 0.12))
	for sz in [-0.85, 0.85]:
		B.mesh(g, B.boxm(Vector3(2.0, 0.05, 0.3)), Vector3(0, 0.44, sz), wood)
		for sx in [-0.85, 0.85]:
			B.mesh(g, B.boxm(Vector3(0.06, 0.42, 0.2)), Vector3(sx, 0.21, sz), wood.darkened(0.2))
	var y0 := top + 0.012
	_talkooruoat(g, y0, [[Vector3(-0.6, 0, 0.22), 0.0], [Vector3(-0.15, 0, 0.24), 0.0], [Vector3(0.6, 0, 0.22), 0.0],
		[Vector3(-0.7, 0, -0.22), 0.0]], wood)
	if sun.light_energy < 0.35:  # illalla ja yöllä (V-636): myrskylyhty pöydällä ja valo pöydän ylle, muuten kohtaus on pimeä
		_myrskylyhty(g, Vector3(-0.47, y0, -0.02))
	# Kaljapullot: kolme korkattua pöydällä, maljan pullot käteen (_props).
	var bottle := func(parent: Node3D, pos: Vector3) -> Node3D:
		var bt := Juomat.tee("pullo:olvo", {"auki": true, "taso": 0.9})
		parent.add_child(bt)
		bt.position = pos
		return bt
	for k in 3:
		(bottle.call(g, Vector3(-0.95 + k * 0.08, y0, 0.0)) as Node3D).rotation.y = 0.5 - k * 0.4
	# Hahmot: emäntä pirtin puolella kattilan takana, isäntä pöydän päässä, pelaaja ja apumies pihan puolella.
	var em := _farm_person(st, cast.emanta_look, Vector3(0.3, 0, -0.95), Vector3(0.3, 0, 0))
	var isa := _farm_person(st, cast.isanta_look, Vector3(-1.45, 0, 0.0), Vector3(0, 0, 0))
	var hero := _farm_person(st, Looks.player(), Vector3(0.35, 0, 1.25), Vector3(0.3, 0, 0), true)
	var helper: Node3D = null
	if not (cast.get("helper_look", {}) as Dictionary).is_empty():
		helper = _farm_person(st, cast.helper_look, Vector3(-0.55, 0, 1.25), Vector3(-0.3, 0, 0))
	var ladle := Node3D.new()
	B.tube(ladle, Vector3.ZERO, Vector3(0, -0.3, 0.05), 0.008, Color(0.75, 0.76, 0.78))
	B.mesh(ladle, B.sphere(0.04, 10), Vector3(0, -0.32, 0.06), Color(0.75, 0.76, 0.78))
	em.attach("hand_r", ladle, Vector3(0, 0, 0.03))
	# Maljan pullot käteen sylinteriotteella (scripts/ote.gd: sormet pullon kyljessä, seuraavat kättä). Isännän pullo
	# otetaan käteen vasta maljalla, jottei käsi puristu tyhjään.
	var raised := bottle.call(_props, Vector3.ZERO) as Node3D
	raised.visible = false
	_cam.current = true
	_cam.fov = 50.0
	_fade_to(0.0, 0.8)
	# 1. Yleiskuva pihalta: pöytä pirtin edessä, emäntä kauhoo.
	em.play("Interact", 0.2)
	await _farm_move(st, Vector3(3.6, 2.3, 6.5), Vector3(2.4, 1.9, 4.8), Vector3(0, 1.0, -0.3), Vector3(0, 0.95, -0.2), 4.5,
		func(s: float) -> void:
			if s > 2.2 and em.current() == "Interact":
				em.play("Idle", 0.3))
	# 2. Pöytä päädystä viistosti: pelaaja ja apumies vasemmalla, isäntä pöydän päässä, keitto, leipä ja pullat keskellä,
	# emäntä kehottaa oikealla.
	# Kamera on niin kaukana, että puhujan pää ja puhekupla sekä isännän pää mahtuvat kuvaan pöydän kanssa, ja katse
	# kallistetaan laskemalla (_farm_fit, V-238).
	_farm_say(st, em, cast.emanta_name, lines[0])
	var tops: Array = [em.position + Vector3(0, 1.8, 0), isa.position + Vector3(0, 1.8, 0),
		[em.position + Vector3(0, 2.0, 0), _kupla_osuus("%s: %s" % [cast.emanta_name, lines[0]])]]
	var c2a := Vector3(4.3, 1.8, 1.1)
	var c2b := Vector3(3.8, 1.75, 0.8)
	await _farm_move(st, c2a, c2b, _farm_fit(c2a, Vector3(0.3, 0.95, -0.25), tops), _farm_fit(c2b, Vector3(0.2, 0.95, -0.3), tops), _puhekesto(4.5, cast.emanta_name, lines[0]),
		func(_s: float) -> void:
			if em.current() != "Idle_Talking":
				em.play("Idle_Talking", 0.3))
	em.play("Idle", 0.3)
	# 3. Malja: isäntä nostaa pullon talkoomiehelle, pelaaja ja apumies nostavat omansa.
	var hero_bottle := bottle.call(_props, Vector3.ZERO) as Node3D
	Ote.hold(hero, "_r", hero_bottle, 0.033, Juomat.ote("pullo"), {"pysty": 1.0})
	var help_bottle: Node3D = null
	if helper != null:
		help_bottle = bottle.call(_props, Vector3.ZERO)
		Ote.hold(helper, "_r", help_bottle, 0.033, Juomat.ote("pullo"), {"pysty": 1.0})
	Ote.hold(isa, "_r", raised, 0.033, Juomat.ote("pullo"), {"pysty": 1.0})
	raised.visible = true
	_face(isa, (hero.position + (helper.position if helper != null else hero.position)) * 0.5)
	isa.play("Idle_Talking", 0.3)
	_farm_say(st, isa, cast.isanta_name, lines[1])
	var toast := func(ch: Node3D, _bt: Node3D, s: float, t_up: float) -> void:
		# Pullo nousee rinnan edestä olkapään yläpuolelle eteen (malli katsoo -Z:aan, oikea käsi +X).
		var u := clampf((s - t_up) / 0.6, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var sh: Vector3 = ch.get_meta("sh_r") if ch.has_meta("sh_r") else ch.bone_position("upperarm_r")
		ch.set_meta("sh_r", sh)
		var tgt := sh + Vector3(0.1, lerpf(-0.3, 0.2, u), lerpf(-0.3, -0.36, u))
		ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tgt, sh + Vector3(0.45, -0.35, 0.15))
	var said2 := false
	var malja := _puhekesto(3.4, cast.isanta_name, lines[1])  # toinen repliikki vasta ensimmäisen jälkeen
	await _farm_move(st, Vector3(2.9, 1.7, 1.6), Vector3(2.5, 1.65, 1.4), Vector3(-0.7, 1.35, 0.25), Vector3(-0.6, 1.35, 0.25),
		malja + _puhekesto(3.4, cast.isanta_name, lines[2]),
		func(s: float) -> void:
			toast.call(isa, raised, s, 0.3)
			toast.call(hero, hero_bottle, s, malja + 0.2)
			if helper != null:
				toast.call(helper, help_bottle, s, malja + 0.4)
			if not said2 and s > malja:
				said2 = true
				_farm_say(st, isa, cast.isanta_name, lines[2]))
	_farm_say(st, isa, "", "")
	Sfx.music_play(1.2, Sfx.MUSIC_CHORUS)
	Sfx.play_on(isa, "kilahdus", -3.0)
	# 4. Kamera nousee pihan ylle: pöytä, pirtti ja lato.
	var named := false
	await _farm_move(st, Vector3(3.0, 2.2, 5.0), Vector3(9.0, 12.0, 15.0), Vector3(0, 1.0, 0), Vector3(0, 1.5, -2.0), 7.5,
		func(s: float) -> void:
			toast.call(isa, raised, 9.0, 0.0)
			toast.call(hero, hero_bottle, 9.0, 0.0)
			if helper != null:
				toast.call(helper, help_bottle, 9.0, 0.0)
			if not named and s > 2.4:
				named = true
				_farm_title(title, sub))
	_title.text = ""
	_sub.text = ""
	await _end(done)
	_title.add_theme_font_size_override("font_size", 150)


## Kaisuan / Altaan kylvöt (kaisua.gd legend kind "kylvo"): pellon laidalla. Isäntä kyykistyy, ottaa kourallisen
## multaa ja murentaa sen, kamera katsoo rivejä pitkin pellon yli, isäntä (ja apumies) toteavat rivit, ja kamera nousee
## pellon ylle. edge = pellon reunan piste maailmassa, into = suunta pellon keskelle.
func maatila_kylvot(edge: Vector3, into: Vector3, ground: Callable, cast: Dictionary, lines: Array, title: String, sub: String,
		done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var st := _farm_stage(edge - into.normalized() * 0.6, into, ground)  # -Z pellolle
	var isa := _farm_person(st, cast.isanta_look, Vector3(0, 0, -0.4), Vector3(0, 0, -10))
	var hero := _farm_person(st, Looks.player(), Vector3(1.1, 0, 0.35), Vector3(0.3, 0, -6), true)
	var helper: Node3D = null
	if not (cast.get("helper_look", {}) as Dictionary).is_empty():
		helper = _farm_person(st, cast.helper_look, Vector3(-1.15, 0, 0.3), Vector3(-0.3, 0, -6))
	var soil := CPUParticles3D.new()
	soil.emitting = false
	soil.amount = 50
	soil.lifetime = 0.8
	soil.local_coords = false
	soil.direction = Vector3.DOWN
	soil.spread = 30.0
	soil.initial_velocity_min = 0.1
	soil.initial_velocity_max = 0.5
	soil.gravity = Vector3(0, -9.0, 0)
	var sm := BoxMesh.new()
	sm.size = Vector3(0.012, 0.01, 0.012)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.3, 0.22, 0.15)
	sm.material = smat
	soil.mesh = sm
	isa.attach("hand_r", soil, Vector3(0, -0.04, 0.03))
	var clod := Node3D.new()
	for k in 7:
		B.mesh(clod, B.sphere(0.018 + k * 0.002, 6), Vector3(sin(k * 2.1) * 0.02, 0.0, cos(k * 1.7) * 0.02), Color(0.28, 0.2, 0.14))
	clod.visible = false
	isa.attach("hand_r", clod, Vector3(0, -0.03, 0.03))
	_cam.current = true
	_cam.fov = 50.0
	_fade_to(0.0, 0.8)
	# 1. Olkien yli rivejä pitkin pellon toiseen laitaan.
	await _farm_move(st, Vector3(0.4, 1.55, 3.4), Vector3(0.2, 1.3, 2.4), Vector3(0, 0.5, -30.0), Vector3(0, 0.4, -30.0), 4.5)
	# 2. Isäntä kyykistyy, ottaa multaa ja murentaa sen.
	isa.play("Crouch_Idle", 0.35)
	var said := false
	await _farm_move(st, Vector3(1.9, 0.75, -1.9), Vector3(1.6, 0.7, -1.6), Vector3(0, 0.55, -0.6), Vector3(0, 0.6, -0.6),
		2.6 + _puhekesto(2.9, cast.isanta_name, lines[0]),
		func(s: float) -> void:
			var pel: Vector3 = isa.bone_position("pelvis")
			var u := clampf((s - 0.8) / 0.8, 0.0, 1.0)
			var low := pel + Vector3(0.15, -0.38, -0.45)
			var up := pel + Vector3(0.12, 0.05, -0.38)
			var tgt: Vector3 = low if s < 1.6 else low.lerp(up, clampf((s - 1.6) / 0.6, 0.0, 1.0))
			tgt += Vector3(0, sin(s * 9.0) * 0.008 * u, 0)
			isa.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tgt, tgt + Vector3(0.5, 0.2, 0.3))
			if s > 1.5 and not clod.visible:
				clod.visible = true
			if s > 2.4 and not soil.emitting:
				soil.emitting = true
			if not said and s > 2.6:
				said = true
				_farm_say(st, isa, cast.isanta_name, lines[0], 1.5))
	soil.emitting = false
	clod.visible = false
	isa.clear_ik()
	_farm_say(st, isa, "", "")
	# 3. Isäntä nousee ja kääntyy: rivit todetaan.
	isa.play("Idle_Talking", 0.4)
	_face(isa, helper.position if helper != null else hero.position)
	_farm_say(st, isa, cast.isanta_name, lines[1])
	Sfx.music_play(1.2, Sfx.MUSIC_CHORUS)
	var said2 := false
	var rivit := _puhekesto(3.5, cast.isanta_name, lines[1])
	await _farm_move(st, Vector3(0.6, 1.5, -4.9), Vector3(0.3, 1.45, -4.5), Vector3(0, 1.7, 0.1), Vector3(0, 1.7, 0.1),
		rivit + _puhekesto(3.5, cast.isanta_name, lines[2]),
		func(s: float) -> void:
			if helper != null and s > 1.6 and helper.current() != "Idle_Talking":
				helper.play("Idle_Talking", 0.3)
			if not said2 and s > rivit:
				said2 = true
				_farm_say(st, isa, cast.isanta_name, lines[2]))
	_farm_say(st, isa, "", "")
	isa.play("Idle", 0.4)
	if helper != null:
		helper.play("Idle", 0.4)
	_face(isa, Vector3(0, 0, -10))
	# 4. Kamera nousee pellon ylle.
	var named := false
	await _farm_move(st, Vector3(0.0, 2.0, 3.5), Vector3(0.0, 16.0, 9.0), Vector3(0, 0.5, -12.0), Vector3(0, 0.0, -28.0), 7.5,
		func(s: float) -> void:
			if not named and s > 2.4:
				named = true
				_farm_title(title, sub))
	_title.text = ""
	_sub.text = ""
	await _end(done)
	_title.add_theme_font_size_override("font_size", 150)




## Savuvana piipusta (#166): harmaat läikät nousevat ja laajenevat. Origo piipun suulla.
static func _piippu_savu(parent: Node3D, at: Vector3) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.amount = 30
	smoke.lifetime = 4.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.gravity = Vector3(0.18, 0.04, 0.06)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.06
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.35))
	sc.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = sc
	var sg := Gradient.new()
	sg.set_color(0, Color(0.5, 0.49, 0.47, 0.0))
	sg.set_color(1, Color(0.75, 0.75, 0.75, 0.0))
	sg.add_point(0.12, Color(0.52, 0.5, 0.48, 0.45))
	smoke.color_ramp = sg
	var sq := QuadMesh.new()
	sq.size = Vector2(0.8, 0.8)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _savu_tex()
	sq.material = m
	smoke.mesh = sq
	smoke.preprocess = smoke.lifetime
	smoke.position = parent.global_transform.affine_inverse() * at  # ennen lisäämistä: esilaskettu savu syntyy silloin piipussa eikä vanhemman origossa
	parent.add_child(smoke)
	return smoke


## Pehmeä pyöreä läikkä savuun (säteittäinen gradientti).
static func _savu_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


## Hahmo kävelee paikallisia pisteitä pitkin (path) sec sekunnissa, katse kulkusuuntaan; lopuksi Idle.
func _walk_path(st: Dictionary, ch: Node3D, path: Array, s: float) -> void:
	var total := 0.0
	for i in range(1, path.size()):
		total += (path[i] - path[i - 1]).length()
	var d := clampf(s, 0.0, 1.0) * total
	for i in range(1, path.size()):
		var seg: float = (path[i] - path[i - 1]).length()
		if d <= seg or i == path.size() - 1:
			var p: Vector3 = path[i - 1].lerp(path[i], clampf(d / maxf(seg, 0.001), 0.0, 1.0))
			ch.position = st.on_ground.call(p)
			if p.distance_to(path[i]) > 0.05:
				_face(ch, st.on_ground.call(path[i]))
			return
		d -= seg


## Tynnyrisaunan ensilöylyt, saapuminen (#166, docs/tarinarunko.md luku 3): korjattu sauna laavulla savuaa, sankari odottaa
## ovella, ja Santtu ja Korpi-Kalle tulevat metsätietä saunan takaa sen +X-kylkeä pitkin oven eteen. Repliikit lines =
## [[nimi, teksti, ryhmä]] (Kalle, Santtu, Kalle: viskikätkön vihje). sauna = tynnyrisaunan kehys (mokki.gd barrel_frame:
## +Z ovelle ja järvelle, laavu -X-puolella), ground_l: maailman piste -> maan pinnalla. cast: santtu_look, kalle_look.
## Testikohdat: "saapuu" (kävely ohi), "puhe" (viimeinen repliikki).
func tynnyri_saapuminen(sauna: Transform3D, ground_l: Callable, cast: Dictionary, lines: Array, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 50.0
	var st := _farm_stage(sauna.origin, -sauna.basis.z, ground_l)
	var to_l := func(p: Vector3) -> Vector3: return st.g.to_local(sauna * p)
	# Sankari oven edessä, Santtu ja Kalle tulevat hänen eteensä +X-puolelle (katseet X-akselilla); kamera järven puolelta
	# (+Z), joten kaikki näkyvät sivuprofiilissa eikä selin, eivätkä laavun männyt ole edessä.
	var door: Vector3 = to_l.call(Vector3(0, 1.4, 1.7))
	var hero := _farm_person(st, Looks.player(), to_l.call(Vector3(0.2, 0, 3.6)), to_l.call(Vector3(3.0, 0, -2.0)), true)
	var san := _farm_person(st, cast.santtu_look, to_l.call(Vector3(4.2, 0, -6.4)), door)
	var kal := _farm_person(st, cast.kalle_look, to_l.call(Vector3(5.2, 0, -7.3)), door)
	# Loppupaikat rinnakkain kameran suunnasta (kamera +Z:ssa): Santtu lähempänä sankaria, Kalle hänen oikealla
	# puolellaan eikä takanaan (V-242: Kalle jäi Santun taakse).
	var p_san := [to_l.call(Vector3(4.2, 0, -6.4)), to_l.call(Vector3(3.2, 0, -1.0)), to_l.call(Vector3(2.5, 0, 3.0)),
		to_l.call(Vector3(1.7, 0, 4.0))]
	var p_kal := [to_l.call(Vector3(5.2, 0, -7.3)), to_l.call(Vector3(4.2, 0, -1.6)), to_l.call(Vector3(3.5, 0, 1.6)),
		to_l.call(Vector3(2.8, 0, 3.3))]
	_piippu_savu(st.g, sauna * Vector3(0.45, 1.55 + 1.05 + 1.25, -1.2))
	san.play("Walk", 0.2)
	kal.play("Walk", 0.2)
	_fade_to(0.0, 0.8)
	var walk_s := 7.0
	# Kamera laskemalla puiden väliin kuten kuljetuksessa (_laavu_kamera): latvat olivat linssin edessä. Kamera kääntyy tulijoiden
	# mukana ja lähenee.
	var alku := [Vector3(7.6, 2.4, 6.4), Vector3(2.4, 1.4, -1.0)]
	var loppu := [Vector3(1.5, 1.95, 9.2), Vector3(1.4, 1.75, 3.6)]
	if cast.has("puut"):
		var ka := _laavu_kamera("saapuu", sauna, (cast.puut as Callable).call(sauna.origin, 24.0), ground_l, Vector3(1.4, 1.55, 3.2),
			[Vector3(0.2, 1.7, 3.6), Vector3(0.2, 0.5, 3.6), Vector3(2.8, 1.8, 3.3), Vector3(2.8, 0.5, 3.3), Vector3(1.7, 1.8, 4.0), Vector3(3.6, 1.5, -2.0)],
			Vector3(1.5, 2.0, 9.6), 5.4, 10.0, null, 0.86)
		if tynnyri_kamera.saapuu.ok:
			alku = [ka.cam, (ka.look as Vector3).lerp(Vector3(3.2, 1.5, -1.0), 0.45)]
			loppu = [(ka.look as Vector3).lerp(ka.cam, 0.86), ka.look]
	await _farm_move(st, to_l.call(alku[0]), to_l.call(loppu[0]), to_l.call(alku[1]), to_l.call(loppu[1]), walk_s, func(s: float) -> void:
			_walk_path(st, san, p_san, s / walk_s)
			_walk_path(st, kal, p_kal, (s - 0.4) / walk_s))
	_walk_path(st, san, p_san, 1.0)
	_walk_path(st, kal, p_kal, 1.0)
	_face(san, hero.position)
	_face(kal, hero.position)
	_face(hero, san.position)
	san.play("Idle", 0.2)
	kal.play("Idle", 0.2)
	# Puhe lähempää (V-647: saapumiskuva jäi n. 8 m:n päähän ja kolme hahmoa pieniksi). Kamera jää saapumiskuvan paikalle,
	# josta puut on jo tarkistettu, ja zoomaa: fov kapenee, kunnes kolmikko jalkoineen ja pisimmän repliikin kupla puhujan
	# yllä mahtuvat juuri palkkien väliin (_zoomaa_kolmikko). Uutta paikkaa lähempää (_laavu_kamera) ei löytynyt: lähes
	# kaikista suunnista jokin laavun mänty oli etualalla.
	if not lines.is_empty():
		var kupla := 0.0
		for l: Array in lines:
			kupla = maxf(kupla, _kupla_osuus("%s: %s" % [l[0], l[1]]))  # kupla näyttää puhujan nimen (_farm_say)
		var look0: Vector3 = sauna * (loppu[1] as Vector3)
		var fov0 := _cam.fov
		var z := _zoomaa_kolmikko([hero, san, kal], kupla)
		tynnyri_kamera["puhe"] = z
		var zoom := func(u: float) -> void:
			var e := u * u * (3.0 - 2.0 * u)
			_cam.fov = lerpf(fov0, z.fov, e)
			_cam.look_at(look0.lerp(z.look, e), Vector3.UP)
		zoom.call(0.0)
		var tz := _tween()
		tz.tween_method(zoom, 0.0, 1.0, 1.1)
		await tz.finished
	await _testikohta("saapuu")
	for i in lines.size():
		var who: String = lines[i][0]
		var ch := kal if who.contains("Kalle") or who == cast.get("toinen", "") else san  # toinen: Helenan vierailu (luku 5)
		ch.play("Idle_Talking", 0.2)
		_farm_say(st, ch, who, lines[i][1])
		if i == lines.size() - 1:
			await _testikohta("puhe")
		await _wait(_puhekesto(3.2, who, lines[i][1]))
		ch.play("Idle", 0.2)
	_farm_say(st, san, "", "")
	_farm_title(cast.get("otsikko", "TYNNYRISAUNA"), cast.get("ala", "Ensimmäiset löylyt."))
	_band.visible = true
	await _wait(2.0)
	st.bubble.queue_free()
	await _end(done)


## Kapein fov (vähintään fov_min) nykyisestä kamerapaikasta, jolla hahmot jalkoineen ja puhekupla (osuus ruudun korkeudesta
## ankkurin KUPLA_YLOS yläpuolella) mahtuvat palkkien väliin. Katse lasketaan joka fov:lla niin, että pystyväli jaloista
## kuplan yläreunaan on ruudun keskellä ja hahmot vaakasuunnassa keskellä. Palauttaa {"fov", "look", "ok"}; kameraa ei
## jätetä uuteen asentoon (kutsuja tweenaa).
func _zoomaa_kolmikko(hahmot: Array, kupla: float, fov_min := 20.0) -> Dictionary:
	var vs := get_viewport().get_visible_rect().size
	var ala := Rect2(0.08, 0.13, 0.84, 0.74)  # mustat palkit 0,11 ylhäällä ja alhaalla
	var alku := _cam.global_transform
	var fov_alku := _cam.fov
	var jalat: Array = []
	var ankkurit: Array = []
	var keski := Vector3.ZERO
	for h: Node3D in hahmot:
		jalat.append(h.global_position + Vector3(0, 0.05, 0))
		ankkurit.append(h.global_position + Vector3(0, KUPLA_YLOS, 0))
		keski += h.global_position
	keski /= hahmot.size()
	var paras := {"fov": fov_alku, "look": keski + Vector3(0, 1.0, 0), "ok": false}
	var f := fov_alku
	while f >= fov_min:
		_cam.fov = f
		var d := _cam.global_position.distance_to(keski)
		var kupla_m := 2.0 * d * tan(deg_to_rad(f) * 0.5) * kupla  # kuplan korkeus metreinä hahmojen etäisyydellä
		var look := keski + Vector3(0, (0.05 + KUPLA_YLOS + kupla_m) * 0.5, 0)
		_cam.look_at(look, Vector3.UP)
		var mahtuu := true
		for q: Vector3 in jalat + ankkurit:
			var sp := _cam.unproject_position(q) / vs
			if _cam.is_position_behind(q) or not ala.has_point(sp) or (q in ankkurit and sp.y < ala.position.y + kupla):
				mahtuu = false
				break
		if not mahtuu:
			break
		paras = {"fov": f, "look": look, "ok": true}
		f -= 1.0
	_cam.global_transform = alku
	_cam.fov = fov_alku
	print("TYNNYRI_ZOOM fov %.0f -> %.0f ok=%s" % [fov_alku, paras.fov, paras.ok])
	return paras


## Mopon avaimet mökin pihassa (#166): Santtu ojentaa avaimet sankarille ("Nyt sää oot valmis.") ja näytös vaihtuu.
## santtu_at ja hero_at maailmassa (maan pinnalla ground_m:llä), line = Santun repliikki, title ja sub näytöksen nimi.
## Avaimet ovat ensin Santun oikeassa kädessä ja repliikin jälkeen sankarin. Testikohta: "avaimet".
func mopon_avaimet(santtu_at: Vector3, hero_at: Vector3, ground_m: Callable, santtu_look: Dictionary, line: String,
		title: String, sub: String, done: Callable) -> void:
	_begin()
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 45.0
	var st := _farm_stage((santtu_at + hero_at) / 2.0, hero_at - santtu_at, ground_m)
	var sl: Vector3 = st.g.to_local(santtu_at)
	var hl: Vector3 = st.g.to_local(hero_at)
	var san := _farm_person(st, santtu_look, sl, hl)
	var hero := _farm_person(st, Looks.player(), hl, sl, true)
	var keys := _avainnippu()
	san.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	_fade_to(0.0, 0.6)
	san.play("Idle_Talking", 0.2)
	_farm_say(st, san, "Santtu", line, KUPLA_YLOS)
	var side := (sl - hl).cross(Vector3.UP).normalized()
	var mid := (sl + hl) / 2.0
	# Sankarin olan yli kohti Santtua; rajaus lasketaan (hahmot ja koko repliikkikupla kuvassa: kiinteä kamera leikkasi
	# monirivisen kuplan yläreunasta).
	helena_linna_cast = {"kuvat": {}}  # _hl_kuva kirjaa rajaukset tähän
	_hl_tolppa = Vector3.INF
	var g: Node3D = st.g
	var pts: Array = []
	for ch: Node3D in [san, hero]:
		pts.append(ch.global_position + Vector3(0, 0.55, 0))  # polvet: jalkoja peittää mopo (törmäys)
		pts.append(ch.global_position + Vector3(0, 1.85, 0))
	pts.append([san.to_global(Vector3(0, KUPLA_YLOS, 0)), _kupla_osuus("Santtu: " + line)])
	# Santun olan yli kohti sankaria: mökin pihassa sankari seisoo mopon ja mökin takaseinän välissä (main.gd
	# _tynnyri_avaimet), joten sankarin takaa kamera jäi seinän, räystään tai tikkaiden taakse. Santun takana on avointa;
	# kaikki kierrot, jos sekin peittyy.
	var suunta: Vector3 = g.global_basis * ((hl - sl).normalized() + side * 0.35) + Vector3(0, -0.22, 0)
	var k1 := _hl_kuva("mopon_avaimet", g.to_global(mid + Vector3(0, 1.25, 0)), _hl_suunnat(suunta, 1.0), pts,
		Rect2(0.08, 0.08, 0.84, 0.84), 2.0, 9.0, null, true)
	await _hl_ajo(k1, 0.05, maxf(3.5, Sfx.voice_length("santtu", line) + VOICE_TAIL))
	await _testikohta("avaimet")
	san.play("Idle", 0.2)
	_farm_say(st, san, "", "")
	keys.get_parent().remove_child(keys)
	hero.attach("hand_r", keys, Vector3(0, -0.06, 0.03))
	_farm_title(title, sub)
	_band.visible = true
	await _farm_move(st, mid + side * 2.6 + Vector3(0, 1.6, 0), mid + side * 3.4 + Vector3(0, 1.9, 0), mid + Vector3(0, 1.2, 0),
		mid + Vector3(0, 1.2, 0), 3.0)
	st.bubble.queue_free()
	await _end(done)


## Mopon avainnippu käteen: rengas, kaksi avainta ja punainen nahkalätkä. Origo renkaassa.
func _avainnippu() -> Node3D:
	var n := Node3D.new()
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.012
	rt.outer_radius = 0.016
	rt.rings = 12
	rt.ring_segments = 6
	ring.mesh = rt
	ring.material_override = B.mat(Color(0.78, 0.76, 0.7))
	ring.rotation.x = PI / 2.0
	n.add_child(ring)
	for i in 2:
		var k := Node3D.new()
		k.position = Vector3(-0.008 + i * 0.016, -0.016, 0)
		k.rotation.z = -0.25 + i * 0.5
		n.add_child(k)
		B.mesh(k, B.boxm(Vector3(0.022, 0.02, 0.004)), Vector3(0, -0.008, 0), Color(0.15, 0.15, 0.16) if i == 0 else Color(0.8, 0.66, 0.3))
		B.mesh(k, B.boxm(Vector3(0.007, 0.036, 0.003)), Vector3(0, -0.035, 0), Color(0.82, 0.8, 0.74))
	B.mesh(n, B.boxm(Vector3(0.03, 0.045, 0.006)), Vector3(0.02, -0.035, 0.002), Color(0.75, 0.2, 0.15))
	return n


# --- Muuttopäivä (luku 6 "Oma kämppä") -------------------------------------------------------------------------------

const MuuttoProps := preload("res://scripts/muutto_props.gd")
const MuuttoMaasto := preload("res://scripts/terrain.gd")
const MuuttoMaali := preload("res://scripts/horizon_maali.gd")
const MuuttoOhje := preload("res://scripts/hint_bar.gd")
const Lakit := preload("res://scripts/lakit.gd")
const MUUTTO_ALA := {"kiertotie": "Kiertotie 3", "gasthaus": "Gasthaus Vaala", "asema": "Aseman yläkerta"}
const MUUTTO_SANTTU := "Mummon nojatuoli. Älä polta tupakkaa siinä."
const MUUTTO_MASA := "Talbot veti kuorman ku juna!"
const MUUTTO_PELAAJA := "Oma kämppä."
const MUUTTO_PALM_FWD := 0.06  # kämmenen keskikohta ranteen edessä sormien suuntaan (temput.gd PALM_FWD)
const MUUTTO_PALM_GAP := 0.058  # ranne kämmenpuolen pinnasta (temput.gd PALM_GAP, mitattu: kämmen pintaa vasten)
const MUUTTO_RAKO := 0.035  # kannettava esine vähintään näin kaukana vartalon pinnasta (paistettu verkko)
const MUUTTO_KURKOTUS := 0.9  # olkapää-ranne enintään tämä osuus olka- ja kyynärvarren mitasta (kyynärpää koukussa)
const MUUTTO_KURKOTUS_LAATIKKO := 0.86  # laatikko sylissä: kyynärpäät selvästi koukussa
const MUUTTO_KAVELY := 1.5  # m/s, jolla Walk-animaatio nopeudella 1 ei luista (villager.gd: nopeus / 1,6)
const MUUTTO_TUOLI_V := 0.68  # nojatuolin kantajien kävelynopeus (m/s)
const MUUTTO_MOPON_LAATIKKO := Vector3(0.4, 0.3, 0.34)
const MUUTTO_MASAN_LAATIKKO := Vector3(0.48, 0.36, 0.4)
const MUUTTO_TAKA := {true: 1.94, false: 2.52}  # auton keskeltä takapuskurin pintaan: Horizon, taksi (Mercedes W123, vetokoukku)
const MUUTTO_ETU := {true: 2.02, false: 2.22}  # auton keskeltä etupuskurin (taksissa kilven) pintaan (vehicles.gd)
const MUUTTO_KATTO := {true: 1.41, false: 1.44}  # katon yläpinta
const MUUTTO_TUOLI_Z := {true: 0.43, false: 0.86}  # nojatuolin paikka katolla (taksissa TAXI-kuvun takana)
const MUUTTO_SELKA_OTE_Y := Vector2(0.7, 0.78)  # Santun kämmenet selkänojan kyljillä tällä tuolin korkeudella
const MUUTTO_KASI_ALLA := 0.24  # Santun kämmenet näin olkapään alapuolella (kyynärvarsi lähes vaakasuorassa)
const MUUTTO_MASAN_OTE_Z := -0.345  # Masan kämmenet käsinojien alla etupään takana; sormenpäät etutolpan edessä (tuolin z)
const MUUTTO_KAMMEN_VARA := 0.006  # käden syvin piste jää näin kauas pinnasta (_muutto_sovita; kävely heiluttaa +-4 mm)
const MUUTTO_LEUKA_VARA := 0.12  # selkänojan yläreuna vähintään näin Santun leuan alapuolella (näkee tuolin yli)
const MUUTTO_KURKOTUS_MASA := 0.97  # Masa kantaa tuolin etupäätä lähes suorin käsin (kyynärpää n. 28° koukussa)
const MUUTTO_KURKOTUS_TUOLI := 0.95  # Santtu halaa selkänojaa (kyynärpää n. 36° koukussa), kun tuoli kallistuu Masan takia
const MUUTTO_KALLISTUS := [0.0, 4.0, 8.0, 12.0, 16.0, 20.0]  # tuolin kallistus etupää ylös (astetta), jos Masa ei muuten ylety
const MUUTTO_SORMET := ["index", "middle", "ring", "pinky"]
const MUUTTO_SORMI_R := 0.0085  # sormen luun alkuarvo pinnasta (puolet sormen paksuudesta); tarkennetaan verkosta
const MUUTTO_SORMI_RAKO := 0.005  # sormien paistetun verkon lähin piste näin kauas kannettavan pinnasta (kävelyn heilunta)
const MUUTTO_SORMET_KOKOON := 0.85  # lepoasennon harallisuudesta pois tämä osuus: sormet vierekkäin
const MUUTTO_SORMI_MAX := [1.35, 1.6, 1.15]  # tyvi-, keski- ja kärkinivelen suurin koukistus (rad, nivelet.gd FINGER)
const MUUTTO_SORMI_MIN := [-0.3, -0.2, -0.2]  # yliojennus lepoasennosta enintään (rad)
const MUUTTO_SORMI_RENTO := [0.12, 0.2, 0.12]  # koukistus, kun pintaa ei ole lähellä (rento sormi reunan yli)
const MUUTTO_ETUALA_MAX := 0.1  # kuva-alasta enintään tämä osuus lähellä olevaa seinää tai kylttiä (_muutto_etuala)
const MUUTTO_KULMAT := [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 48.0, -48.0]  # kuvakulman kierrot (astetta, _muutto_kuva)
const MUUTTO_KULMAT_LAAJA := [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0, 90.0, -90.0]  # kantokuvat
const MUUTTO_TAAKSE_LAAJA := [1.0, 1.25, 1.55]  # kantokuvat: auton katon tuoli kokonaan kuvaan tai seinä kauemmas
const MUUTTO_JYRKKYYS_LAAJA := [0.0, 10.0, 20.0]
const MUUTTO_IRTI_KORKEUDET := [0.09, 0.16, 0.25, 0.45, 0.8, 1.1, 1.4]  # _muutto_irti_seinasta: säteiden korkeudet maasta
const MUUTTO_OTSIKKO_KULMAT := [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0]
const MUUTTO_TAAKSE := [1.0, 1.25]  # kameran taaksevedot tiukasta rajauksesta (_muutto_kuva)
const MUUTTO_OTSIKKO_TAAKSE := [1.0, 1.4, 1.9, 2.5]  # otsikkokuvassa auto ja mopo mahtuvat kokonaan, kun kamera vetäytyy
const MUUTTO_JYRKKYYS := [0.0, 10.0]  # kameran lisäkallistus alas (astetta, _muutto_kuva): ylempää seinän ja auton yli
const MUUTTO_OTSIKKO_JYRKKYYS := [0.0, 10.0, -6.0]
const MUUTTO_OTSIKKO_ALA := Vector2(0.575, 0.765)  # otsikkokuvassa porukka nauhan (0,36-0,56) ja alaotsikon (0,775-) välissä
const MUUTTO_KUPLA := 0.15  # puhekuplan tila ankkurin yläpuolella (osuus ruudun korkeudesta, 2-3 riviä)
const MUUTTO_KESTO := 27.0  # välianimaation pituus vähintään (s, häivytykset mukana): lyhyt ajo pidentää loppua
const MUUTTO_HAIVYTYS := 1.1  # alun häivytys mustaan 0,5 s ja _end:n 0,6 s (kohtausten ulkopuolella)
const MUUTTO_OTSIKKO_MAX := 8.0  # otsikkokuvan pituus enintään (s): lyhyetkin ajot (taksi, asema) yltävät 25 s:iin
## Testikoukku (muutto): {"st", "hero", "santtu", "masa", "auto", "mopo", "kannettavat": {hahmon nimi: [esine, koko]},
## "tuoli", "tuoli_ote": {"lift", "kallistus", "zc", "zm", "yk", "leuka", "yla", "suhde", "ylettyy", "ik_s", "ik_m",
## "kosketus_s", "kosketus_m", "olka_heilunta"}, "kuvat": {kohtaus: {"kulma", "jyrkkyys", "taakse", "peitto", "piilossa", "etuala",
## "leikattu", "ulkona", "ehja", "seinalla", "pisteet"}}, "vaihe", "seina", "sx", "maali" (Talbotin korin materiaali), "piilotetut" (pelaajan omat
## solmut, jotka välianimaatio piilotti itse), "kesto" (suunniteltu pituus ilman testikohtien odotusta)}.
var muutto_cast := {}
var _muutto_ohi := false
var _muutto_napit := {}  # ohitusnäppäinten tila edellisellä ruudulla (_muutto_ohitus)
var _muutto_vl: Node3D = null  # Vaalan maailma (pinnan laji), ks. _muutto_vaala_solmu
var _muutto_maa_cb := Callable()  # cast "maa": oma maan pinta (valinnainen)
var _muutto_kesto := 0.0  # tähän asti ajettujen kohtausten pituus (s), ks. _muutto_ajo
var _muutto_piilotetut: Array = []  # pelaajan mopo ja kävelijä, jotka piilotettiin itse (ei hide_nodes-listassa)
var _muutto_ohje: Control = null  # ohitusvihje (hint_bar.gd compact) välianimaation ajan
var _muutto_haivytys: Tween = null  # alun häivytys mustasta (ohitettaessa pysäytetään ennen _end:iä)


## Muuttopäivä (luku 6 "Oma kämppä", docs/tarinarunko.md): sankari muuttaa Santun mökiltä Paapelista omaan kämppään
## Vaalassa. at = maailman piste maan pinnalla asunnon oven edessä (Vaalan ovilista, vaala.gd door_pos), out =
## vaakasuora yksikkövektori ovelta poispäin. cast: "pelaaja" (ulkonäkö), "santtu" (ulkonäkö), "masa" (ulkonäkö tai
## {} = Talbot ei valmis), "talbot" (bool), "kamppa" ("kiertotie", "gasthaus" tai "asema": alaotsikko) sekä valinnaiset
## "talbot_maali" (Horizonin Material; oletus pelaajan maalaama Horizon rikos/amikset.gd:stä, maalaamaton pohjamaalilla,
## _muutto_talbot_maali) ja "maa" (Callable: maailman piste -> näkyvä maan pinta; oletus maasto + Vaalan asfaltin tai
## soran nosto, kun Vaala on aktiivinen kartta).
## Talbot: Horizon perä ovelle päin, laatikoita takatilassa ja mummon nojatuoli kattotelineellä, Masa kantaa. Ilman
## Talbotia Vaalan taksi (kuski ratissa) toi Santun ja nojatuolin katolla, eikä Masaa ole. Kummassakin pelaajan mopo
## seinän vierellä muuttolaatikko tavaratelineellä. Kohtaukset (n. 25-30 s): yleiskuva; laatikot sisään (sankari mopon
## laatikon, Masa Talbotin); nojatuoli sisään (Santtu sylissä, Masa edessä takaperin); "Oma kämppä." oven edessä ja
## legendaarinen otsikko OMA KÄMPPÄ. Kamera rajataan laskemalla (_muutto_kuva: ei peittoa, toiminta ei talon tai katon
## takana, ei lähiseinää kuvassa, kulkuneuvot kokonaan kuvassa tai kokonaan poissa; otsikkokuvassa mieluiten kuvassa).
## Repliikin sivuhahmot siirretään irti seinistä (ovi voi olla syvennyksessä). Ohitus: interact,
## Esc tai Enter (vihje alakulmassa) vie suoraan loppuun. Pelaajan oma mopo ja kävelijä piilotetaan, jos ne näkyvät
## eivätkä ole hide_nodes-listassa (main.gd ei anna listaa), ja palautetaan ennen done:a. Lopuksi kaikki solmut pois
## (_end vapauttaa _props:n) ja done kerran.
## Testikohdat (test_pysayta): "muutto_alku", "muutto_laatikot", "muutto_tuoli", "muutto_repliikki", "muutto_otsikko".
func muuttopaiva(at: Vector3, out: Vector3, cast: Dictionary, done: Callable) -> void:
	_begin()
	_muutto_ohi = false
	_muutto_napit = {}
	_muutto_kesto = 0.0
	muutto_cast = {}
	_muutto_vl = _muutto_vaala_solmu()
	_muutto_maa_cb = cast.get("maa", Callable())
	_muutto_piilotetut = []
	var m := get_parent()
	var trip: Variant = m.get("mopo_trip") if m != null else null
	for n: Variant in [(trip as Node).get("mopo") if is_instance_valid(trip) and trip is Node else null, m.get("walker_out") if m != null else null]:
		if is_instance_valid(n) and n is Node3D and (n as Node3D).visible and not hide_nodes.has(n):
			_muutto_piilotetut.append(n)
	_muutto_ohje = MuuttoOhje.new()
	_muutto_ohje.name = "MuuttoOhje"
	_muutto_ohje.compact = true
	_fade.get_parent().add_child(_muutto_ohje)
	_fade.get_parent().move_child(_muutto_ohje, _fade.get_index())  # häivytys peittää vihjeen
	_muutto_ohje.set_text(Settings.cap("interact") + " Ohita")
	await _fade_to(1.0, 0.5)
	for n in hide_nodes + _muutto_piilotetut:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 50.0
	var ulos := Vector3(out.x, 0, out.z).normalized()
	# Lavastus: -Z ovelle päin (+X oikealle ovelle katsoen), origo at:ssa, ovi z = -dw (seinä mitataan säteellä).
	var st := _farm_stage(at, -ulos, func(p: Vector3) -> Vector3: return _muutto_maa(p))
	var g: Node3D = st.g
	var og: Callable = st.on_ground
	var bubble: Label3D = st.bubble
	var dw := _muutto_seina(at, ulos)
	var talbot: bool = cast.get("talbot", false)
	var masa_look: Dictionary = cast.get("masa", {})
	var pl_look: Dictionary = cast.get("pelaaja", {})
	if pl_look.is_empty():
		pl_look = Looks.player()
	var lay := _muutto_paikat(g, talbot)
	var sx: float = lay.sx
	var auto_p: Vector3 = lay.auto
	var taka_z: float = auto_p.z - float(MUUTTO_TAKA[talbot])  # takapuskuri
	var mopo_p: Vector3 = lay.mopo
	# Auto perä ovelle päin (auton +Z = lavastuksen -Z), nojatuoli kattotelineellä selkä menosuuntaan.
	var auto := Node3D.new()
	auto.name = "MuuttoAuto"
	g.add_child(auto)
	auto.position = og.call(auto_p)
	auto.rotation.y = PI
	var katto: float = MUUTTO_KATTO[talbot]
	var maali: Material = null
	if talbot:
		maali = _muutto_talbot_maali(cast)
		Vehicles.horizon(auto, Color.WHITE, "VAA-104", maali)
		# Takatilassa ja takapenkillä laatikoita (näkyvät lasien läpi vyölinjan yläpuolella).
		for b: Array in [[Vector3(0.46, 0.42, 0.4), Vector3(-0.31, 0.68, 1.3), 4.0], [Vector3(0.44, 0.4, 0.38), Vector3(0.27, 0.68, 1.34), -6.0],
				[Vector3(0.42, 0.4, 0.36), Vector3(0.3, 0.62, 0.55), 8.0]]:
			var lb := MuuttoProps.muuttolaatikko(b[0])
			lb.position = b[1]
			lb.rotation.y = deg_to_rad(b[2])
			auto.add_child(lb)
	else:
		Vehicles.taxi(auto, "")
		Vehicles.kuski(auto, "mercedes")
	var tuoli_z: float = MUUTTO_TUOLI_Z[talbot]
	var jalka_z := 0.27 + MuuttoProps.TUOLI_JALKA * sin(deg_to_rad(6.0))  # jalkojen alapäät harittavat 6°
	var teline := MuuttoProps.kattoteline(1.32, [tuoli_z - jalka_z, tuoli_z + jalka_z])
	teline.position = Vector3(0, katto, 0)
	auto.add_child(teline)
	var katto_tuoli := MuuttoProps.nojatuoli()
	katto_tuoli.position = Vector3(0, katto + MuuttoProps.TELINE_Y, tuoli_z)
	katto_tuoli.rotation.y = PI  # istuin auton perään päin, selkänoja ajoviimaa vasten
	auto.add_child(katto_tuoli)
	var hihnat := Node3D.new()
	auto.add_child(hihnat)
	var noja_y := katto + MuuttoProps.TELINE_Y + MuuttoProps.TUOLI_KASINOJA_Y + 0.004
	var nx := MuuttoProps.TUOLI_KASINOJA_X + MuuttoProps.TUOLI_KASINOJA_W * 0.5 + 0.004
	for dz: float in [-0.13, 0.15]:
		var z: float = tuoli_z + dz
		MuuttoProps.hihna(hihnat, [Vector3(-0.64, katto + 0.06, z), Vector3(-nx, noja_y, z), Vector3(nx, noja_y, z),
			Vector3(0.64, katto + 0.06, z)], 0.035, Color(0.95, 0.5, 0.08), Vector3.BACK, true)
	# Mopo seinän vierellä kyljittäin, keula poispäin ovesta, keskijalalla; laatikko telineellä kumiköysin.
	var mopo := Node3D.new()
	mopo.name = "MuuttoMopo"
	g.add_child(mopo)
	mopo.position = og.call(mopo_p)
	mopo.rotation.y = sx * PI / 2.0  # keula -sx X:ään, teline (+Z) oven puolelle
	var Mopo: GDScript = load("res://scripts/mopo.gd")
	Mopo.build_model(mopo, "pappa", Mopo.MopoMalli.PUNAINEN, {"tuki": true})
	var teline_y := 0.836
	var mopo_laatikko := MuuttoProps.muuttolaatikko(MUUTTO_MOPON_LAATIKKO)
	mopo_laatikko.position = Vector3(0, teline_y, 0.68)
	mopo.add_child(mopo_laatikko)
	var koydet := Node3D.new()
	mopo.add_child(koydet)
	var lx := MUUTTO_MOPON_LAATIKKO.x * 0.5 + 0.005
	var ly := teline_y + MUUTTO_MOPON_LAATIKKO.y + 0.006
	for dz: float in [-0.085, 0.085]:
		var z: float = 0.68 + dz
		MuuttoProps.kumikoysi(koydet, [Vector3(-0.15, 0.82, z), Vector3(-lx, teline_y + 0.12, z), Vector3(-lx + 0.02, ly, z),
			Vector3(lx - 0.02, ly, z), Vector3(lx, teline_y + 0.12, z), Vector3(0.15, 0.82, z)], Color(0.62, 0.1, 0.08))
	var teline_l: Vector3 = g.to_local(mopo.to_global(Vector3(0, 1.0, 0.68)))
	# Hahmot: sankari mopon seinän puolella laatikon takana (kasvot kameraan, laatikko näkyy), Santtu auton oven
	# puoleisella kyljellä, Masa auton perällä.
	var ovi := Vector3(0, 0, -dw)
	# Oven seudun näkyvät verkot (ikkunat, kynnyslaatta, seinälaudat): hahmot irti niistä (_muutto_irti_seinasta).
	var verkot_ovi := _muutto_verkot(st.tg.call(ovi), 8.0)
	var hero_p0 := Vector3(teline_l.x + sx * 0.1, 0, teline_l.z - 0.62)
	var hero := _farm_person(st, pl_look, hero_p0, teline_l, true)
	hero.name = "Sankari"
	var san := _farm_person(st, cast.get("santtu", {}), Vector3(auto_p.x - sx * 1.35, 0, auto_p.z - 0.2), ovi + Vector3(0, 0, 1.5))
	san.name = "Santtu"
	var masa: Node3D = null
	if talbot and not masa_look.is_empty():
		masa = _farm_person(st, masa_look, Vector3(auto_p.x - sx * 0.55, 0, taka_z - 0.55), ovi)
		masa.name = "Masa"
	# Otteet lasketaan valmiiksi mustassa (paistettu verkko askelsyklin vaiheissa on raskas), käyttöön kohtauksissa.
	var ote_h := _muutto_laatikko_ote(hero, MUUTTO_MOPON_LAATIKKO)
	var ote_m := _muutto_laatikko_ote(masa, MUUTTO_MASAN_LAATIKKO) if masa != null else {}
	var ote := _muutto_tuoli_ote(san, masa)
	muutto_cast = {"st": st, "hero": hero, "santtu": san, "masa": masa, "auto": auto, "mopo": mopo, "kannettavat": {},
		"tuoli": null, "tuoli_ote": ote, "kuvat": {}, "vaihe": "alku", "seina": dw, "sx": sx, "maali": maali,
		"piilotetut": _muutto_piilotetut.duplicate()}
	# Kulkuneuvojen laatikot (auton avaruudessa +Z = perä, katolla tuoli; mopon keula -Z): rajaus ja "kokonaan tai ei
	# ollenkaan kuvassa" -ehto (_muutto_leikattu).
	var auto_pts := _muutto_kulmat(auto, Vector3(-0.9, 0, -float(MUUTTO_ETU[talbot])), Vector3(0.9, katto + 1.0, float(MUUTTO_TAKA[talbot])))
	var mopo_pts := _muutto_kulmat(mopo, Vector3(-0.35, 0, -0.75), Vector3(0.35, 1.35, 0.9))
	var tuoli_pts := _muutto_kulmat(katto_tuoli, Vector3(-0.4, 0, -0.45), Vector3(0.4, MuuttoProps.tuoli_korkeus(), 0.47))
	var ovi_pts := [st.tg.call(ovi + Vector3(-0.7, 0, 0)), st.tg.call(ovi + Vector3(0.7, 0, 0)), st.tg.call(ovi + Vector3(-0.7, 2.7, 0)),
		st.tg.call(ovi + Vector3(0.7, 2.7, 0))]

	# 1) Yleiskuva mopon puolelta edestä: ovi, auto, tuoli katolla ja mopo laatikoineen. Hidas ajo lähemmäs.
	var pts_a: Array = ovi_pts + auto_pts + mopo_pts
	for ch: Node3D in [hero, san, masa]:
		if ch != null:
			pts_a.append_array(_muutto_hahmo_pts(ch))
	var dir_a: Vector3 = g.global_basis * Vector3(sx * 0.42, -0.3, -1.0).normalized()
	var look_a: Vector3 = st.tg.call(Vector3(sx * 0.8, 1.0, 1.0))
	var k_a1 := _muutto_kuva("alku", look_a, dir_a, pts_a, [], 0.1)
	var k_a2 := _muutto_kuva("alku", look_a, dir_a, pts_a, [], 0.04)
	_face(san, ovi + Vector3(0, 0, 0.5))
	if masa != null:
		masa.play("Idle_Talking", 0.2)
	hero.play("Interact", 0.2)  # irrottaa kumiköysiä
	_muutto_haivytys = _tween()
	_muutto_haivytys.tween_property(_fade, "color:a", 0.0, 0.8)
	if not await _muutto_ajo(5.0, func(s: float) -> void:
			var e := smoothstep(0.0, 1.0, s / 5.0)
			_cam.global_position = (k_a1[0] as Vector3).lerp(k_a2[0], e)
			_cam.look_at((k_a1[1] as Vector3).lerp(k_a2[1], e), Vector3.UP), "muutto_alku", 0.55):
		await _muutto_loppu(st, done)
		return

	# 2) Laatikot sisään: sankari ottaa mopon laatikon telineeltä (köydet pois) ja kantaa sen ovelle, Masa Talbotin
	# takaa toisen perässä ("Talbot veti kuorman ku juna!"). Kamera auton puolelta seinän vierestä: kasvot näkyvät.
	muutto_cast.vaihe = "laatikot"
	mopo_laatikko.visible = false
	koydet.visible = false
	var kantajat := []  # [hahmo, laatikko, paikka hahmon avaruudessa, polku, viive, nopeus]
	# Suoraan ovelle mopon seinän puolelta; pysähtyy kynnyslaatan ja seinän eteen (laatikko 0,55 m vartalon edessä).
	var p_hero := [hero_p0, _muutto_irti_seinasta(g, Vector3(-sx * 0.3, 0, -dw + 0.85), Vector3(0.25, 0.9, 0.55), verkot_ovi)]
	hero.position = og.call(p_hero[0])
	_face(hero, p_hero[1])
	hero.play("Walk", 0.1, 0.9 / MUUTTO_KAVELY)
	_muutto_ik(hero, ote_h.ik)
	var lh := MuuttoProps.muuttolaatikko(MUUTTO_MOPON_LAATIKKO)
	g.add_child(lh)
	kantajat.append([hero, lh, ote_h.paikka, p_hero, 0.0, 0.9])
	muutto_cast.kannettavat[hero.name] = [lh, MUUTTO_MOPON_LAATIKKO]
	var p_masa := []
	if masa != null:
		p_masa = [Vector3(auto_p.x - sx * 0.45, 0, taka_z - 0.45),
			_muutto_irti_seinasta(g, Vector3(sx * 0.4, 0, -dw + 1.05), Vector3(0.3, 0.9, 0.55), verkot_ovi)]
		masa.position = og.call(p_masa[0])
		_face(masa, p_masa[1])
		masa.play("Walk", 0.1, 1.05 / MUUTTO_KAVELY)
		_muutto_ik(masa, ote_m.ik)
		var lm := MuuttoProps.muuttolaatikko(MUUTTO_MASAN_LAATIKKO)
		g.add_child(lm)
		kantajat.append([masa, lm, ote_m.paikka, p_masa, 0.55, 1.05])
		muutto_cast.kannettavat[masa.name] = [lm, MUUTTO_MASAN_LAATIKKO]
	san.position = og.call(Vector3(auto_p.x - sx * 1.3, 0, auto_p.z + 0.4))
	_face(san, og.call(auto_p) + Vector3(0, 0, -0.3))
	san.play("Interact", 0.2)  # irrottaa tuolin hihnoja
	var kesto_b := 0.0
	for k: Array in kantajat:
		kesto_b = maxf(kesto_b, float(k[4]) + _muutto_pituus(k[3]) / float(k[5]))
	kesto_b = minf(kesto_b, _muutto_pituus(p_hero) / 0.9 + 0.25)  # leikkaus, kun sankari on ovella (Masa vielä tulossa)
	if masa != null:
		kesto_b = maxf(kesto_b, 0.6 + _puhekesto(3.0, "Masa", MUUTTO_MASA))
	var pts_b := []
	var kupla_b := []
	for k: Array in kantajat:
		for p: Vector3 in [k[3][0], k[3][k[3].size() - 1]]:
			var gp: Vector3 = st.tg.call(p)
			pts_b.append_array([gp, gp + Vector3.UP * 1.95, gp + Vector3.UP * 1.0 + g.global_basis.x * 0.35,
				gp + Vector3.UP * 1.0 - g.global_basis.x * 0.35])
	for p: Vector3 in p_masa:
		kupla_b.append(st.tg.call(p) + Vector3.UP * 2.1)
	if masa != null:
		pts_b.append_array(tuoli_pts)  # Masa lähtee Talbotin perästä katon tuolin alta: tuoli kokonaan kuvaan
	var dir_b: Vector3 = g.global_basis * Vector3(-sx * 0.92, -0.14, 0.36).normalized()
	var look_b: Vector3 = st.tg.call(Vector3(-sx * 0.6, 1.0, 0.2))
	var k_b := _muutto_kuva("laatikot", look_b, dir_b, pts_b, [_muutto_hahmo_pts(san), auto_pts], 0.06, Vector2(0.5, 0.5), kupla_b,
		[], Vector2(-1, -1), [tuoli_pts], false, MUUTTO_KULMAT_LAAJA, MUUTTO_TAAKSE_LAAJA, MUUTTO_JYRKKYYS_LAAJA)
	var tick_b := func(s: float) -> void:
		for k: Array in kantajat:
			var ch: Node3D = k[0]
			var u := clampf((s - float(k[4])) * float(k[5]) / _muutto_pituus(k[3]), 0.0, 1.0)
			_walk_path(st, ch, k[3], u)
			if u >= 1.0 and ch.current() == "Walk":
				ch.play("Idle", 0.2)
			_muutto_kanna(ch, k[1], k[2])
		var e := smoothstep(0.0, 1.0, s / maxf(kesto_b, 0.1))
		_cam.global_position = (k_b[0] as Vector3).lerp((k_b[1] as Vector3).lerp(k_b[0], 0.95), e)
		_cam.look_at(k_b[1], Vector3.UP)
		if masa != null:
			bubble.global_position = masa.global_position + Vector3.UP * 2.1
			if s >= 0.6 and bubble.text == "":
				bubble.voice = "muu"
				bubble.text = "Masa: " + MUUTTO_MASA
	if not await _muutto_ajo(kesto_b, tick_b, "muutto_laatikot", 0.55):
		await _muutto_loppu(st, done)
		return
	bubble.text = ""

	# 3) Nojatuoli sisään: sankari on jo sisällä. Santtu kantaa tuolia sylissä selkänoja vatsaa vasten, kämmenet
	# selkänojan kyljillä; Masa (jos mukana) kantaa etupäästä takaperin kävellen, kämmenet käsinojien alla. Kamera mopon
	# puolelta seinän vierestä.
	muutto_cast.vaihe = "tuoli"
	hero.visible = false
	for k: Array in kantajat:
		_muutto_irti(k[0])
		(k[1] as Node3D).visible = false
	katto_tuoli.visible = false
	hihnat.visible = false
	var tuoli := MuuttoProps.nojatuoli()
	g.add_child(tuoli)
	muutto_cast.tuoli = tuoli
	san.play("Walk", 0.1, MUUTTO_TUOLI_V / MUUTTO_KAVELY)
	_muutto_ik(san, ote.ik_s)
	if masa != null:
		masa.play("Walk", 0.1, -MUUTTO_TUOLI_V / MUUTTO_KAVELY)  # takaperin: tuolin etupää edellä ovelle
		_muutto_ik(masa, ote.ik_m)
	var lift: float = ote.lift
	var zc: float = ote.zc
	var zm: float = ote.zm  # Masan juuri Santun avaruudessa
	var kallistus := Basis(Vector3.RIGHT, float(ote.kallistus))  # tuolin etupää ylös (Masan ote)
	var keula := -(zc + MuuttoProps.TUOLI_KASINOJA_Z0 - MuuttoProps.TUOLI_KASINOJA_W * 0.5)  # tuolin etureuna Santun edessä
	if masa != null:
		keula = -zm + 0.25  # Masan selkä
	var s0 := Vector3(auto_p.x - sx * 1.35, 0, taka_z + 0.25)
	# Kantoporukan etureuna (Masan selkä tai tuolin etureuna) ovella, irti kynnyksestä ja seinästä (takaperin kävelevän
	# Masan kantapäät ulottuvat selän taakse).
	var e_keula := _muutto_irti_seinasta(g, Vector3(sx * 0.12, 0, -dw + 0.75), Vector3(0.45, 0.9, 0.2), verkot_ovi)
	var kulku := Vector3(e_keula.x - s0.x, 0, e_keula.z - s0.z).normalized()
	s0 = s0 - kulku * maxf(keula - 1.2, 0.0)  # pitkä kantoporukka (Masa edessä) aloittaa auton kyljestä
	var e0 := e_keula - kulku * keula
	var kb := Basis.looking_at(kulku, Vector3.UP)  # -Z = kulkusuunta: tuolin etupuoli ja Santun katse
	var aseta_c := func(u: float) -> void:
		var p := s0.lerp(e0, u)
		san.position = og.call(p)
		san.basis = kb
		tuoli.transform = Transform3D(kb * kallistus, san.position + kb * Vector3(0, lift, zc))
		if masa != null:
			masa.position = og.call(p + kb * Vector3(0, 0, zm))
			masa.basis = kb * Basis(Vector3.UP, PI)
			# Kantajien maan korkeusero: tuoli on noston verran Santun maan yllä, Masan kädet seuraavat tuolia.
			_muutto_ik(masa, ote.ik_m, Vector3(0, san.position.y - masa.position.y, 0), false)
	aseta_c.call(0.0)
	var kesto_c := maxf(s0.distance_to(e0) / MUUTTO_TUOLI_V, 4.6)
	var pts_c := []
	var kupla_c := []
	for u: float in [0.0, 1.0]:
		var p: Vector3 = st.tg.call(s0.lerp(e0, u))
		var f: Vector3 = g.global_basis * kulku
		for q: Vector3 in [p, p + Vector3.UP * 1.95, p + f * (-zc + 0.45) + Vector3.UP * lift, p + f * (-zc + 0.45) + Vector3.UP * (lift + 0.95)]:
			pts_c.append(q)
		kupla_c.append(p + Vector3.UP * 2.15)
		if masa != null:
			var pm := p + f * -zm
			pts_c.append_array([pm, pm + Vector3.UP * 1.95])
		# Tuolin nurkat jalkoineen alussa ja lopussa (kallistettu tuoli; Santtu yksin kuvataan edestä, jalat lähellä alareunaa).
		aseta_c.call(u)
		for i in 8:
			pts_c.append(tuoli.to_global(Vector3(0.38 if i & 1 else -0.38, MuuttoProps.tuoli_korkeus() if i & 2 else 0.0,
				0.47 if i & 4 else -0.4)))
	aseta_c.call(0.0)
	var dir_c: Vector3 = g.global_basis * Vector3(sx * 0.9, -0.16, 0.42).normalized()
	var look_c: Vector3 = st.tg.call((s0 + e0) * 0.5 + Vector3(0, 1.0, 0))
	var k_c := _muutto_kuva("tuoli", look_c, dir_c, pts_c, [mopo_pts, auto_pts], 0.06, Vector2(0.5, 0.5), kupla_c, [], Vector2(-1, -1),
		[mopo_pts], false, MUUTTO_KULMAT_LAAJA, MUUTTO_TAAKSE_LAAJA, MUUTTO_JYRKKYYS_LAAJA)
	bubble.voice = "santtu"
	var tick_c := func(s: float) -> void:
		aseta_c.call(clampf(s / kesto_c, 0.0, 1.0))
		_cam.global_position = (k_c[0] as Vector3).lerp((k_c[1] as Vector3).lerp(k_c[0], 0.94), smoothstep(0.0, 1.0, s / kesto_c))
		_cam.look_at(k_c[1], Vector3.UP)
		bubble.global_position = san.global_position + Vector3.UP * 2.15
		if s >= 0.5 and bubble.text == "":
			bubble.text = "Santtu: " + MUUTTO_SANTTU
	if not await _muutto_ajo(maxf(kesto_c, Sfx.voice_length("santtu", MUUTTO_SANTTU) + VOICE_TAIL + 0.5), tick_c, "muutto_tuoli", 0.5):
		await _muutto_loppu(st, done)
		return
	bubble.text = ""

	# 4) "Oma kämppä.": tavarat sisällä, sankari oven edessä kasvot ulos, Santtu ja Masa vierellä hieman takana.
	muutto_cast.vaihe = "repliikki"
	_muutto_irti(san)
	tuoli.visible = false
	hero.visible = true
	_muutto_irti(hero)
	# Idle_Talking: takajalan kantapää n. 0,35 m juuren takana (mitattu läpimenosta Kiertotie 3:n kynnyslaattaan).
	hero.position = og.call(_muutto_irti_seinasta(g, ovi + Vector3(0, 0, 1.2), Vector3(0.3, 0.9, 0.32), verkot_ovi))
	_face(hero, hero.position + Vector3(sx * 0.15, 0, 1.0))
	hero.play("Idle_Talking", 0.0)
	san.position = og.call(_muutto_irti_seinasta(g, ovi + Vector3(sx * 1.1, 0, 1.0), Vector3(0.3, 0.9, 0.25), verkot_ovi))
	_face(san, san.position + Vector3(-sx * 0.6, 0, 1.0))  # kohti oven edustaa kuten ennen (n. 30°)
	san.play("Idle", 0.0)
	if masa != null:
		_muutto_irti(masa)
		masa.position = og.call(_muutto_irti_seinasta(g, ovi + Vector3(-sx * 1.1, 0, 1.05), Vector3(0.32, 0.9, 0.28), verkot_ovi))
		_face(masa, masa.position + Vector3(sx * 0.6, 0, 1.0))
		masa.play("Idle", 0.0)
	var muut := [_muutto_hahmo_pts(san)]
	if masa != null:
		muut.append(_muutto_hahmo_pts(masa))
	var hp: Vector3 = hero.global_position
	var hb := g.global_basis
	var pts_d := [hp + Vector3.UP * 1.98, hp + Vector3.UP * 1.05 + hb.x * 0.32, hp + Vector3.UP * 1.05 - hb.x * 0.32]
	_cam.fov = 40.0
	var k_d := _muutto_kuva("repliikki", hp + Vector3.UP * 1.5, hb * Vector3(sx * 0.2, -0.05, -1.0).normalized(), pts_d, muut, 0.08,
		Vector2(0.5, 0.42), [hp + Vector3.UP * 2.05])
	bubble.voice = "pelaaja"
	bubble.global_position = hp + Vector3.UP * 2.05
	bubble.text = "%s: %s" % [ArkiRepliikit.nimi("pelaaja"), MUUTTO_PELAAJA]
	var kesto_d := maxf(2.8, Sfx.voice_length("pelaaja", MUUTTO_PELAAJA) + VOICE_TAIL)
	# Lyhyt ajo (taksi, lyhyet matkat): vajeesta osa repliikin jälkeiseksi tauoksi, loput otsikkokuvaan.
	var vaje := maxf(0.0, MUUTTO_KESTO - MUUTTO_HAIVYTYS - _muutto_kesto - kesto_d - 4.2)
	kesto_d += minf(vaje * 0.3, 1.2)
	if not await _muutto_ajo(kesto_d, func(s: float) -> void:
			_cam.global_position = (k_d[0] as Vector3).lerp((k_d[1] as Vector3).lerp(k_d[0], 0.95), s / kesto_d)
			_cam.look_at(k_d[1], Vector3.UP), "muutto_repliikki", 0.6):
		await _muutto_loppu(st, done)
		return
	bubble.text = ""
	hero.play("Idle", 0.3)

	# 5) Legendaarinen hetki: kamera vetäytyy ja nousee; porukka oven edessä otsikkonauhan ja alaotsikon välissä
	# (MUUTTO_OTSIKKO_ALA), talo yläpuolella nauhan takana ja yllä, kulkuneuvot sivuilla (eivät saa peittää porukkaa).
	# Otsikko tulee, kun kamera on lähtenyt liikkeelle (ei peitä lähikuvan kasvoja).
	muutto_cast.vaihe = "otsikko"
	var d0 := _cam.global_position
	var l0: Vector3 = k_d[1]
	var porukka := []
	for ch: Node3D in [hero, san, masa]:
		if ch != null:
			porukka.append_array(_muutto_hahmo_pts(ch))
	_cam.fov = 50.0
	var k_e := _muutto_kuva("otsikko", st.tg.call(ovi + Vector3(0, 1.0, 1.1)), hb * Vector3(sx * 0.12, -0.22, -1.0).normalized(),
		porukka, [auto_pts, mopo_pts], 0.2, Vector2(0.5, 0.5), [], [], MUUTTO_OTSIKKO_ALA, [auto_pts, mopo_pts], true,
		MUUTTO_OTSIKKO_KULMAT, MUUTTO_OTSIKKO_TAAKSE, MUUTTO_OTSIKKO_JYRKKYYS)
	_cam.fov = 40.0
	var ala_teksti: String = MUUTTO_ALA.get(cast.get("kamppa", ""), "")
	var kesto_e := clampf(MUUTTO_KESTO - MUUTTO_HAIVYTYS - _muutto_kesto, 4.2, MUUTTO_OTSIKKO_MAX)
	muutto_cast.kesto = _muutto_kesto + kesto_e + MUUTTO_HAIVYTYS
	if not await _muutto_ajo(kesto_e, func(s: float) -> void:
			var e := smoothstep(0.0, 1.0, minf(s / 3.2, 1.0))
			_cam.fov = lerpf(40.0, 50.0, e)
			_cam.global_position = d0.lerp(k_e[0], e)
			_cam.look_at(l0.lerp(k_e[1], e), Vector3.UP)
			if s >= 0.9 and _title.text == "":
				_farm_title("OMA KÄMPPÄ", ala_teksti)
				_band.visible = true, "muutto_otsikko", 0.85):
		await _muutto_loppu(st, done)
		return
	await _muutto_loppu(st, done)


## Muuttopäivän loppu (myös ohitettaessa): kupla ja ohitusvihje pois, alun häivytys pysäytetään (nopea ohitus ei
## kilpaile _end:in häivytyksen kanssa), _end vapauttaa kaikki solmut (_props). Kamera, tila ja itse piilotetut pelaajan
## solmut palautetaan ennen done:a (done kerran); otsikon koko vasta _end:in jälkeen (_end tyhjentää otsikon).
func _muutto_loppu(st: Dictionary, done: Callable) -> void:
	var b: Label3D = st.get("bubble")
	if b != null and is_instance_valid(b):
		b.text = ""
	if _muutto_haivytys != null and _muutto_haivytys.is_valid():
		_muutto_haivytys.kill()
	_muutto_haivytys = null
	if is_instance_valid(_muutto_ohje):
		_muutto_ohje.set_text("")  # hint_bar.gd häivyttää itse
	await _end(func() -> void:
		_cam.fov = 50.0
		muutto_cast = {}
		_muutto_ohi = false
		_muutto_napit = {}
		_muutto_kesto = 0.0
		_muutto_vl = null
		_muutto_maa_cb = Callable()
		for n: Variant in _muutto_piilotetut:
			if is_instance_valid(n):
				(n as Node3D).visible = true
		_muutto_piilotetut = []
		if is_instance_valid(_muutto_ohje):
			_muutto_ohje.queue_free()
		_muutto_ohje = null
		done.call())
	_title.add_theme_font_size_override("font_size", 150)


## Kohtauksen ajo: tick(s) joka ruutu sec sekuntia (s = kulunut aika; testikohdan odotus ei kuluta aikaa, ruudun
## askel enintään 0,1 s, ettei hidas ruutu hyppää), testikohta kohta osuuden hetki kohdalla. Palauttaa false, jos
## pelaaja ohitti (interact, Esc tai Enter).
func _muutto_ajo(sec: float, tick: Callable, kohta := "", hetki := 0.5) -> bool:
	var s := 0.0
	var odotettu := kohta == ""
	while true:
		if _muutto_ohitus():
			return false
		tick.call(minf(s, sec))
		if not odotettu and s >= sec * hetki:
			odotettu = true
			await _testikohta(kohta)
		if s >= sec:
			break
		await get_tree().process_frame
		s += minf(get_process_delta_time() / maxf(Engine.time_scale, 0.001), 0.1)
	_muutto_kesto += sec
	return true


## Ohitus: interact, Esc tai Enter painettu tällä ruudulla. Tila verrataan omaan edelliseen ruutuun (is_action_just_pressed
## ei näe painallusta, joka alkaa ja päättyy saman await-välin sisällä, esim. testin Input.action_press).
func _muutto_ohitus() -> bool:
	if not _muutto_ohi:
		for a: String in ["interact", "ui_cancel", "ui_accept"]:
			var nyt := Input.is_action_pressed(a)
			if (nyt and not bool(_muutto_napit.get(a, true))) or Input.is_action_just_pressed(a):
				_muutto_ohi = true
			_muutto_napit[a] = nyt
	return _muutto_ohi


## Vaalan maailma (vaala.gd), jos Vaala on mopo_tripin aktiivinen kartta (alue "vaala"): mopo_trip.world (vain luetaan
## pinnan laji). Ei mopo_trip.vaala:a: se on laiska ja rakentaisi Vaalan (n. 18 s), jos ollaan muualla.
func _muutto_vaala_solmu() -> Node3D:
	var m := get_parent()
	var trip: Variant = m.get("mopo_trip") if m != null else null
	if not is_instance_valid(trip) or not trip is Node or (trip as Node).get("alue") != "vaala":
		return null
	var vl: Variant = (trip as Node).get("world")
	if is_instance_valid(vl) and vl is Node3D and (vl as Node3D).is_inside_tree() and (vl as Node3D).has_method("drive_code"):
		return vl
	return null


## Talbotin korin materiaali: cast "talbot_maali", muuten pelaajan maalaama Horizon (rikos/amikset.gd: maali-kuva
## ja sen materiaali _mat, luodaan _tekstuuri():lla); pohjamaali vain, jos Horizonia ei ole maalattu.
func _muutto_talbot_maali(cast: Dictionary) -> Material:
	var maali: Material = cast.get("talbot_maali", null)
	if maali != null:
		return maali
	var m := get_parent()
	var am: Variant = m.call("rikos_osa", "amikset") if m != null and m.has_method("rikos_osa") else null
	if is_instance_valid(am) and am is Object and (am as Object).get("maali") != null and (am as Object).has_method("_tekstuuri"):
		(am as Object).call("_tekstuuri")
		var mat: Variant = (am as Object).get("_mat")
		if mat is Material:
			return mat
	return MuuttoMaali.materiaali(ImageTexture.create_from_image(MuuttoMaali.pohja()))


## Näkyvä maan pinta pisteen kohdalla: maaston törmäyskerros (Terrain.COLLISION_LAYER, ei talojen kattoja eikä
## portaita) ja Vaalassa asfaltin tai soran nosto maaston päällä (vaala.gd LIFT_ASPHALT, LIFT_GRAVEL; pinnan laji
## drive_code:sta). Pihan asfaltti on piirretty maaston yläpuolelle ilman törmäystä: ilman nostoa jalat uppoaisivat.
## cast "maa" korvaa tämän.
func _muutto_maa(p: Vector3) -> Vector3:
	if _muutto_maa_cb.is_valid():
		return _muutto_maa_cb.call(p)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p - Vector3.UP * 6.0, MuuttoMaasto.COLLISION_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var y: float = (hit.position as Vector3).y if not hit.is_empty() else p.y
	if is_instance_valid(_muutto_vl):
		var c: int = _muutto_vl.drive_code(_muutto_vl.to_local(Vector3(p.x, y, p.z)))
		if c == int(_muutto_vl.ROAD):
			y += float(_muutto_vl.LIFT_ASPHALT)
		elif c == int(_muutto_vl.SHOULDER):
			y += float(_muutto_vl.LIFT_GRAVEL)
	return Vector3(p.x, y, p.z)


## Seinän etäisyys at:sta ovelle päin (säde 1,2 m korkeudella, muut kuin maasto ja liikkuvat kappaleet); oletus 2,2 m.
func _muutto_seina(at: Vector3, ulos: Vector3) -> float:
	var o := at + Vector3.UP * 1.2
	var q := PhysicsRayQueryParameters3D.create(o, o - ulos * 6.0, 0xFFFFFFFF & ~MuuttoMaasto.COLLISION_LAYER)
	var ex: Array[RID] = []
	for i in 4:
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return 2.2
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
			ex.append(hit.rid)
			continue
		return clampf(o.distance_to(hit.position), 0.8, 5.0)
	return 2.2


## Hahmon paikka p (näyttämön paikallinen, +Z ulos ovelta) siirrettynä ulospäin 5 cm kerrallaan (enintään 2 m), kunnes
## vartalon laatikko (puolikoko half, varaa 0,1 m) ei osu törmäyskappaleisiin (_muutto_vapaa) eikä talon näkyviin osiin,
## joilla ei ole törmäystä (ikkunan puitteet, lasit ja ikkunalaudat seinän pinnassa, kynnyslaatta): säteet 1 m edestä
## kohti taloa hahmon leveydeltä (-half.x, 0, half.x) korkeuksilta MUUTTO_IRTI_KORKEUDET, osuma alle half.z + 0,1 m
## päässä p:stä = ei vapaa (_muutto_seina_osuma: maan ja laatan yläpinta ohitetaan). Alimmat säteet (alle 0,3 m) eivät
## katso maaston laattoja ja teiden kaistaleita (meta "draped"): niiden reunat eivät ole seiniä. Jos verkoista vapaata
## paikkaa ei löydy 2 m:n matkalta, ensimmäinen törmäyskappaleista vapaa paikka. Esim. Kiertotie 3:n ovi on 0,9 m
## syvässä syvennyksessä ja kynnyslaatta ulottuu 0,5 m seinän eteen; Santun selkä kääntyy oven puoleen n. 30°.
func _muutto_irti_seinasta(g: Node3D, p: Vector3, half: Vector3, verkot: Array = []) -> Vector3:
	var b := g.global_basis
	var sisaan := (b * Vector3(0, 0, -1)).normalized()
	var sivu := (b * Vector3(1, 0, 0)).normalized()
	var matalat := verkot.filter(func(v: Array) -> bool: return not (v[0] as Node).has_meta("draped"))
	var fys := Vector3.INF
	for i in 41:
		var q := p + Vector3(0, 0, i * 0.05)
		var w := g.to_global(Vector3(q.x, 0, q.z))
		w.y = _muutto_maa(w).y
		if not _muutto_vapaa(w + Vector3.UP * (half.y + 0.15), b, half + Vector3(0.1, 0, 0.1)):
			continue
		if fys == Vector3.INF:
			fys = Vector3(q.x, 0, q.z)
		var vapaa := true
		for dx: float in [-half.x, 0.0, half.x]:
			for h: float in MUUTTO_IRTI_KORKEUDET:
				var o := w + sivu * dx + Vector3.UP * h - sisaan * 1.0
				if _muutto_seina_osuma(o, sisaan, 1.0 + half.z + 0.1, matalat if h < 0.3 else verkot) < INF:
					vapaa = false
					break
			if not vapaa:
				break
		if B.diag() and i == 0:
			_muutto_irti_loki(w, sivu, sisaan, half, verkot, matalat)
		if vapaa:
			if B.diag():
				print("MUUTTO irti seinästä %s -> %s (%d askelta, %d verkkoa, %d matalaa)" % [p, Vector3(q.x, 0, q.z), i,
					verkot.size(), matalat.size()])
			return Vector3(q.x, 0, q.z)
	return fys if fys != Vector3.INF else Vector3(p.x, 0, p.z + 2.0)


## Vianetsintä (B.diag): _muutto_irti_seinasta:n säteiden lähimmät seinäosumat alkupaikassa (keskeltä, eri korkeuksilta).
func _muutto_irti_loki(w: Vector3, sivu: Vector3, sisaan: Vector3, half: Vector3, verkot: Array, matalat: Array) -> void:
	var rivi := []
	for h: float in MUUTTO_IRTI_KORKEUDET:
		var o := w + Vector3.UP * h - sisaan * 1.0
		var t := _muutto_seina_osuma(o, sisaan, 3.0, matalat if h < 0.3 else verkot)
		var raw := _muutto_verkko_osuma(o, sisaan, 3.0, matalat if h < 0.3 else verkot)
		rivi.append("%.2f: %s (%s)" % [h, "-" if t == INF else "%.2f" % (t - 1.0), "-" if raw.is_empty() else "%.2f n %s" % [float(raw[0]) - 1.0, (raw[1] as Vector3).snapped(Vector3.ONE * 0.01)]])
	print("MUUTTO irti loki %s sisään %s: seinä p:n takana %s" % [w.snapped(Vector3.ONE * 0.01), sisaan.snapped(Vector3.ONE * 0.01), ", ".join(rivi)])


## Lähin seinämäinen osuma (pinnan normaali lähes vaakasuora, |n.y| < 0,7) näkyviin verkkoihin säteellä o + d * t,
## t < pituus: maan, laatan tai askelman yläpinta ohitetaan ja säde jatkuu osuman takaa. INF, jos ei osu.
func _muutto_seina_osuma(o: Vector3, d: Vector3, pituus: float, verkot: Array) -> float:
	var kulj := 0.0
	for _i in 6:
		var h := _muutto_verkko_osuma(o, d, pituus - kulj, verkot)
		if h.is_empty():
			return INF
		var t: float = h[0]
		if absf((h[1] as Vector3).y) < 0.7:
			return kulj + t
		kulj += t + 0.003
		o += d * (t + 0.003)
		if kulj >= pituus:
			break
	return INF


## Onko laatikon (keskipiste ja puolikoot maailmassa, kierto b) kohdalla esteitä (talot, aidat, kalusteet)? Maasto,
## hahmot ja liikkuvat kappaleet eivät ole esteitä.
func _muutto_vapaa(center: Vector3, b: Basis, half: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = half * 2.0
	q.shape = box
	q.transform = Transform3D(b.orthonormalized(), center)
	q.collision_mask = 0xFFFFFFFF & ~MuuttoMaasto.COLLISION_LAYER
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c: Object = hit.collider
		if c is CharacterBody3D or c is RigidBody3D:
			continue
		return false
	return true


## Auton ja mopon paikat lavastuksessa (-Z ovelle): auto perä ovelle päin oven sivulla (ensin +X, sitten -X, sitten
## kauempana), mopo vastakkaisella puolella seinän vierellä. Palauttaa {"sx", "auto", "mopo"} (paikalliset, maan tasolla).
func _muutto_paikat(g: Node3D, talbot: bool) -> Dictionary:
	var taka: float = MUUTTO_TAKA[talbot]
	var etu: float = MUUTTO_ETU[talbot]
	var pit := taka + etu
	var valinta := {"sx": 1.0, "auto": Vector3(2.7, 0, 3.1 + taka), "mopo": Vector3(-2.9, 0, 1.3)}
	for v: Array in [[1.0, 3.1], [-1.0, 3.1], [1.0, 4.6], [-1.0, 4.6]]:
		var sx: float = v[0]
		var c := Vector3(sx * 2.7, 0, float(v[1]) + taka)
		# Auto on käännetty perä ovelle (-Z): perä c.z - taka, keula c.z + etu, keskikohta (etu - taka) / 2 keskeltä.
		var keski := c + Vector3(0, 0, (etu - taka) * 0.5)
		if _muutto_vapaa(g.to_global(keski + Vector3(0, 0.9, 0)), g.global_basis, Vector3(1.0, 0.6, pit * 0.5 + 0.2)):
			valinta = {"sx": sx, "auto": c, "mopo": Vector3(-sx * 2.9, 0, 1.3)}
			break
	for mz: float in [1.3, 2.4, 0.4]:
		var m := Vector3(-float(valinta.sx) * 2.9, 0, mz)
		if _muutto_vapaa(g.to_global(m + Vector3(0, 0.7, 0)), g.global_basis, Vector3(0.95, 0.5, 0.3)):
			valinta.mopo = m
			break
	return valinta


## Polun (paikalliset pisteet) pituus.
func _muutto_pituus(path: Array) -> float:
	var d := 0.0
	for i in range(1, path.size()):
		d += (path[i] as Vector3).distance_to(path[i - 1])
	return d


## Solmun avaruuden laatikon (lo..hi) kahdeksan kulmaa maailmassa (rajaus ja peittotarkistus).
func _muutto_kulmat(n: Node3D, lo: Vector3, hi: Vector3) -> Array:
	var out := []
	for i in 8:
		out.append(n.to_global(Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)))
	return out


## Hahmon rajauspisteet maailmassa: jalat, lantio sivuineen ja pää (päälaki).
func _muutto_hahmo_pts(ch: Node3D) -> Array:
	var p := ch.global_position
	var head: Vector3 = ch.to_global(ch.bone_position("Head")) + Vector3.UP * 0.16
	var r := ch.global_basis.x.normalized() * 0.28
	return [p, p + Vector3.UP * 1.0 + r, p + Vector3.UP * 1.0 - r, head]


## Kannettava esine hahmon mukana: paikka hahmon avaruudessa (origo esineen pohjassa), sama suunta kuin hahmolla.
func _muutto_kanna(ch: Node3D, esine: Node3D, paikka: Vector3) -> void:
	var b := ch.global_basis.orthonormalized()
	esine.global_transform = Transform3D(b, ch.global_position + b * paikka)


## Vartalon etupinta (pienin z hahmon avaruudessa, -Z = eteen) korkeusvälillä y0..y1 ja leveydellä |x| <= hx paistetun
## verkon pisteistä; ilman näyttöä varaarvo.
func _muutto_etupinta(pts: PackedVector3Array, y0: float, y1: float, hx: float, vara: float) -> float:
	var z := INF
	for p in pts:
		if p.y >= y0 - 0.02 and p.y <= y1 + 0.02 and absf(p.x) <= hx + 0.02:
			z = minf(z, p.z)
	return z if z < INF else vara


## Kävelevän hahmon pinta hahmon avaruudessa (paistettu verkko) koko askelsyklin ajalta: Walk kuudessa vaiheessa, jotta
## reidet ja sääret eivät osu kannettavaan missään askeleen kohdassa. Animaatio palautetaan ennalleen.
func _muutto_kavely_pinta(ch: Node3D, bones: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var ap: AnimationPlayer = ch.anim
	var oli := ap.current_animation
	var kohta := ap.current_animation_position if oli != "" else 0.0
	var pituus: float = ch.anim_length("Walk")
	for i in 6:
		ap.play("Walk", 0.0)
		ap.seek(pituus * float(i) / 6.0, true)
		ch.refresh_pose()
		out.append_array(Pose.limb_points(ch, ch, bones))
	if oli != "":
		ap.play(oli, 0.0)
		ap.seek(kohta, true)
	ch.refresh_pose()
	return out


## Olkapäiden (upperarm) paikat hahmon avaruudessa Walk-animaation kuudessa vaiheessa: {"_r": [..], "_l": [..]}.
## Animaatio palautetaan ennalleen. Takaperin kävely käy samat asennot läpi.
func _muutto_kavely_olat(ch: Node3D) -> Dictionary:
	var out := {"_r": [], "_l": []}
	var ap: AnimationPlayer = ch.anim
	var oli := ap.current_animation
	var kohta := ap.current_animation_position if oli != "" else 0.0
	var pituus: float = ch.anim_length("Walk")
	for i in 6:
		ap.play("Walk", 0.0)
		ap.seek(pituus * float(i) / 6.0, true)
		ch.refresh_pose()
		for lr: String in ["_r", "_l"]:
			(out[lr] as Array).append(ch.bone_position("upperarm" + lr))
	if oli != "":
		ap.play(oli, 0.0)
		ap.seek(kohta, true)
	ch.refresh_pose()
	return out


## Pisteen p suurin etäisyys listan pisteistä (kurotus kauimmasta olkapään paikasta).
static func _muutto_kauimmas(p: Vector3, pts: Array) -> float:
	var d := 0.0
	for q: Vector3 in pts:
		d = maxf(d, p.distance_to(q))
	return d


## Pistejoukon suurin keskinäinen etäisyys (olkapään liike askelsyklissä); tyhjä = 0.
static func _muutto_hajonta(pts: Array) -> float:
	var d := 0.0
	for a: Vector3 in pts:
		for b: Vector3 in pts:
			d = maxf(d, a.distance_to(b))
	return d


## Olka- ja kyynärvarren mitta yhteensä (oikea käsi, hahmon avaruudessa).
func _muutto_kasivarsi(ch: Node3D) -> float:
	var o: Vector3 = ch.bone_position("upperarm_r")
	var e: Vector3 = ch.bone_position("lowerarm_r")
	return o.distance_to(e) + e.distance_to(ch.bone_position("hand_r"))


## Kyynärpään paikka kuten character.gd _apply_ik laskee sen: olkapää a, ranne t, olka- ja kyynärvarren mitat l1 ja
## l2, pole = vihje kyynärpään suunnasta (kaikki hahmon avaruudessa).
func _muutto_kyynarpaa(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var to_t := t - a
	var d := clampf(to_t.length(), 0.01, (l1 + l2) * 0.999)
	var dir := to_t.normalized()
	var bend := ((pole - a) - dir * (pole - a).dot(dir)).normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	return a + dir * cos_a * l1 + bend * sqrt(1.0 - cos_a * cos_a) * l1


## Kämmen pintaa vasten kyynärvarren jatkeena: c = kämmenen keskikohta pinnalla, into = kämmenestä pintaan (hahmon
## avaruudessa). Sormet osoittavat kyynärvarren suuntaan pinnan tasossa (kyynärpää lasketaan IK:n tavoin vihjeestä
## pole), joten ranne on lähes suora eikä nivelrajaus käännä kättä pinnasta irti tai sisään. Palauttaa IK-määrityksen
## [lr, ranne, pole, käden asento, c, into] (_muutto_ik, _muutto_sovita); f0 = sormien suunnan alkuarvaus. Kämmen on
## pinnan suuntainen; tarkka paikka mitataan kämmenen verkosta (_muutto_sovita) ja sormet sovitetaan pintaan erikseen
## (_muutto_sormet_sovita lisää määritykseen sormien kierrot, indeksi 6).
func _muutto_kammen(ch: Node3D, lr: String, c: Vector3, into: Vector3, pole: Vector3, f0: Vector3) -> Array:
	var o: Vector3 = ch.bone_position("upperarm" + lr)
	var e0: Vector3 = ch.bone_position("lowerarm" + lr)
	var l1 := o.distance_to(e0)
	var l2 := e0.distance_to(ch.bone_position("hand" + lr))
	var f := (f0 - into * f0.dot(into)).normalized()
	var w := c
	for i in 5:
		w = c - f * MUUTTO_PALM_FWD - into * MUUTTO_PALM_GAP
		var fa := (w - _muutto_kyynarpaa(o, w, l1, l2, pole)).normalized()
		var fp := fa - into * fa.dot(into)
		if fp.length() > 0.2:
			f = fp.normalized()
	return [lr, w, pole, _muutto_kasi_asento(ch, lr, f, into), c, into]


## Käden luun paikalliset akselit: Pose.hand_axes.
func _muutto_kasi_akselit(ch: Node3D, lr: String) -> Array:
	return Pose.hand_axes(ch, lr)


## Käden asento hahmon avaruudessa (set_ik_orient): Pose.palm_basis.
func _muutto_kasi_asento(ch: Node3D, lr: String, fingers: Vector3, into: Vector3) -> Basis:
	return Pose.palm_basis(ch, lr, fingers, into)


## Käsivarsien IK määrityksistä (_muutto_kammen): ranne kohteeseen, kämmenen asento ja avoin käsi peukalo kämmenen tasossa;
## sormet pintaan sovitettuina (määrityksen indeksi 6, _muutto_sormet_sovita) character.gd set_grip:llä. siirto = ranteen
## ja vihjeen siirto hahmon avaruudessa (esim. kantajien maan korkeusero); tyhjenna = clear_ik ensin (ruutukohtaisessa
## päivityksessä false: sormien kierrot ovat jo paikallaan).
func _muutto_ik(ch: Node3D, specs: Array, siirto := Vector3.ZERO, tyhjenna := true) -> void:
	if tyhjenna:
		ch.clear_ik()
	for sp: Array in specs:
		var lr: String = sp[0]
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, (sp[1] as Vector3) + siirto, (sp[2] as Vector3) + siirto)
		ch.set_ik_orient("arm" + lr, sp[3], 1.0)
		ch.set_open_hand(lr, 1.0, true)
		if tyhjenna or not ch.has_grip(lr):
			var rots := _muutto_peukalo(ch, lr)
			if sp.size() > 6 and sp[6] is Dictionary:
				rots.merge(sp[6], true)
			ch.set_grip(lr, rots)


## Peukalon kiinteä asento kantaessa (set_grip): lepoasento, jonka kärki käännetään kämmenen tasoon (character.gd
## _flat_thumb, kämmenen avaruudessa, joten vasen ja oikea ovat peilikuvat). Avoin käsi (set_open_hand) jättäisi peukalon
## puoliksi animaation asentoon, jolloin se liikkuisi kävellessä ja painuisi kannettavaan; kiinteänä kämmenen sovitus
## (_muutto_sovita, peukalo mukana) pätee koko kannon ajan. {luu: paikallinen kierto} tai tyhjä.
func _muutto_peukalo(ch: Node3D, lr: String) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var luut: Array[int] = []
	for k: String in ["01", "02", "03"]:
		var i := sk.find_bone("thumb_%s%s" % [k, lr])
		if i < 0:
			return {}
		luut.append(i)
	var vanhat: Array[Quaternion] = []
	for i in luut:
		vanhat.append(sk.get_bone_pose_rotation(i))
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	if ch.has_method("_flat_thumb"):
		ch.call("_flat_thumb", lr, 1.0)
	var out := {}
	for j in luut.size():
		out[luut[j]] = sk.get_bone_pose_rotation(luut[j])
		sk.set_bone_pose_rotation(luut[j], vanhat[j])
	return out


## Kantaja irti: IK, avoin käsi ja sormien ote (set_grip) pois molemmista käsistä.
func _muutto_irti(ch: Node3D) -> void:
	ch.clear_ik()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)


## Käden ja sormien luut (paistetun verkon pisteet kämmenen sovitukseen).
func _muutto_kasiluut(ch: Node3D, lr: String) -> Array:
	var out := []
	var sk: Skeleton3D = ch.skeleton
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i)
		if bn.ends_with(lr) and (bn.begins_with("hand") or bn.begins_with("thumb") or bn.begins_with("index")
				or bn.begins_with("middle") or bn.begins_with("ring") or bn.begins_with("pinky")):
			out.append(bn)
	return out


## Kämmenet pintaan laskemalla (CLAUDE.md: mittaa pinnasta, ei luista): IK käyttöön, kämmenen (käden luun) paistettu
## verkko hahmon avaruudessa ja syvin piste pinnan kohdalla (yli[i]: Callable(p) -> bool, pinnan alue) pinnan normaalin
## into suunnassa; ranne siirretään niin, että syvin piste jää MUUTTO_KAMMEN_VARA:n päähän pinnasta (myös rako
## suljetaan). Sormet sovitetaan tämän jälkeen erikseen (_muutto_sormet_sovita). Enintään kolme kierrosta (nivelrajat ja
## IK:n tarkkuus). Muuttaa määritysten ranteen paikan; IK pois lopuksi. Ilman näyttöä (headless: ei verkkoa)
## määritykset jäävät laskennallisiksi.
func _muutto_sovita(ch: Node3D, specs: Array, yli: Array) -> void:
	var luut := {}
	for sp: Array in specs:
		var lr := String(sp[0])
		luut[lr] = ["hand" + lr, "thumb_01" + lr, "thumb_02" + lr, "thumb_03" + lr]  # sormet sovitetaan erikseen
	for kierros in 3:
		_muutto_ik(ch, specs)
		ch.refresh_pose()
		var valmis := true
		for i in specs.size():
			var sp: Array = specs[i]
			var c: Vector3 = sp[4]
			var into: Vector3 = sp[5]
			var alue: Callable = yli[i]
			var syvin := -INF
			for p: Vector3 in Pose.limb_points(ch, ch, luut[sp[0]]):
				if alue.call(p):
					syvin = maxf(syvin, (p - c).dot(into))
			if syvin == -INF:
				continue
			var siirto := syvin + MUUTTO_KAMMEN_VARA
			if absf(siirto) > 0.0015:
				valmis = false
				sp[1] = (sp[1] as Vector3) - into * siirto
		if valmis:
			break
	ch.clear_ik()
	ch.refresh_pose()


## Sormet kannettavan pintaan (CLAUDE.md: mittaa pinnasta, ei luista; ei harallisia "jazz-käsiä"): etu-, keski-,
## nimettömän ja pikkusormen nivelet koukistuvat tyvestä kärkeen kukin kämmenen puolelle, kunnes nivelen jälkeinen sormen
## osa koskee pintaa, kuten Ote.hold sylinterille mutta mielivaltaiselle pinnalle: tasolla sormi jää suoraksi pintaa
## vasten, reunan yli jäävä sormi kiertää reunan ja tyhjään jäävä koukistuu rennosti (MUUTTO_SORMI_RENTO). Ensin sormet
## vierekkäin (tyvinivel kämmenen normaalin ympäri kohti keskisormea, MUUTTO_SORMET_KOKOON). pinta: hahmon avaruuden
## piste -> etumerkillinen etäisyys kannettavan pinnasta (+ = ulkona); r: sormi -> sormen luun etäisyys pinnasta
## (paksuuden puolikas, _muutto_sormet_sovita sovittaa sen verkosta). Käden asento nykyisestä asennosta (IK käytössä),
## sormet lepoasennosta. Kulmat lepoasennosta MUUTTO_SORMI_MIN..MAX (nivelet.gd FINGER -rajojen sisällä). Palauttaa
## {"rots": {luu: paikallinen kierto} (set_grip), "kosketus": {sormi: bool}}; tyhjä, jos luita ei ole.
func _muutto_sormet_pintaan(ch: Node3D, lr: String, pinta: Callable, r: Dictionary) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var ax := _muutto_kasi_akselit(ch, lr)
	var ih := sk.find_bone("hand" + lr)
	if ax.is_empty() or ih < 0:
		return {}
	var xf: Transform3D = ch.model.transform * sk.transform  # luuranko -> hahmo
	var hg := sk.get_bone_global_pose(ih)
	hg.basis = hg.basis.orthonormalized()
	var n_h: Vector3 = (hg.basis * (ax[1] as Vector3)).normalized()  # kämmenen normaali kämmenen puolelle
	var etaisyys := func(p: Vector3) -> float: return float(pinta.call(xf * p))
	var sormet := {}
	for fn: String in MUUTTO_SORMET:
		var luut: Array = []
		for k: String in ["01", "02", "03"]:
			var bi := sk.find_bone("%s_%s%s" % [fn, k, lr])
			if bi >= 0:
				luut.append(bi)
		if luut.size() < 3:
			continue
		var gs: Array = []
		var par := hg
		for bi: int in luut:
			var g := par * Transform3D(Basis(sk.get_bone_rest(bi).basis.get_rotation_quaternion()), sk.get_bone_pose_position(bi))
			gs.append(g)
			par = g
		var leaf := sk.find_bone("%s_04_leaf%s" % [fn, lr])
		var g2: Transform3D = gs[2]
		var tip: Vector3 = par * sk.get_bone_rest(leaf).origin if leaf >= 0 else g2.origin + (g2.origin - (gs[1] as Transform3D).origin) * 0.85
		sormet[fn] = {"luut": luut, "gs": gs, "pts": [(gs[0] as Transform3D).origin, (gs[1] as Transform3D).origin, g2.origin, tip]}
	if not sormet.has("middle"):
		return {}
	var mp: Array = sormet.middle.pts
	var kd: Vector3 = (mp[1] as Vector3) - (mp[0] as Vector3)
	kd = (kd - n_h * kd.dot(n_h)).normalized()
	var rots := {}
	var kosketus := {}
	for fn: String in sormet:
		var s: Dictionary = sormet[fn]
		var gs: Array = s.gs
		var pts: Array = s.pts
		if fn != "middle":  # vierekkäin: tyvinivel kämmenen normaalin ympäri kohti keskisormen suuntaa
			var d: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
			d = (d - n_h * d.dot(n_h)).normalized()
			_muutto_kierra(gs, pts, 0, Basis(n_h, atan2(n_h.dot(d.cross(kd)), d.dot(kd)) * MUUTTO_SORMET_KOKOON))
		var sarana: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).cross(n_h).normalized()  # + = kohti kämmentä
		var rf: float = float(r.get(fn, MUUTTO_SORMI_R)) + MUUTTO_SORMI_RAKO
		var osui := false
		for j in 3:
			var th := _muutto_sormi_kulma(pts, j, sarana, rf, etaisyys)
			if is_nan(th):
				th = MUUTTO_SORMI_RENTO[j]
			else:
				osui = true
			_muutto_kierra(gs, pts, j, Basis(sarana, th))
		kosketus[fn] = osui
		var par := hg
		for j in 3:
			var g: Transform3D = gs[j]
			rots[s.luut[j]] = (par.basis.inverse() * g.basis).orthonormalized().get_rotation_quaternion()
			par = g
	return {"rots": rots, "kosketus": kosketus}


## Sormen nivelen j kierto q nivelen ympäri: nivelen ja sen jälkeisten luiden kehykset gs ja pisteet pts (nivelet ja kärki).
static func _muutto_kierra(gs: Array, pts: Array, j: int, q: Basis) -> void:
	var o: Vector3 = pts[j]
	var t := Transform3D(q, o - q * o)
	for k in range(j, gs.size()):
		gs[k] = t * (gs[k] as Transform3D)
	for k in range(j + 1, pts.size()):
		pts[k] = t * (pts[k] as Vector3)


## Sormen nivelen j koukistus (rad lepoasennosta, saranan ympäri), jolla nivelen jälkeinen sormen osa juuri koskee pintaa
## (näytepisteiden pienin etäisyys - rf = 0): haku yliojennuksesta koukkuun 6° askelin ja puolitus. NAN = ei pintaa koko
## liikeradalla (sormi tyhjän päällä).
func _muutto_sormi_kulma(pts: Array, j: int, sarana: Vector3, rf: float, etaisyys: Callable) -> float:
	var o: Vector3 = pts[j]
	var naytteet := []
	for k in range(j, 3):
		var pa: Vector3 = pts[k]
		var pb: Vector3 = pts[k + 1]
		for u: float in ([0.4, 0.75, 1.0] if k == j else [0.25, 0.5, 0.75, 1.0]):
			naytteet.append(pa.lerp(pb, u) - o)
	var vapaa := func(th: float) -> float:
		var q := Basis(sarana, th)
		var m := INF
		for v: Vector3 in naytteet:
			m = minf(m, float(etaisyys.call(o + q * v)) - rf)
		return m
	var a: float = MUUTTO_SORMI_MIN[j]
	var hi: float = MUUTTO_SORMI_MAX[j]
	if float(vapaa.call(a)) <= 0.0:
		return a  # jo yliojennettuna pinnassa: suorempaa ei saa
	while a < hi:
		var b := minf(a + deg_to_rad(6.0), hi)
		if float(vapaa.call(b)) <= 0.0:
			for i in 5:
				var m := (a + b) * 0.5
				if float(vapaa.call(m)) <= 0.0:
					b = m
				else:
					a = m
			return a
		a = b
	return NAN


## Sormet pintaan kaikille määrityksille (pinnat[i]: määrityksen i kannettavan etäisyysfunktio hahmon avaruudessa):
## IK käyttöön (kämmenet jo sovitettu, _muutto_sovita), kierrot _muutto_sormet_pintaan:lla ja sormen paksuus paistetusta
## verkosta: pintaan osuvan sormen lähin verkon piste MUUTTO_SORMI_RAKO:n päähän pinnasta (r korjataan, enintään kolme
## kierrosta). Kierrot määrityksen indeksiin 6 (_muutto_ik asettaa ne); IK ja ote pois lopuksi. Palauttaa sormet, jotka
## koskevat pintaa ({lr: {sormi: bool}}).
func _muutto_sormet_sovita(ch: Node3D, specs: Array, pinnat: Array) -> Dictionary:
	for sp: Array in specs:
		sp.resize(6)
	_muutto_ik(ch, specs)
	ch.refresh_pose()
	var r := []
	var kosk := {}
	for i in specs.size():
		r.append({})
	var verkko := DisplayServer.get_name() != "headless"
	for kierros in 3:
		for i in specs.size():
			var sp: Array = specs[i]
			var t := _muutto_sormet_pintaan(ch, sp[0], pinnat[i], r[i])
			if t.is_empty():
				continue
			sp.resize(7)
			sp[6] = t.rots
			kosk[sp[0]] = t.kosketus
			var rots := _muutto_peukalo(ch, sp[0])
			rots.merge(t.rots, true)
			ch.set_grip(sp[0], rots)
		ch.refresh_pose()
		if not verkko:
			break
		var valmis := true
		for i in specs.size():
			var lr: String = specs[i][0]
			var luut := []
			for fn: String in MUUTTO_SORMET:
				for k: String in ["01", "02", "03"]:
					luut.append("%s_%s%s" % [fn, k, lr])
			var w := []
			var pts := Pose.limb_points(ch, ch, luut, 1, w)
			var lahin := {}
			for k in pts.size():
				var paras := ""
				var pw := -1.0
				for bn: String in (w[k] as Dictionary):
					if float(w[k][bn]) > pw:
						pw = float(w[k][bn])
						paras = bn
				var fn := paras.get_slice("_", 0)
				lahin[fn] = minf(float(lahin.get(fn, INF)), float((pinnat[i] as Callable).call(pts[k])))
			for fn: String in lahin:
				if not bool((kosk.get(lr, {}) as Dictionary).get(fn, false)) or float(lahin[fn]) > 0.03:
					continue
				var korjaus: float = MUUTTO_SORMI_RAKO - float(lahin[fn])
				if absf(korjaus) > 0.001:
					valmis = false
					r[i][fn] = clampf(float(r[i].get(fn, MUUTTO_SORMI_R)) + korjaus, 0.004, 0.03)
		if valmis:
			break
	_muutto_irti(ch)
	ch.refresh_pose()
	return kosk


## Laatikon etumerkillinen etäisyys (+ = ulkona): p laatikon avaruudessa keskipiste origossa, h = puolikoot.
static func _muutto_sdf_laatikko(p: Vector3, h: Vector3) -> float:
	var q := p.abs() - h
	return Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)


## Nojatuolin osien etumerkillinen etäisyys tuolin avaruudessa (muutto_props.gd mitat): selka = selkänojan levy,
## ylärulla ja sivureunojen kedrat; nojat = käsinojat pyöristettyine etupäineen ja etutolpat (6°:n kallistus ohitetaan).
## Sormien sovitus ja testin raot (tools/testit/muutto.gd).
static func _muutto_sdf_tuoli(p: Vector3, selka: bool, nojat: bool) -> float:
	var P := MuuttoProps
	var d := INF
	if selka:
		var q := Basis(Vector3.RIGHT, deg_to_rad(P.TUOLI_SELKA_KALLISTUS)).inverse() * (p - Vector3(0, P.TUOLI_ISTUIN_Y, P.TUOLI_SELKA_Z))
		d = minf(d, _muutto_sdf_laatikko(q - Vector3(0, P.TUOLI_SELKA_KORKEUS * 0.5, P.TUOLI_SELKA_PAKSUUS * 0.5),
			Vector3(P.TUOLI_SELKA_PUOLI, P.TUOLI_SELKA_KORKEUS * 0.5, P.TUOLI_SELKA_PAKSUUS * 0.5)))
		var rulla := Vector2(q.y - P.TUOLI_SELKA_KORKEUS, q.z - P.TUOLI_SELKA_PAKSUUS * 0.5)
		d = minf(d, maxf(rulla.length() - P.TUOLI_SELKA_RULLA, absf(q.x) - P.TUOLI_SELKA_PUOLI))
		var kedra := Vector2(absf(q.x) - P.TUOLI_SELKA_PUOLI, q.z).length() - 0.007
		d = minf(d, maxf(kedra, absf(q.y - P.TUOLI_SELKA_KORKEUS * 0.5) - P.TUOLI_SELKA_KORKEUS * 0.5))
	if nojat:
		var noja_y := P.TUOLI_KASINOJA_Y - P.TUOLI_KASINOJA_T * 0.5
		var th := P.TUOLI_KASINOJA_Y - P.TUOLI_KASINOJA_T - P.TUOLI_ISTUIN_Y + 0.01
		for sx: float in [-1.0, 1.0]:
			var x := sx * P.TUOLI_KASINOJA_X
			d = minf(d, _muutto_sdf_laatikko(p - Vector3(x, noja_y, (P.TUOLI_KASINOJA_Z0 + P.TUOLI_KASINOJA_Z1) * 0.5),
				Vector3(P.TUOLI_KASINOJA_W * 0.5, P.TUOLI_KASINOJA_T * 0.5, (P.TUOLI_KASINOJA_Z1 - P.TUOLI_KASINOJA_Z0) * 0.5)))
			var e := Vector2(p.x - x, p.z - P.TUOLI_KASINOJA_Z0)
			d = minf(d, maxf(e.length() - P.TUOLI_KASINOJA_W * 0.5, absf(p.y - noja_y) - P.TUOLI_KASINOJA_T * 0.5))
			d = minf(d, _muutto_sdf_laatikko(p - Vector3(sx * P.TUOLI_ETUTOLPPA_X, P.TUOLI_ISTUIN_Y - 0.005 + th * 0.5,
				P.TUOLI_ETUTOLPPA_Z), Vector3(0.0175, th * 0.5, 0.02)))
	return d


## Laatikko sylissä vatsan ja rinnan edessä: kämmenet laatikon X-kyljillä alaosassa (_muutto_kasi_asento),
## sormet kyynärvarren jatkeena, kyynärpäät alhaalla vartalon sivuilla. Laatikon takapinta MUUTTO_RAKO:n päähän vartalon
## etupinnasta (paistettu verkko askelsyklin ajalta: vatsa, rinta ja reidet) ja pohja niin matalalle kuin kämmenet
## ylettyvät kyynärpää koukussa (MUUTTO_KURKOTUS_LAATIKKO). Sormet laatikon kylkeä vasten vierekkäin
## (_muutto_sormet_sovita). Hahmon avaruudessa; palauttaa {"paikka": laatikon origo (pohjan keskellä), "ik":
## käsivarsien IK-määritykset sormineen (_muutto_ik), "kosketus": pintaan osuvat sormet}.
func _muutto_laatikko_ote(ch: Node3D, size: Vector3) -> Dictionary:
	_muutto_irti(ch)
	var vartalo := _muutto_kavely_pinta(ch, ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"])
	var olka: Vector3 = ch.bone_position("upperarm_r")
	var mitta := _muutto_kasivarsi(ch)
	var paikka := Vector3.ZERO
	var y := olka.y - 0.9
	while y < olka.y - 0.25:
		var zc := _muutto_etupinta(vartalo, y, y + size.y, size.x * 0.5, -0.17) - MUUTTO_RAKO - size.z * 0.5
		paikka = Vector3(0, y, zc)
		var w := Vector3(size.x * 0.5 + MUUTTO_PALM_GAP, y + size.y * 0.42, zc + size.z * 0.15 + MUUTTO_PALM_FWD)
		if w.distance_to(olka) <= MUUTTO_KURKOTUS_LAATIKKO * mitta:
			break
		y += 0.01
	var ik := []
	var yli := []
	for lr: String in ["_r", "_l"]:
		var s := 1.0 if lr == "_r" else -1.0
		var c := Vector3(s * size.x * 0.5, paikka.y + size.y * 0.42, paikka.z + size.z * 0.15)
		var o: Vector3 = ch.bone_position("upperarm" + lr)
		# Kyynärpäät selvästi ulkona: kyynärvarsi ei leikkaa laatikon takakulmaa missään askeleen vaiheessa.
		ik.append(_muutto_kammen(ch, lr, c, Vector3(-s, 0, 0), o + Vector3(s * 0.55, -0.6, 0.2), Vector3(0, -0.3, -1)))
		var pz := paikka
		var kylki := func(p: Vector3) -> bool:
			return s * p.x > 0.0 and absf(p.z - pz.z) < size.z * 0.5 and p.y > pz.y and p.y < pz.y + size.y
		yli.append(kylki)
	_muutto_sovita(ch, ik, yli)
	var keski := paikka + Vector3(0, size.y * 0.5, 0)
	var pinta := func(p: Vector3) -> float: return _muutto_sdf_laatikko(p - keski, size * 0.5)
	var kosk := _muutto_sormet_sovita(ch, ik, [pinta, pinta])
	return {"paikka": paikka, "ik": ik, "kosketus": kosk}


## Nojatuolin kanto. Santtu tuolin takana (sama suunta kuin tuolilla, -Z eteen): selkänoja MUUTTO_RAKO:n päässä vatsasta
## ja rinnasta, kämmenet selkänojan kyljillä kuin halaten (MuuttoProps.tuoli_selka_kylki) ja sormet selkänojan etureunan
## ympäri (_muutto_sormet_sovita), kyynärpäät ulkona selkänojan sivuilla. Masa (jos mukana) tuolin edessä kasvot tuoliin
## päin (kävelee takaperin), kämmenet ylöspäin käsinojien alla etupään takana (MUUTTO_MASAN_OTE_Z), sormet käsinojan
## alapintaa vasten, ja vartalo MUUTTO_RAKO:n päässä tuolin etureunasta. Vartalot koko askelsyklin ajalta
## (_muutto_kavely_pinta, 1 cm:n korkeuslokerot). Nosto (lift) ja kallistus (etupää ylös, MUUTTO_KALLISTUS): selkänojan
## yläreuna vähintään MUUTTO_LEUKA_VARA Santun leuan alapuolella (Santtu näkee tuolin yli, kasvot eivät painu rullaan),
## Santun kämmenet mieluiten MUUTTO_KASI_ALLA olkapään alla, ja kummankin kädet ylettyvät (MUUTTO_KURKOTUS_TUOLI,
## MUUTTO_KURKOTUS_MASA) koko askelsyklin ajan (olkapäät Walk-animaation kuudesta vaiheesta, _muutto_kavely_olat: kävely
## heiluttaa olkapäitä, ja suorin käsin kurottava käsi irtoaisi käsinojasta): pienin
## kallistus, jolla kaikki täyttyvät; jos mikään ei täyty, pienin ylitys ("ylettyy" false). Akselit: tuolin avaruus =
## Santun akselit (-Z = tuolin etupuoli ja Santun katse), origo Santun avaruudessa (0, lift, zc), kallistus X-akselin
## ympäri. Masan avaruus Santun avaruudesta: (-x, y, zm - z). Palauttaa {"lift", "kallistus" (rad), "zc", "zm" (Masan
## juuri Santun avaruudessa, z), "yk" (Santun otteen korkeus tuolissa), "leuka", "yla" (selkänojan yläreuna tuolin
## origosta kallistettuna), "suhde" (Santun ja Masan kurotus olka- ja kyynärvarren mitasta, kauimmasta olkapäästä),
## "ylettyy", "olka_heilunta" (olkapään liike askelsyklissä, m), "ik_s", "ik_m"}.
func _muutto_tuoli_ote(san: Node3D, masa: Node3D) -> Dictionary:
	var P := MuuttoProps
	var runko := ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r", "calf_l", "calf_r"]
	_muutto_irti(san)
	var ps := _muutto_kavely_pinta(san, runko)
	var olka_s: Vector3 = san.bone_position("upperarm_r")
	var olat_s := _muutto_kavely_olat(san)  # kurotus kauimmasta olkapään paikasta: kädet ylettyvät koko askelsyklin
	var olat_m := {}
	var mitta_s := _muutto_kasivarsi(san)
	var leuka := _muutto_leuka(san)
	var s_kesk := _muutto_lokerot(ps, 0.0, 0.34)  # keskiosa: selkänoja ja istuinrunko
	var s_sivu := _muutto_lokerot(ps, 0.22, 0.34)  # sivut: jalat
	var m_kesk := {}
	var m_sivu := {}
	var mitta_m := 1.0
	var olka_m := Vector3.ZERO
	if masa != null:
		_muutto_irti(masa)
		var pm := _muutto_kavely_pinta(masa, runko)
		m_kesk = _muutto_lokerot(pm, 0.0, 0.33)
		m_sivu = _muutto_lokerot(pm, 0.22, 0.33)
		mitta_m = _muutto_kasivarsi(masa)
		olka_m = masa.bone_position("upperarm_r")
		olat_m = _muutto_kavely_olat(masa)
	var ala_y := P.TUOLI_KASINOJA_Y - P.TUOLI_KASINOJA_T
	var tavoite := olka_s.y - MUUTTO_KASI_ALLA  # Santun kämmenten korkeus
	var paras := {}
	var paras_v := INF
	for kd: float in (MUUTTO_KALLISTUS if masa != null else [0.0]):
		var tb := Basis(Vector3.RIGHT, deg_to_rad(kd))
		var taka := _muutto_tuoli_reuna(tb, true)
		var etu := _muutto_tuoli_reuna(tb, false)
		var yla := _muutto_tuoli_yla(tb)
		var lift_max := leuka - MUUTTO_LEUKA_VARA - yla
		var k_mid := P.tuoli_selka_kylki((MUUTTO_SELKA_OTE_Y.x + MUUTTO_SELKA_OTE_Y.y) * 0.5, 1.0, 0.5)
		var lift := snappedf(minf(clampf(tavoite - (tb * k_mid).y, 0.25, 0.7), lift_max), 0.01)
		while true:
			var sh := roundi(lift * 100.0)
			var zc := _muutto_rako_z(s_kesk, s_sivu, taka, sh, true)
			if zc == INF:
				zc = -0.62
			var zm := 0.0
			var suhde_m := 0.0
			if masa != null:
				var zr := _muutto_rako_z(m_kesk, m_sivu, etu, sh, false)
				zm = zc + (zr if zr < INF else -0.62)
				var u := tb * Vector3.UP
				for lr: String in ["_r", "_l"]:
					var sm := 1.0 if lr == "_r" else -1.0
					var c := tb * Vector3(-sm * P.TUOLI_KASINOJA_X, ala_y, MUUTTO_MASAN_OTE_Z) + Vector3(0, lift, zc)
					var wm := Vector3(-c.x, c.y, zm - c.z) - Vector3(-u.x, u.y, -u.z) * MUUTTO_PALM_GAP + Vector3(0, 0, MUUTTO_PALM_FWD)
					suhde_m = maxf(suhde_m, _muutto_kauimmas(wm, olat_m[lr]) / mitta_m)
			var yk := _muutto_selka_ote_y(tb, lift, tavoite)
			var suhde_s := 0.0
			for lr: String in ["_r", "_l"]:
				var ws := tb * P.tuoli_selka_kylki(yk, 1.0 if lr == "_r" else -1.0, 0.5) + Vector3(0, lift, zc)
				suhde_s = maxf(suhde_s, _muutto_kauimmas(ws, olat_s[lr]) / mitta_s)
			var v := maxf(0.0, suhde_m - MUUTTO_KURKOTUS_MASA) + maxf(0.0, suhde_s - MUUTTO_KURKOTUS_TUOLI) + maxf(0.0, lift - lift_max)
			if v < paras_v - 1e-6:
				paras_v = v
				paras = {"lift": lift, "kallistus": deg_to_rad(kd), "zc": zc, "zm": zm, "yk": yk, "leuka": leuka, "yla": yla,
					"suhde": Vector2(suhde_s, suhde_m)}
			if v <= 0.0 or lift >= lift_max - 0.005 or lift >= 0.9:
				break
			lift += 0.01
		if paras_v <= 0.0:
			break
	var lift_f: float = paras.lift
	var tb_f := Basis(Vector3.RIGHT, float(paras.kallistus))
	var zc_f: float = paras.zc
	var zm_f: float = paras.zm
	var yk_f: float = paras.yk
	var tuoli_t := Transform3D(tb_f, Vector3(0, lift_f, zc_f))  # tuolin avaruus -> Santun avaruus
	var tuoli_i := tuoli_t.affine_inverse()
	# Selkänojan levyn avaruus (nivel alareunan etureunassa, kallistukset X-akselin ympäri) Santun avaruudesta.
	var levy_o := tuoli_t * Vector3(0, P.TUOLI_ISTUIN_Y, P.TUOLI_SELKA_Z)
	var levy_b := (tb_f * Basis(Vector3.RIGHT, deg_to_rad(P.TUOLI_SELKA_KALLISTUS))).inverse()
	var pinta_s := func(p: Vector3) -> float: return _muutto_sdf_tuoli(tuoli_i * p, true, true)
	var pinta_m := func(p: Vector3) -> float: return _muutto_sdf_tuoli(tuoli_i * Vector3(-p.x, p.y, zm_f - p.z), false, true)
	var ik_s := []
	var ik_m := []
	var yli_s := []
	var yli_m := []
	for lr: String in ["_r", "_l"]:
		var s := 1.0 if lr == "_r" else -1.0
		# Santtu: kämmen levyn kyljen tasossa (x = puolileveys), sormet eteen (tuolin etupuolelle).
		var k := P.tuoli_selka_kylki(yk_f, s, 0.5)
		var o: Vector3 = san.bone_position("upperarm" + lr)
		ik_s.append(_muutto_kammen(san, lr, tuoli_t * Vector3(s * P.TUOLI_SELKA_PUOLI, k.y, k.z), Vector3(-s, 0, 0),
			o + Vector3(s * 0.5, -0.45, 0.1), Vector3(0, -0.2, -1)))
		var kylki := func(p: Vector3) -> bool:
			var q: Vector3 = levy_b * (p - levy_o)
			return s * q.x > 0.0 and q.y > 0.0 and q.y < MuuttoProps.TUOLI_SELKA_KORKEUS and q.z > 0.0 and q.z < MuuttoProps.TUOLI_SELKA_PAKSUUS
		yli_s.append(kylki)
		if masa != null:
			# Masa kasvot tuoliin: hänen oikea kätensä on tuolin -X-käsinojalla. Kämmen ylöspäin käsinojan alapintaa vasten
			# (tuolin ylös kallistettuna), sormet tuolin takaosaa kohti (Masan -Z); kyynärpäät alhaalla vartalon vierellä.
			var c := tuoli_t * Vector3(-s * P.TUOLI_KASINOJA_X, ala_y, MUUTTO_MASAN_OTE_Z)
			var u := tb_f * Vector3.UP
			var om: Vector3 = masa.bone_position("upperarm" + lr)
			ik_m.append(_muutto_kammen(masa, lr, Vector3(-c.x, c.y, zm_f - c.z), Vector3(-u.x, u.y, -u.z),
				om + Vector3(s * 0.12, -0.8, 0.35), Vector3.FORWARD))
			var alla := func(p: Vector3) -> bool:
				var cp: Vector3 = tuoli_i * Vector3(-p.x, p.y, zm_f - p.z)
				return absf(cp.x + s * MuuttoProps.TUOLI_KASINOJA_X) < MuuttoProps.TUOLI_KASINOJA_W * 0.5 \
					and cp.z > MuuttoProps.TUOLI_KASINOJA_Z0 - 0.02 and cp.z < MuuttoProps.TUOLI_KASINOJA_Z1 \
					and cp.y < MuuttoProps.TUOLI_KASINOJA_Y
			yli_m.append(alla)
	_muutto_sovita(san, ik_s, yli_s)
	var kosk_s := _muutto_sormet_sovita(san, ik_s, [pinta_s, pinta_s])
	var kosk_m := {}
	if masa != null:
		_muutto_sovita(masa, ik_m, yli_m)
		kosk_m = _muutto_sormet_sovita(masa, ik_m, [pinta_m, pinta_m])
	var ws_f: Vector3 = ik_s[0][1]
	paras["ylettyy"] = paras_v <= 0.0 and _muutto_kauimmas(ws_f, olat_s["_r"]) <= MUUTTO_KURKOTUS_TUOLI * mitta_s
	paras["olka_heilunta"] = Vector2(_muutto_hajonta(olat_s["_r"]), _muutto_hajonta(olat_m.get("_r", [])))
	paras["ik_s"] = ik_s
	paras["ik_m"] = ik_m
	paras["kosketus_s"] = kosk_s
	paras["kosketus_m"] = kosk_m
	return paras


## Leuan alin kohta hahmon avaruudessa (y): pään paistetun verkon kasvojen puoleisten pisteiden alin; ilman verkkoa
## (headless) arvio pään luusta.
func _muutto_leuka(ch: Node3D) -> float:
	var hp: Vector3 = ch.bone_position("Head")
	var y := INF
	for p: Vector3 in Pose.limb_points(ch, ch, ["Head"], 1):
		if p.z < hp.z - 0.03:
			y = minf(y, p.y)
	return y if y < INF else hp.y - 0.08


## Vartalon pisteet 1 cm:n korkeuslokeroihin (avain = round(y * 100)): kunkin lokeron pienin z (etummainen piste,
## kasvot -Z) pisteistä, joiden |x| on välillä xi..xa.
static func _muutto_lokerot(pts: PackedVector3Array, xi: float, xa: float) -> Dictionary:
	var out := {}
	for p in pts:
		var ax := absf(p.x)
		if ax < xi or ax > xa:
			continue
		var b := roundi(p.y * 100.0)
		out[b] = minf(float(out.get(b, INF)), p.z)
	return out


## Nojatuolin taka- tai etureuna kallistettuna (tb, X-akselin ympäri): 1 cm:n korkeuslokerot (tuolin origosta) ->
## takareunan suurin tai etureunan pienin z, erikseen keskiosalle (selkänoja, istuinrunko, istuintyynyn etureuna) ja
## sivuille (jalat, käsinojien etupäät). muutto_props.gd mitat.
func _muutto_tuoli_reuna(tb: Basis, taka: bool) -> Dictionary:
	var P := MuuttoProps
	var naytteet := []  # [y, z, sivu]
	var y := 0.0
	while y <= P.tuoli_korkeus() + 0.001:
		if taka:
			if y >= P.TUOLI_ISTUIN_Y:
				naytteet.append([y, P.tuoli_selka_taka_z(y), false])
			elif y >= P.TUOLI_JALKA:
				naytteet.append([y, 0.303, false])
			else:
				naytteet.append([y, 0.3, true])
		else:
			if y < P.TUOLI_JALKA:
				naytteet.append([y, -0.3, true])
			elif y < P.TUOLI_ISTUIN_Y:
				naytteet.append([y, -0.333, false])
			elif y < P.TUOLI_ISTUIN_Y + 0.1:
				var dy := y - (P.TUOLI_ISTUIN_Y + 0.05)
				naytteet.append([y, -0.29 - sqrt(maxf(0.0025 - dy * dy, 0.0)), false])
			if y >= P.TUOLI_KASINOJA_Y - P.TUOLI_KASINOJA_T and y <= P.TUOLI_KASINOJA_Y:
				naytteet.append([y, P.TUOLI_KASINOJA_Z0 - P.TUOLI_KASINOJA_W * 0.5, true])
		y += 0.005
	var out := {"kesk": {}, "sivu": {}}
	for n: Array in naytteet:
		var q := tb * Vector3(0, float(n[0]), float(n[1]))
		var lok: Dictionary = out.sivu if n[2] else out.kesk
		var b := roundi(q.y * 100.0)
		if taka:
			lok[b] = maxf(float(lok.get(b, -INF)), q.z)
		else:
			lok[b] = minf(float(lok.get(b, INF)), q.z)
	return out


## Selkänojan ylärullan yläreuna tuolin origosta kallistettuna (tb).
func _muutto_tuoli_yla(tb: Basis) -> float:
	var P := MuuttoProps
	var k := deg_to_rad(P.TUOLI_SELKA_KALLISTUS)
	var c := Vector3(0, P.TUOLI_ISTUIN_Y + P.TUOLI_SELKA_KORKEUS * cos(k) - P.TUOLI_SELKA_PAKSUUS * 0.5 * sin(k),
		P.TUOLI_SELKA_Z + P.TUOLI_SELKA_KORKEUS * sin(k) + P.TUOLI_SELKA_PAKSUUS * 0.5 * cos(k))
	return (tb * c).y + P.TUOLI_SELKA_RULLA


## Vartalon ja tuolin rako z-suunnassa lokeroittain (sh = nosto senttimetreinä: vartalon lokero b on tuolin lokero b - sh).
## Santtu (taka = true): tuolin origon suurin z Santun avaruudessa, jolla selkänojan takareuna jää MUUTTO_RAKO:n päähän
## vartalon etupinnasta. Masa: Masan juuren etäisyys tuolin origosta (Santun avaruuden z:n lisä, negatiivinen eteen), jolla
## tuolin etureuna jää MUUTTO_RAKO:n päähän Masan etupinnasta. INF = ei yhteisiä korkeuksia.
static func _muutto_rako_z(kesk: Dictionary, sivu: Dictionary, reuna: Dictionary, sh: int, taka: bool) -> float:
	var z := INF
	for pari: Array in [[kesk, reuna.kesk], [sivu, reuna.sivu]]:
		var vart: Dictionary = pari[0]
		var tuoli: Dictionary = pari[1]
		for b: int in vart:
			var t: Variant = tuoli.get(b - sh)
			if t == null:
				continue
			if taka:
				z = minf(z, float(vart[b]) - MUUTTO_RAKO - float(t))
			else:
				z = minf(z, float(t) - MUUTTO_RAKO + float(vart[b]))
	return z


## Santun otteen korkeus tuolissa (yk), jolla kämmenet ovat kallistetun tuolin kyljellä korkeudella tavoite (Santun
## avaruudessa): selkänojan levyn kyljellä käsinojan (yläpinta 0,62) ja ylärullan välissä (MUUTTO_SELKA_OTE_Y.x..0,79;
## pystyssä olevan kämmenen leveys mahtuu käsinojan yläpuolelle).
func _muutto_selka_ote_y(tb: Basis, lift: float, tavoite: float) -> float:
	var yk := clampf(tavoite - lift, MUUTTO_SELKA_OTE_Y.x, 0.79)
	for i in 4:
		var y := (tb * MuuttoProps.tuoli_selka_kylki(yk, 1.0, 0.5)).y + lift
		yk = clampf(yk + (tavoite - y), MUUTTO_SELKA_OTE_Y.x, 0.79)
	return yk


## Kameran rajaus laskemalla (CLAUDE.md): kamera katsoo suunnasta dir (kamerasta kohteeseen, maailmassa) ja on niin
## kaukana, että kaikkien pisteiden pts projektiot (unproject_position) mahtuvat kuva-alaan palkkien sisäpuolelle reunan
## (osuus ruudusta) päähän; puhekuplan ankkureille kupla lisäksi tila yläpuolelle (MUUTTO_KUPLA, kupla kasvaa ylös).
## Katsepistettä siirretään niin, että alueen keskus on kuvan kohdassa kesk (0..1 palkkien välisestä alueesta). ala =
## oma pystyalue (osuudet ruudun korkeudesta, esim. otsikkonauhan alla); oletus palkkien väli. kerroin > 1 vetää kameraa
## taaksepäin tiukasta rajauksesta (alue pienenee kuvan keskellä). Seinä kameran ja kohteen välissä tuo kameran sen eteen.
## Liikuttaa _cam:ia (kutsuja palauttaa). Palauttaa [paikka, katse, seinällä (seinä toi kameran eteensä)].
func _muutto_rajaa(look: Vector3, dir: Vector3, pts: Array, reuna: float, kesk: Vector2, kupla := [], ala := Vector2(-1, -1),
		kerroin := 1.0) -> Array:
	var vp := get_viewport().get_visible_rect().size
	var x0 := vp.x * reuna
	var x1 := vp.x * (1.0 - reuna)
	var y0 := vp.y * (0.11 + reuna)
	var y1 := vp.y * (0.89 - reuna)
	if ala.x >= 0.0:
		y0 = vp.y * ala.x
		y1 = vp.y * ala.y
	var ky := vp.y * MUUTTO_KUPLA
	dir = dir.normalized()
	# Etäisyys alueen koosta (projektioiden laatikko mahtuu keskitettynä kohtaan want), sitten katsepiste siirretään niin,
	# että laatikon keskus osuu kohtaan want; muutama kierros, koska siirto muuttaa perspektiiviä hieman.
	var want := Vector2(lerpf(x0, x1, kesk.x), lerpf(y0, y1, kesk.y))
	var hw := minf(want.x - x0, x1 - want.x)
	var hh := minf(want.y - y0, y1 - want.y)
	var laatikko := func() -> Rect2:  # pisteiden projektioiden laatikko (kuplille tila yläpuolelle); tyhjä = takana
		var mn := Vector2(INF, INF)
		var mx := -mn
		for j in pts.size() + kupla.size():
			var p: Vector3 = pts[j] if j < pts.size() else kupla[j - pts.size()]
			if _cam.is_position_behind(p):
				return Rect2()
			var s := _cam.unproject_position(p)
			if j >= pts.size():
				s.y -= ky
			mn = mn.min(s)
			mx = mx.max(s)
		return Rect2(mn, mx - mn)
	var dist := 6.0
	for kierros in 4:
		var lo := 0.3
		var hi := 80.0
		for i in 24:
			var mid := (lo + hi) * 0.5
			_cam.global_position = look - dir * mid
			_cam.look_at(look, Vector3.UP)
			var r: Rect2 = laatikko.call()
			if r.has_area() and r.size.x * 0.5 <= hw and r.size.y * 0.5 <= hh:
				hi = mid
			else:
				lo = mid
		dist = hi * kerroin
		_cam.global_position = look - dir * dist
		_cam.look_at(look, Vector3.UP)
		var rr: Rect2 = laatikko.call()
		var c := rr.get_center()
		var per_px := 2.0 * dist * tan(deg_to_rad(_cam.fov) * 0.5) / vp.y
		var b := _cam.global_basis
		look += b.x * (c.x - want.x) * per_px - b.y * (c.y - want.y) * per_px
	var pos := look - dir * dist
	var q := PhysicsRayQueryParameters3D.create(look, pos, 0xFFFFFFFF & ~MuuttoMaasto.COLLISION_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var seinalla := false
	if not hit.is_empty() and not (hit.collider is CharacterBody3D or hit.collider is RigidBody3D):
		pos = (hit.position as Vector3) + dir * 0.3
		seinalla = true
	return [pos, look, seinalla]


## Onko jokin este (pistejoukko, esim. toinen hahmo tai auto) kameran ja toiminnan (pts) välissä niin, että se peittää
## toiminnan kuvassa (projektioiden alueet leikkaavat ja este on lähempänä)? Liikuttaa _cam:ia.
func _muutto_peittaa(pos: Vector3, look: Vector3, pts: Array, esteet: Array) -> bool:
	_cam.global_position = pos
	_cam.look_at(look, Vector3.UP)
	var lo := Vector2(INF, INF)
	var hi := -lo
	var lahin := INF
	for p: Vector3 in pts:
		var s := _cam.unproject_position(p)
		lo = lo.min(s)
		hi = hi.max(s)
		lahin = minf(lahin, pos.distance_to(p))
	var alue := Rect2(lo, hi - lo)
	for e: Array in esteet:
		var elo := Vector2(INF, INF)
		var ehi := -elo
		var ed := INF
		var nakyy := false
		for p: Vector3 in e:
			if _cam.is_position_behind(p):
				continue
			nakyy = true
			var s := _cam.unproject_position(p)
			elo = elo.min(s)
			ehi = ehi.max(s)
			ed = minf(ed, pos.distance_to(p))
		if nakyy and ed < lahin - 0.2 and Rect2(elo, ehi - elo).intersects(alue):
			return true
	return false


## Kuvakulma: _muutto_rajaa suunnasta dir kierrettynä pystyakselin ympäri kulmat-listan kulmilla, kallistettuna jyrkemmäksi
## tai loivemmaksi jyrkkyydet-listan asteilla ja vedettynä taaksepäin etaisyydet-listan kertoimilla (1 = tiukka rajaus);
## jokainen ehdokas pisteytetään ja paras valitaan. Sakot: este peittää toiminnan (toiminta, oletus pts; _muutto_peittaa),
## talo, katto tai muu kiinteä kappale piilottaa toiminnan pisteitä (_muutto_piilossa: törmäyskappaleet ja näkyvät verkot),
## jokin leikattu-listan kappale (esim. auto, mopo, katon nojatuoli) on vain osittain kuvassa palkkien tai reunan takia
## (_muutto_leikattu: kokonaan kuvassa tai kokonaan poissa), lähellä oleva seinä, kyltti tai muu kappale peittää yli
## MUUTTO_ETUALA_MAX kuva-alasta (_muutto_etuala: myös verkot, joilla ei ole törmäystä), mukaan = true: kappale kokonaan
## poissa (otsikkokuva: auto ja mopo mieluiten mukana), rajaus rikki (seinä toi kameran lähemmäs, ja rajattavat pisteet
## karkaavat omalta alueeltaan), kamera seinän pinnassa (seinä toi sen eteensä: seinä kulkee kuvan laidassa), ja pienet
## lisät kierrosta, kallistuksesta ja taaksevedosta. Kalliit mittaukset (piilossa, etuala) vain ehdokkaille, jotka voivat
## vielä voittaa. Kamera palautetaan ennalleen. Tulos kirjataan muutto_cast.kuvat[nimi] (testi).
func _muutto_kuva(nimi: String, look: Vector3, dir: Vector3, pts: Array, esteet: Array, reuna: float,
		kesk := Vector2(0.5, 0.5), kupla := [], toiminta := [], ala := Vector2(-1, -1), leikattu := [], mukaan := false,
		kulmat: Array = MUUTTO_KULMAT, etaisyydet: Array = MUUTTO_TAAKSE, jyrkkyydet: Array = MUUTTO_JYRKKYYS) -> Array:
	var t0 := Time.get_ticks_msec()
	var tr := _cam.global_transform
	var tp: Array = pts if toiminta.is_empty() else toiminta
	var tulos: Array = []
	var paras := INF
	var tieto := {}
	var verkot: Array = []
	var n := 0
	for jk: float in jyrkkyydet:
		for k: float in etaisyydet:
			for a: float in kulmat:
				var d := _muutto_jyrkempi(dir.rotated(Vector3.UP, deg_to_rad(a)), jk)
				var r := _muutto_rajaa(look, d, pts, reuna, kesk, kupla, ala, k)
				if verkot.is_empty():
					var kmax: float = etaisyydet.max()
					verkot = _muutto_verkot(r[1], maxf((r[0] as Vector3).distance_to(r[1]) * kmax * 1.3 + 4.0, 8.0))
				var peitto := not esteet.is_empty() and _muutto_peittaa(r[0], r[1], tp, esteet)
				var lk := _muutto_leikattu(r[0], r[1], leikattu)
				var ehja := _muutto_alueella(r[0], r[1], pts, ala)
				var p := absf(a) * 0.002 + absf(jk) * 0.03 + (k - 1.0) * 2.5 + (10.0 if peitto else 0.0) + 4.0 * lk.x \
					+ (1.5 * lk.y if mukaan else 0.0) + (0.0 if ehja else 6.0) + (3.0 if r[2] else 0.0)
				if p >= paras:
					continue
				n += 1
				var piilo := _muutto_piilossa(r[0], tp, verkot)
				p += 12.0 * piilo + (2.0 if piilo > 0.0 else 0.0)
				if p >= paras:
					continue
				var et := _muutto_etuala(r[0], r[1], tp, verkot)
				if et > MUUTTO_ETUALA_MAX:
					p += 2.0 + 10.0 * (et - MUUTTO_ETUALA_MAX)
				if p < paras:
					paras = p
					tulos = r
					tieto = {"kulma": a, "jyrkkyys": jk, "taakse": k, "peitto": peitto, "piilossa": snappedf(piilo, 0.01),
						"etuala": snappedf(et, 0.001), "leikattu": lk.x, "ulkona": lk.y, "ehja": ehja, "seinalla": r[2],
						"pisteet": snappedf(p, 0.01)}
	if muutto_cast.has("kuvat"):
		muutto_cast.kuvat[nimi] = tieto
	if B.diag():
		print("MUUTTO kuvakulma %s: %s, kamera %s, lähin verkko kuvan keskellä %s, %d verkkoa, %d/%d ehdokasta mitattu, laskenta %d ms" % [nimi,
			str(tieto), (tulos[0] as Vector3).snapped(Vector3.ONE * 0.01), _muutto_lahin_verkko(tulos[0], tulos[1], verkot),
			verkot.size(), n, jyrkkyydet.size() * etaisyydet.size() * kulmat.size(), Time.get_ticks_msec() - t0])
	_cam.global_transform = tr
	return tulos


## Kameran suunta d (kohti katsepistettä) deg astetta jyrkemmäksi alas (negatiivinen = loivemmaksi), kallistus 0..65°.
static func _muutto_jyrkempi(d: Vector3, deg: float) -> Vector3:
	if is_zero_approx(deg):
		return d.normalized()
	var v := Vector3(d.x, 0.0, d.z)
	if v.length() < 1e-4:
		return d.normalized()
	v = v.normalized()
	var alas := clampf(asin(clampf(-d.normalized().y, -1.0, 1.0)) + deg_to_rad(deg), 0.0, deg_to_rad(65.0))
	return (v * cos(alas) + Vector3.DOWN * sin(alas)).normalized()


## Osuus toiminnan pisteistä (pts), jotka kiinteä kappale piilottaa kamerasta pos (talo, katto, aita, kyltti: törmäyskappaleet
## _muutto_sade ja näkyvät verkot, ks. _muutto_verkot); osuma 0,3 m:n päässä pisteestä ei piilota (maa jalan alla, seinä
## selän takana). Välianimaation omat hahmot ja kulkuneuvot eivät piilota (ne ovat _muutto_peittaa:n esteitä).
func _muutto_piilossa(pos: Vector3, pts: Array, verkot: Array) -> float:
	if pts.is_empty():
		return 0.0
	var piilossa := 0
	for p: Vector3 in pts:
		var v := p - pos
		var dist := v.length()
		if dist < 0.5:
			continue
		var d := v / dist
		if not _muutto_sade(pos, pos + d * (dist - 0.3)).is_empty() or not _muutto_verkko_osuma(pos, d, dist - 0.3, verkot).is_empty():
			piilossa += 1
	return float(piilossa) / float(pts.size())


## Montako kappaletta (joukot: kunkin kulmapisteet maailmassa) on vain osittain kuvassa (x) ja montako kokonaan poissa (y)
## kamerasta pos katsepisteeseen look: kuva-ala = palkkien väli koko leveydeltä. Kokonaan kuvassa = reunavaran sisällä
## (kameran hidas ajo kohti katsepistettä ei leikkaa reunalla olevaa); poissa = ei osu kuva-alaan. Liikuttaa _cam:ia.
func _muutto_leikattu(pos: Vector3, look: Vector3, joukot: Array) -> Vector2i:
	_cam.global_position = pos
	_cam.look_at(look, Vector3.UP)
	var vp := get_viewport().get_visible_rect().size
	var kuva := Rect2(0.0, vp.y * 0.11, vp.x, vp.y * 0.78)
	var sisa := kuva.grow_individual(-vp.x * 0.04, -vp.y * 0.03, -vp.x * 0.04, -vp.y * 0.03)
	var osin := 0
	var pois := 0
	for j: Array in joukot:
		var takana := 0
		var mn := Vector2(INF, INF)
		var mx := -mn
		for p: Vector3 in j:
			if _cam.is_position_behind(p):
				takana += 1
				continue
			var s := _cam.unproject_position(p)
			mn = mn.min(s)
			mx = mx.max(s)
		var r := Rect2(mn, mx - mn)
		if takana == j.size() or not kuva.intersects(r):
			pois += 1
		elif takana > 0 or not sisa.encloses(r):
			osin += 1
	return Vector2i(osin, pois)


## Ovatko rajattavat pisteet omalla alueellaan (ala: pystyalue ruudun korkeudesta, oletus palkkien väli; 2 %:n vara)
## kamerasta pos katsepisteeseen look: _muutto_rajaa siirtää kameran seinän eteen, jolloin rajaus voi rikkoutua.
## Liikuttaa _cam:ia.
func _muutto_alueella(pos: Vector3, look: Vector3, pts: Array, ala: Vector2) -> bool:
	_cam.global_position = pos
	_cam.look_at(look, Vector3.UP)
	var vp := get_viewport().get_visible_rect().size
	var y := ala if ala.x >= 0.0 else Vector2(0.11, 0.89)
	for p: Vector3 in pts:
		if _cam.is_position_behind(p):
			return false
		var s := _cam.unproject_position(p)
		if s.x < -vp.x * 0.02 or s.x > vp.x * 1.02 or s.y < vp.y * (y.x - 0.02) or s.y > vp.y * (y.y + 0.02):
			return false
	return true


## Kuva-alasta osuus, jonka peittää lähellä oleva kiinteä kappale (seinä, ovenpieli, kyltti, katos): 16 x 9 säteen
## ruudukko palkkien välissä kamerasta pos katsepisteeseen look; säteen lähin osuma lähempänä kuin toiminnan (tp)
## lähin piste - 0,3 m eli etualalla (talon seinä toiminnan vierellä on miljöötä; seinä, joka peittää kävelevän toiminnan
## loppupään, sakotetaan erikseen: _muutto_piilossa). Osumat törmäyskappaleista (_muutto_sade: ei maastoa eikä
## liikkuvia) ja näkyvistä verkoista (verkot, _muutto_verkot: myös kyltit, listat ja talon osat ilman törmäystä; kameran
## ollessa verkon sisällä takapinnat osuvat). Vaakapinta (laituri, porras, piha, loiva katto: osuman normaali ylös) ei
## peitä. Liikuttaa _cam:ia.
func _muutto_etuala(pos: Vector3, look: Vector3, tp: Array, verkot: Array = []) -> float:
	_cam.global_position = pos
	_cam.look_at(look, Vector3.UP)
	var lahin := INF
	for p: Vector3 in tp:
		lahin = minf(lahin, pos.distance_to(p))
	if lahin < 0.7 or lahin == INF:
		return 0.0
	var pituus := lahin - 0.3
	var lahella := []  # kameran lähellä olevat verkot (ehdokkaan rajauslaatikko)
	var alue := AABB(pos - Vector3.ONE * pituus, Vector3.ONE * pituus * 2.0)
	for v: Array in verkot:
		if (v[1] as AABB).intersects(alue):
			lahella.append(v)
	var vp := get_viewport().get_visible_rect().size
	var osui := 0
	for iy in 9:
		for ix in 16:
			var s := Vector2((ix + 0.5) / 16.0 * vp.x, lerpf(0.11, 0.89, (iy + 0.5) / 9.0) * vp.y)
			var o := _cam.project_ray_origin(s)
			var d := _cam.project_ray_normal(s)
			var paras := pituus
			var n := Vector3.UP
			var hit := _muutto_sade(o, o + d * pituus)
			if not hit.is_empty():
				paras = o.distance_to(hit.position)
				n = hit.normal
			var vh := _muutto_verkko_osuma(o, d, paras, lahella)
			if not vh.is_empty():
				paras = vh[0]
				n = vh[1]
			if paras < pituus and absf(n.y) < 0.7:
				osui += 1
	return float(osui) / 144.0


## Lähin osuma verkoista (verkot: _muutto_verkot) säteellä o + d * t, t < pituus: [t, normaali maailmassa] tai tyhjä.
func _muutto_verkko_osuma(o: Vector3, d: Vector3, pituus: float, verkot: Array) -> Array:
	var out: Array = []
	var b := o + d * pituus
	for v: Array in verkot:
		if (v[1] as AABB).intersects_segment(o, b) == null:
			continue
		var mi: MeshInstance3D = v[0]
		var tri: TriangleMesh = v[2]
		var inv := mi.global_transform.affine_inverse()
		var h := tri.intersect_ray(inv * o, inv.basis * d)
		if h.is_empty():
			continue
		var wp: Vector3 = mi.global_transform * (h["position"] as Vector3)
		var t := o.distance_to(wp)
		if t < pituus:
			pituus = t
			out = [t, (mi.global_basis * (h["normal"] as Vector3)).normalized()]
	return out


## Näkyvät verkot katsepisteen c ympäriltä (säde r) kuvan peittävyyden mittaukseen (_muutto_etuala): MeshInstance3D:t
## kolmioverkkoineen (Mesh välimuistittaa ne), myös yhdistetyt pienet kappaleet (build.gd, meta "draped": kyltit, listat),
## ei välianimaation omia solmuja (_props: lavastus, hahmot, kulkuneuvot), ei piilotettuja eikä hahmojen ihoa.
## [[verkko, rajauslaatikko maailmassa, TriangleMesh]].
func _muutto_verkot(c: Vector3, r: float) -> Array:
	var out := []
	var alue := AABB(c - Vector3.ONE * r, Vector3.ONE * r * 2.0)
	var pino: Array = [get_tree().current_scene]
	while not pino.is_empty():
		var n: Node = pino.pop_back()
		if n == null or n == _props or (n is Node3D and not (n as Node3D).visible) or (n is CanvasItem):
			continue
		pino.append_array(n.get_children())
		if not n is MeshInstance3D:
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null:
			continue
		var wa := mi.global_transform * mi.mesh.get_aabb()
		if not wa.intersects(alue):
			continue
		var tri := mi.mesh.generate_triangle_mesh()
		if tri != null:
			out.append([mi, wa, tri])
	return out


## Testin ja vianetsinnän apu: kuvan keskisäteen lähin verkko (nimi ja etäisyys) kamerasta pos katsepisteeseen look.
func _muutto_lahin_verkko(pos: Vector3, look: Vector3, verkot: Array) -> String:
	var d := (look - pos).normalized()
	var paras := 200.0
	var nimi := "-"
	for v: Array in verkot:
		var vh := _muutto_verkko_osuma(pos, d, paras, [v])
		if not vh.is_empty():
			paras = vh[0]
			nimi = "%s %.2f m" % [String((v[0] as Node).get_path()).get_file(), paras]
	return nimi


## Säde a -> b muihin kuin maastoon ja liikkuviin kappaleisiin (talot, aidat, kalusteet): osuma tai tyhjä.
func _muutto_sade(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 0xFFFFFFFF & ~MuuttoMaasto.COLLISION_LAYER)
	var ex: Array[RID] = []
	for i in 4:
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not (hit.collider is CharacterBody3D or hit.collider is RigidBody3D):
			return hit
		ex.append(hit.rid)
	return {}


# --- Ilta linnalla Helenan kanssa (luku 7 Kajaani, rikos/helena.gd) -------------------------------------------------

const HL_MESSENIUS := "Messenius istu tuolla vankina. Mää en jaksais viikkoakaan."
const HL_ILMOITUS := "Kato. Kaks huonetta ja keittiö. Tämä vois olla meiän."
const HL_VALI := 0.95  # parin väli (m)
const HL_PAPERI := Vector2(0.17, 0.22)  # vuokrailmoituksen lehtileike (leveys, korkeus)
const HL_PAPERI_MIN_PX := 40.0  # leike ruudulla vähintään (CLAUDE.md: pienet esineet näkyviin)
const HL_KIERROT := [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0, 90.0, -90.0]
## Testikoukku (kajaani_helena): {"st", "helena", "hero", "paperi", "kuvat": {kohta: {"ok", "d", "kierto", "paperi_px"}}}.
var helena_linna_cast := {}
var _hl_tolppa := Vector3.INF  # lipputangon juuri (ei törmäystä): _hl_vapaa estää näkymän sen läpi


## Ilta linnan raunioilla (luku 7, docs/tarinarunko.md): Helena ja sankari seisovat iltavalossa linnan itäosan huoneessa
## kasvot länteen (Messeniuksen vankitorni ja ilta-aurinko). Helena: "Messenius istu tuolla vankina..." ja kääntyy
## sitten sankariin päin ja näyttää vuokrailmoituksen molemmin käsin (IK, kämmenet leikkeen reunoilla): "Kato. Kaks
## huonetta ja keittiö. Tämä vois olla meiän." Lopuksi otsikko. p = rikos/helena.gd linna_paikat(): "at" parin keskellä
## maan pinnalla, "fwd" katse (vaakasuora), "kohde" torni, "maa" (maailman piste -> maan pinnalla). pelaaja = ulkonäkö.
## Kamera rajataan laskemalla (_hl_kuva: hahmot ja leike ruudulla sovitulla alueella, ei raunion muuria edessä).
## Ei kirjoita pelin tilaa; done kerran, kohtauksen solmut vapautuvat _end:ssä.
## Testikohdat (test_pysayta): "linna_alku", "linna_messenius", "linna_ilmoitus", "linna_otsikko".
func helena_linna(p: Dictionary, pelaaja: Dictionary, done: Callable) -> void:
	_begin()
	helena_linna_cast = {"kuvat": {}}
	_hl_tolppa = p.get("tolppa", Vector3.INF)
	await _fade_to(1.0, 0.5)
	for n in hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_cam.current = true
	_cam.fov = 45.0
	var st := _farm_stage(p.at, p.fwd, p.maa)
	# Paikallinen kehys: -Z = katse länteen (torni ja aurinko), +X = parin oikea puoli. Helena vasemmalla.
	var hl := Vector3(-HL_VALI / 2.0, 0, 0)
	var pl := Vector3(HL_VALI / 2.0, 0, 0)
	var kohde_l: Vector3 = (st.g as Node3D).to_local(p.kohde)
	var he := _farm_person(st, HELENA, hl, kohde_l)
	var hero := _farm_person(st, pelaaja, pl, kohde_l, true)
	var paperi := _hl_paperi()
	paperi.visible = false
	_props.add_child(paperi)
	helena_linna_cast.merge({"st": st, "helena": he, "hero": hero, "paperi": paperi})
	var fwd: Vector3 = (p.fwd as Vector3).normalized()
	var side := fwd.cross(Vector3.UP).normalized()  # maailman +X paikallisesti (parin oikea)
	var mid: Vector3 = (st.tg as Callable).call(Vector3.ZERO)
	var pts_pari := func(kupla: Node3D) -> Array:
		var a: Array = []
		for ch: Node3D in [he, hero]:
			a.append(ch.global_position + Vector3(0, 0.1, 0))
			a.append(ch.global_position + Vector3(0, 1.8, 0))
		if kupla != null:
			a.append(kupla.to_global(Vector3(0, 2.1, 0)))
		return a
	# 1. Yleiskuva ylhäältä lännestä: pari raunioiden keskellä muurien välissä, kasvot iltaan päin.
	_iltavalo()
	var kajo := OmniLight3D.new()  # matala aurinko lännestä parin kasvoihin (muurit varjostavat pihan)
	kajo.light_color = Color(1.0, 0.72, 0.46)
	kajo.light_energy = 2.2
	kajo.omni_range = 11.0
	kajo.omni_attenuation = 0.8
	_props.add_child(kajo)
	kajo.global_position = mid + fwd * 4.0 + side * 1.2 + Vector3(0, 3.0, 0)
	_sub.text = "Kajaanin linnan rauniot, ilta."
	var k1 := _hl_kuva("linna_alku", mid + Vector3(0, 1.0, 0), _hl_suunnat(-fwd + side * 0.25 + Vector3(0, -0.55, 0), 1.0),
		pts_pari.call(null), Rect2(0.2, 0.3, 0.6, 0.55), 4.0, 16.0)
	_fade_to(0.0, 0.6)
	await _hl_ajo(k1, 0.06, 3.5)
	await _testikohta("linna_alku")
	# 2. Messenius: Helena puhuu tornia katsoen, kamera edestä.
	_sub.text = ""
	he.play("Idle_Talking", 0.2)
	_farm_say(st, he, "Helena", HL_MESSENIUS)
	var k2 := _hl_kuva("linna_messenius", mid + Vector3(0, 1.35, 0), _hl_suunnat(-fwd + side * 0.3 + Vector3(0, -0.12, 0), 1.0),
		[he.global_position + Vector3(0, 0.9, 0), hero.global_position + Vector3(0, 0.9, 0), he.global_position + Vector3(0, 1.8, 0),
		hero.global_position + Vector3(0, 1.8, 0), he.to_global(Vector3(0, 2.95, 0))], Rect2(0.06, 0.12, 0.88, 0.76), 1.6, 12.0)
	await _hl_ajo(k2, 0.05, _puhekesto(3.6, "Helena", HL_MESSENIUS))
	await _testikohta("linna_messenius")
	he.play("Idle", 0.25)
	_farm_say(st, he, "", "")
	# 3. Ilmoitus: kääntyvät toisiinsa päin, Helena näyttää leikkeen. Kamera sankarin olan yli.
	_face(he, pl)
	_face(hero, hl)
	paperi.visible = true
	he.play("Idle_Talking", 0.2)
	var pito := he.create_tween().set_loops()  # sidottu hahmoon: loppuu, jos kohtauksen solmut vapautuvat kesken
	pito.tween_method(func(_v: float) -> void: _hl_pida(he, hero, paperi), 0.0, 1.0, 1.0)
	_hl_pida(he, hero, paperi)
	await get_tree().process_frame
	_hl_pida(he, hero, paperi)
	_sub.text = "Helena: \"%s\"" % HL_ILMOITUS  # tekstityksenä: kupla veisi kameran kauas ja leike jäisi pieneksi
	Sfx.speak("helena", HL_ILMOITUS, he)
	var olka: Vector3 = hero.global_position + Vector3(0, 1.45, 0)
	var k3 := _hl_kuva("linna_ilmoitus", paperi.global_position.lerp(he.global_position + Vector3(0, 1.6, 0), 0.5),
		_hl_suunnat(he.global_position + Vector3(0, 1.3, 0) - olka + fwd * 0.45, 0.5),
		[he.global_position + Vector3(0, 1.85, 0), he.global_position + Vector3(0, 1.0, 0)]
		+ _hl_kulmat(paperi), Rect2(0.08, 0.13, 0.84, 0.59), 1.0, 5.0, paperi)
	await _hl_ajo(k3, 0.04, maxf(4.0, Sfx.voice_length("helena", HL_ILMOITUS) + VOICE_TAIL))
	await _testikohta("linna_ilmoitus")
	he.play("Idle", 0.3)
	_sub.text = ""
	# 4. Otsikko: pari edestä (lännestä) ylös nostetun nauhan alla.
	_farm_title("LINNAN ILTA", "Kaks huonetta ja keittiö.")
	_band.visible = true
	var k4 := _hl_kuva("linna_otsikko", mid + Vector3(0, 1.55, 0), _hl_suunnat(-fwd + side * 0.2 + Vector3(0, -0.05, 0), 1.0),
		pts_pari.call(null), Rect2(0.08, 0.34, 0.84, 0.54), 2.0, 14.0)
	await _hl_ajo(k4, 0.05, 3.0)
	await _testikohta("linna_otsikko")
	st.bubble.queue_free()
	helena_linna_cast = {}
	await _end(done)


## Matalan auringon väri kohtauksen ajaksi: kello 20–21 pelin aurinko on vielä päivän värinen. main.gd _day_rhythm palauttaa
## valon ja taivaan, kun välianimaatio on ohi.
func _iltavalo() -> void:
	sun.light_color = Color(1.0, 0.68, 0.42)
	var taivas := env.sky.sky_material as ShaderMaterial if env.sky != null else null
	if taivas != null:
		taivas.set_shader_parameter("top_color", Color(0.2, 0.3, 0.56))
		taivas.set_shader_parameter("horizon_color", Color(0.98, 0.68, 0.46))
		taivas.set_shader_parameter("cloud_light", Color(1.0, 0.78, 0.62))


## Kamerasuunnat: perussuunta kierrettynä HL_KIERROT-kulmilla pystyakselin ympäri (laaja = osuus kulmista).
func _hl_suunnat(base: Vector3, laaja: float) -> Array:
	var out: Array = []
	var n := maxi(1, roundi(HL_KIERROT.size() * laaja))
	for a: float in HL_KIERROT.slice(0, n):
		out.append([base.normalized().rotated(Vector3.UP, deg_to_rad(a)), a])
	return out


## Leikkeen kulmat maailmassa (rajaus: koko leike kuvaan).
func _hl_kulmat(paperi: Node3D) -> Array:
	var a: Array = []
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			a.append(paperi.to_global(Vector3(HL_PAPERI.x * sx, HL_PAPERI.y * sy, 0)))
	return a


## Kameran paikka laskemalla: katse kohti look suunnista dirs ([suunta, kierto]) järjestyksessä; etäisyys kasvaa d_min:stä,
## kunnes kaikki pisteet osuvat ruudun alueelle ala (osuudet) eikä kiinteä kappale peitä yhtäkään pistettä tai ole
## kameran ja katsepisteen välissä (hahmot ja liikkuvat kappaleet ohitetaan). paperi: leikkeen leveys ruudulla
## vähintään HL_PAPERI_MIN_PX (muuten kamera lähemmäs tai seuraava suunta). Ellei mikään kelpaa, ensimmäinen ruudulle
## mahtuva (ok = false, testi raportoi). Piste voi olla myös [piste, osuus]: pisteen yläpuolelle alueen yläreunaan asti
## varataan osuus ruudun korkeudesta (ylöspäin kasvava puhekupla, _kupla_osuus; kuplan koko ruudulla ei riipu
## etäisyydestä, joten varausta ei voi antaa metreinä).
func _hl_kuva(nimi: String, look: Vector3, dirs: Array, pts: Array, ala: Rect2, d_min: float, d_max: float,
		paperi: Node3D = null, etuala := false) -> Dictionary:
	var vs := get_viewport().get_visible_rect().size
	var vara := {}
	var varaus: Array = []  # osuus ruudun korkeudesta pisteen yläpuolelle
	var pp: Array = []
	for t in pts:
		pp.append(t[0] if t is Array else t)
		varaus.append(t[1] if t is Array else 0.0)
	pts = pp
	if _hl_tolppa != Vector3.INF:  # ensin suunnat, joissa lipputanko ei ole etualalla ruudun poikki
		var vapaat := dirs.filter(func(dk: Array) -> bool: return not _hl_tolppa_edessa(look, dk[0], d_min))
		dirs = vapaat + dirs.filter(func(dk: Array) -> bool: return not dk in vapaat)
	for dk: Array in dirs:
		var dn: Vector3 = dk[0]
		var d := d_min
		while d <= d_max:
			var pos := look - dn * d
			var sis := pos.y > _maa(pos, pos.y - 1.0) + 0.4
			if sis:
				_cam.global_position = pos
				_cam.look_at(look, Vector3.UP)
				for i in pts.size():
					var q: Vector3 = pts[i]
					var sp: Vector2 = _cam.unproject_position(q) / vs
					if _cam.is_position_behind(q) or not ala.has_point(sp) or sp.y < ala.position.y + float(varaus[i]):
						sis = false
						break
			if sis:
				var px := 0.0
				if paperi != null:
					px = _cam.unproject_position(paperi.to_global(Vector3(HL_PAPERI.x / 2.0, 0, 0))).distance_to(
						_cam.unproject_position(paperi.to_global(Vector3(-HL_PAPERI.x / 2.0, 0, 0))))
				var r := {"pos": pos, "look": look, "ok": true, "d": d, "kierto": dk[1], "paperi_px": px}
				if vara.is_empty():
					vara = r.duplicate()
					vara.ok = false
				if (paperi == null or px >= HL_PAPERI_MIN_PX) and _hl_vapaa(pos, look) \
						and pts.all(func(q: Vector3) -> bool: return _hl_vapaa(pos, q)) \
						and (not etuala or _hl_etuala_vapaa(pos, d)):
					helena_linna_cast.kuvat[nimi] = r
					return r
				break  # ruudulle mahtuu: kauempaa peitto vain pahenee, seuraava suunta
			d += maxf(0.1, d * 0.04)
	if vara.is_empty():
		vara = {"pos": look - (dirs[0][0] as Vector3) * d_max, "look": look, "ok": false, "d": d_max, "kierto": dirs[0][1], "paperi_px": 0.0}
	helena_linna_cast.kuvat[nimi] = vara
	print("HELENA_LINNA rajaus %s ei löytynyt peitotta: käytetään %s" % [nimi, str(vara)])
	# Mikä peittää (varakamerasta): katsepiste ja pisteet, ensimmäinen kiinteä este.
	var vp: Vector3 = vara.pos
	for i in pts.size() + 1:
		var q: Vector3 = look if i == pts.size() else pts[i]
		if not _hl_vapaa(vp, q):
			var rq := PhysicsRayQueryParameters3D.create(vp, vp.move_toward(q, vp.distance_to(q) - 0.12))
			var hit := get_world_3d().direct_space_state.intersect_ray(rq)
			print("HELENA_LINNA  peitossa %s %s: %s" % ["katse" if i == pts.size() else "piste %d" % i, q,
				(hit.collider as Node).get_path() if not hit.is_empty() and hit.collider is Node else "tolppa"])
	return vara


## Etuala (_hl_kuva etuala): säteet kamerasta ruudun reunoille ja kulmiin (5 x 3 pistettä, 6 % reunasta) eivät osu
## pystysuoraan kiinteään pintaan lähempänä kuin 70 % katse-etäisyydestä (talon nurkka tai seinä kuvan reunassa). Kamera on jo
## asetettu (_cam).
func _hl_etuala_vapaa(pos: Vector3, d: float) -> bool:
	var vs := get_viewport().get_visible_rect().size
	for ix in 5:
		for iy in 3:
			var sp := Vector2(lerpf(0.06, 0.94, ix / 4.0), lerpf(0.16, 0.84, iy / 2.0)) * vs
			var dn := _cam.project_ray_normal(sp)
			var q := PhysicsRayQueryParameters3D.create(pos, pos + dn * d * 0.7)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and not (hit.collider is CharacterBody3D or hit.collider is RigidBody3D) \
					and (hit.normal as Vector3).y < 0.7:  # maa ja lattiat (pinta ylöspäin) eivät ole etualan esteitä
				return false
	return true


## Lipputanko kameran ja katsepisteen välissä ruudun alueella, kun kamera katsoo suuntaan dn (vaakakulma alle 40° katseesta).
func _hl_tolppa_edessa(look: Vector3, dn: Vector3, d_min: float) -> bool:
	var f := Vector2(dn.x, dn.z).normalized()
	for k: float in [1.0, 1.7]:  # lähin ja todennäköinen kuvausetäisyys
		var r := Vector2(_hl_tolppa.x - look.x, _hl_tolppa.z - look.z) + f * d_min * k
		if r.length() < d_min * k * 1.15 and f.dot(r.normalized()) > cos(deg_to_rad(40.0)):
			return true
	return false


## Säde a -> b (lopusta 0,12 m vara) ilman kiinteää estettä; hahmot ja liikkuvat kappaleet ohitetaan.
func _hl_vapaa(a: Vector3, b: Vector3) -> bool:
	var l := a.distance_to(b)
	if l < 0.2:
		return true
	if _hl_tolppa != Vector3.INF:  # lipputanko (säde 0,08 m + vara) vaakatasossa janan a-b lähellä
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var t2 := Vector2(_hl_tolppa.x, _hl_tolppa.z)
		var u := clampf((t2 - a2).dot(b2 - a2) / maxf((b2 - a2).length_squared(), 0.0001), 0.0, 1.0)
		if (a2 + (b2 - a2) * u).distance_to(t2) < 0.3 and u < 0.98:
			return false
	var q := PhysicsRayQueryParameters3D.create(a, a.move_toward(b, l - 0.12))
	var ex: Array[RID] = []
	for i in 6:
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
			ex.append(hit.rid)
			continue
		return false
	return true


## Kameran hidas ajo kohti katsepistettä (osuus matkasta) sec sekunnissa laskemastaan paikasta.
func _hl_ajo(k: Dictionary, osuus: float, sec: float) -> void:
	var a: Vector3 = k.pos
	var b: Vector3 = a.lerp(k.look, osuus)
	var t0 := _now_ms()
	while true:
		var u := clampf((_now_ms() - t0) / 1000.0 / sec, 0.0, 1.0)
		_cam.global_position = a.lerp(b, u * u * (3.0 - 2.0 * u))
		_cam.look_at(k.look, Vector3.UP)
		if u >= 1.0:
			break
		await get_tree().process_frame


## Helena näyttää leikettä avoimella oikealla kämmenellä rinnan edessä sankaria kohti (aiemmat nipistysotteet jättivät
## sormet leikkeen läpi tai sen eteen): ranne IK:lla eteen, kämmen ylös ja hieman sisään (palm_on), sormet suorina
## (set_open_hand). Leike lepää kämmenellä kallistettuna sankariin päin (HL_KALLISTUS), yläreuna Helenaan päin, jolloin
## teksti on sankarin suunnasta oikein päin. Leikkeen taso nostetaan käden luiden yläpuolelle (sormet eivät painu läpi).
const HL_KALLISTUS := 38.0  # leikkeen kallistus vaakatasosta sankaria kohti (astetta)


func _hl_pida(he: Node3D, hero: Node3D, paperi: Node3D) -> void:
	if not is_instance_valid(he) or not is_instance_valid(hero) or not is_instance_valid(paperi):
		return
	var to: Vector3 = he.to_local(hero.global_position)
	var f := Vector3(to.x, 0, to.z).normalized()  # sankaria kohti (hahmon avaruudessa)
	var right := f.cross(Vector3.UP).normalized()  # Helenan oikea
	var head: Vector3 = he.bone_position("Head")
	var hold := Vector3(head.x, head.y - 0.48, head.z) + f * 0.36 + right * 0.06
	var fingers := (f * 0.85 - right * 0.25 + Vector3.UP * 0.1).normalized()
	var wrist := hold - fingers * 0.08
	he.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", wrist, wrist + right * 0.35 + Vector3(0, -0.5, 0) - f * 0.1)
	he.set_ik_orient("arm_r", Pose.palm_on(fingers, (Vector3.UP - right * 0.5).normalized(), false), 1.0)
	he.set_open_hand("_r", 0.9)
	var a := deg_to_rad(HL_KALLISTUS)
	var z := (Vector3.UP * cos(a) + f * sin(a)).normalized()  # etupuoli ylös ja sankariin
	var y := (-f - z * (-f).dot(z)).normalized()  # yläreuna Helenaan päin
	var pb := Basis(y.cross(z), y, z)
	var kammen: Vector3 = (he.bone_position("hand_r") + he.bone_position("middle_01_r")) / 2.0
	var yli := 0.0
	for bn in ["hand_r", "thumb_03_r", "index_03_r", "middle_03_r", "ring_03_r", "pinky_03_r", "index_01_r", "pinky_01_r"]:
		yli = maxf(yli, (he.bone_position(bn) - kammen).dot(z))
	var c := kammen + z * (yli + 0.016) + y * 0.02
	paperi.global_transform = he.global_transform * Transform3D(pb, c)


## Vuokrailmoituksen lehtileike: kellertävä paperi, otsikko ja tekstirivit painettuna (Label3D pinnassa, ei kyltti).
## Origo keskellä, etupuoli +Z.
func _hl_paperi() -> Node3D:
	var n := Node3D.new()
	n.name = "Vuokrailmoitus"
	B.mesh(n, B.boxm(Vector3(HL_PAPERI.x, HL_PAPERI.y, 0.002)), Vector3.ZERO, Color(0.93, 0.9, 0.8))
	B.mesh(n, B.boxm(Vector3(HL_PAPERI.x * 0.86, 0.004, 0.0005)), Vector3(0, HL_PAPERI.y * 0.27, 0.0013), Color(0.15, 0.15, 0.15))
	var t := Label3D.new()
	t.text = "VUOKRATAAN"
	t.font_size = 48
	t.pixel_size = 0.0004
	t.modulate = Color(0.08, 0.08, 0.1)
	t.outline_size = 0
	t.double_sided = false
	t.alpha_cut = Label3D.ALPHA_CUT_DISCARD  # läpinäkyvyyden lajittelu ei piilota tekstiä paperin taakse
	t.position = Vector3(0, HL_PAPERI.y * 0.36, 0.0018)
	n.add_child(t)
	var r := Label3D.new()
	r.text = "2 h + k, 52 m²\nKeskusta, Kajaani\nHeti vapaa.\nPuh. iltaisin"
	r.font_size = 34
	r.pixel_size = 0.0004
	r.modulate = Color(0.12, 0.12, 0.14)
	r.outline_size = 0
	r.double_sided = false
	r.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	r.position = Vector3(0, -HL_PAPERI.y * 0.08, 0.0018)
	n.add_child(r)
	return n


# --- Luku 8: loppukohtaukset (#170, docs/tarinarunko.md "Loput", rikos/muutto_kajaani.gd) ------------------------
## Muuttopäivän aamu Kajaanin kämpän ovella: muuttolaatikot oven vieressä ja lopun hahmot (oikeat 3D-hahmot, Looks.make)
## lyhyin repliikein, lopuksi otsikko ja jälkikirjoitus. Loppu 7 on Paapelin pihalla (p.paapeli). n = -7: Santtu tuo
## mökin avaimet (ei otsikkoa; valinta keskustelussa kohtauksen jälkeen). Kamera rajataan laskemalla kuten linnan
## illassa (_hl_kuva: hahmot ruudun alueelle, ei kiinteää estettä edessä). Ei kirjoita pelin tilaa; done kerran.
## p: "at" oven edusta maassa, "fwd" ovelta ulos (vaakasuora), "maa" (maailman piste -> maan pinnalla), "kyltti" (valinn.:
## rapun kyltin yläreuna maailmassa, yleiskuvaan).
## cast: "pelaaja", "santtu", "masa", "poliisi" (ulkonäöt), "vaimo" (jälkikirjoitus 4–6), "talbot".
## Testikohdat (test_pysayta): "loppu_alku", "loppu_repliikki_<i>", "loppu_otsikko" (ja loppu 3: "loppu_kortti").
const LOPPU_POMO := {"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.14, 0.14, 0.17), "shoes": Color(0.05, 0.05, 0.05),
	"shoe": "nauhakenka", "hair": "Hair_Buzzed", "hair_color": Color(0.12, 0.1, 0.08), "height": 1.86, "belly": 0.15}
const LOPPU_KORTTI := "HUUMEET ON VAARALLISIA. OIKEASTI."
const KUPLA_YLOS := 2.0  # repliikkikuplan ankkuri puhujan origosta (m); kupla kasvaa tästä ylöspäin (_farm_say, _hl_kuva varaus)
const LOPPU_VAIMO := "Jossain joku kysyi puhelimessa, onko hän kunnossa. Ihan normipäivää."
## n -> {"otsikko", "ala", "hahmot": [[rooli, paikallinen paikka]], "repliikit": [[hahmon indeksi, nimi, repliikki]],
## "tuoli", "kassi"}. Paikallinen kehys: -Z = ovelta kadulle, +X = oikealle kadulta katsoen vasemmalle (ovelta oikealle).
const LOPPU_KOHTAUS := {
	1: {"otsikko": "PIDÄTETTY", "ala": "Kajaanin putka. Vuoden päästä Santtu hakee vankilan portilta: \"Patja on vielä kuistilla.\"",
		"hahmot": [["pelaaja", Vector3(0.45, 0, -1.1)], ["poliisi", Vector3(-0.55, 0, -2.0)]],
		"repliikit": [[1, "Roivainen", "Muuttopäivä, vai? Kuorma jää purkamatta. Sää lähet mun kyydissä."]]},
	2: {"otsikko": "PERINTÄ", "ala": "Kassi lensi ikkunasta. Sankari seisoo taas Paapelin pihassa, vain kassi mukana. Kehä sulkeutuu.",
		"hahmot": [["pelaaja", Vector3(0.45, 0, -1.1)], ["pomo", Vector3(0.0, 0, -0.45)]],
		"repliikit": [[1, "Pomo", "Uus kämppä, vanha velka. Pomo ei unohda."]], "kassi": true},
	3: {"otsikko": "KURIIRI", "ala": "Rahaa on, ja uusi kämppä on hieno. Helena ei vastaa puhelimeen, eikä Santtu soita.",
		"hahmot": [["pelaaja", Vector3(0.2, 0, -1.2)]],
		"repliikit": [[0, "Sankari", "Hieno kämppä. Hiljasta."]], "kortti": true},
	4: {"otsikko": "HARMAA MIES", "ala": "Yhteinen kämppä ja koju torilla. Elämä on uomissaan, melkein. Santtu tuli tupaantuliaisiin, mutta jätti kahvit kesken.",
		"hahmot": [["pelaaja", Vector3(0.5, 0, -1.2)], ["helena", Vector3(-0.5, 0, -1.4)]],
		"repliikit": [[1, "Helena", "Mistä nää tavarat oikein tulee?"], [0, "Sankari", "Torilta. Ei kuitteja, ei kysymyksiä."]]},
	5: {"otsikko": "YKSIN KAJAANISSA", "ala": "Yksiö ja työvuoro. Hiljainen, mutta toiveikas: Helena ohitti kadulla ja hymyili.",
		"hahmot": [["pelaaja", Vector3(0.2, 0, -1.2)]],
		"repliikit": [[0, "Sankari", "Santtu? Ens lauantaina saunaan?"]]},
	6: {"otsikko": "NORMIPÄIVÄ", "ala": "Illalla saunan jälkeen sankari näytti Helenalle uuden pelinsä, jossa Helena on mukana. Helena: \"No, ihan näytän ittelleni.\"",
		"hahmot": [["pelaaja", Vector3(0.35, 0, -1.2)], ["helena", Vector3(-0.55, 0, -1.3)], ["santtu", Vector3(1.4, 0, -2.0), true],  # true = savukala kädessä
			["masa", Vector3(-1.5, 0, -2.2)]],
		"repliikit": [[3, "Masa", "Talbot veti kuorman ku juna!"], [2, "Santtu", "Savukalaa tupaantuliaisiksi."],
			[1, "Helena", "Kaks huonetta ja keittiö. Meiän."]], "tuoli": true},
	7: {"otsikko": "PAAPELIN ISÄNTÄ", "ala": "Santtu lähti siskonsa luo Ouluun. Helena muutti Paapeliin, ja sankarista tuli se, joka istuu kannolla kahvikupin kanssa.",
		"hahmot": [["pelaaja", Vector3(0.45, 0, -1.0)], ["helena", Vector3(-0.55, 0, -1.2)]],
		"repliikit": [[1, "Helena", "Tästä tulee hyvä. Keitä sää kahvit."], [0, "Sankari", "Normipäivää."]]},
	-7: {"otsikko": "", "ala": "",
		"hahmot": [["pelaaja", Vector3(0.45, 0, -1.1)], ["santtu", Vector3(-0.6, 0, -1.9)]],
		"repliikit": [[1, "Santtu", "Kuorma on tuotu. Mää lähen siskon luo Ouluun, ja mökki jää tyhjäksi."]]},
}
## Testikoukku (tarina_muutto): {"n", "st", "hahmot", "laatikot", "kassi", "kuvat": {kohta: rajaus}}.
var tarina_loppu_cast := {}


func tarina_loppu(n: int, p: Dictionary, cast: Dictionary, done: Callable) -> void:
	_begin()
	var spec: Dictionary = LOPPU_KOHTAUS[n]
	tarina_loppu_cast = {"n": n, "kuvat": {}}
	helena_linna_cast = {"kuvat": tarina_loppu_cast.kuvat}  # _hl_kuva kirjaa rajaukset tähän
	_hl_tolppa = Vector3.INF
	await _fade_to(1.0, 0.5)
	for nd in hide_nodes:
		if is_instance_valid(nd):
			nd.visible = false
	_cam.current = true
	_cam.fov = 45.0
	var st := _farm_stage(p.at, p.fwd, p.maa)
	var looks := {"pelaaja": cast.get("pelaaja", {}), "santtu": cast.get("santtu", {}), "masa": cast.get("masa", {}),
		"poliisi": cast.get("poliisi", {}), "helena": HELENA, "pomo": LOPPU_POMO}
	var hahmot: Array = []
	for h: Array in spec.hahmot:
		var lk: Dictionary = looks.get(h[0], {})
		hahmot.append(_farm_person(st, lk if not lk.is_empty() else Looks.player(), h[1], Vector3.ZERO, h[0] == "pelaaja"))
		if h[0] == "poliisi":
			Lakit.koppalakki(hahmot.back(), "poliisi")
		if h.size() > 2 and h[2]:
			_loppu_kala(hahmot.back())
	# Katseet: ensimmäinen (pelaaja) toiseen, muut pelaajaan; yksin ollessa kadulle.
	for i in hahmot.size():
		var ch: Node3D = hahmot[i]
		if hahmot.size() == 1:
			_face(ch, ch.position + Vector3(0, 0, -2.0))
		else:
			var kohde: Node3D = hahmot[1] if i == 0 else hahmot[0]
			_face(ch, kohde.position)
	var laatikot := _loppu_laatikot(st, Vector3(-1.45, 0, -0.45) if not p.get("paapeli", false) else Vector3(-1.6, 0, -0.2))
	var tuoli: Node3D = null
	if spec.get("tuoli", false):
		tuoli = MuuttoProps.nojatuoli()
		st.g.add_child(tuoli)
		tuoli.position = st.on_ground.call(Vector3(1.55, 0, -0.5))
		tuoli.rotation.y = PI * 0.85
	# Loppu 6: Masan Talbot (pelaajan maalaama Horizon) kadun varressa kyljittäin; törmäyslaatikko, jotta laskettu
	# rajaus (_hl_vapaa) ei katso auton läpi.
	var auto: Node3D = null
	if spec.get("tuoli", false) and cast.get("talbot", false):
		auto = Node3D.new()
		auto.name = "LoppuTalbot"
		st.g.add_child(auto)
		auto.position = st.on_ground.call(Vector3(3.0, 0, -3.8))
		auto.rotation.y = PI * 0.5
		Vehicles.horizon(auto, Color.WHITE, "VAA-104", _muutto_talbot_maali(cast))
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.72, MUUTTO_KATTO[true], MUUTTO_ETU[true] + MUUTTO_TAKA[true])
		cs.shape = bx
		cs.position = Vector3(0, MUUTTO_KATTO[true] / 2.0, (MUUTTO_TAKA[true] - MUUTTO_ETU[true]) / 2.0)
		sb.add_child(cs)
		auto.add_child(sb)
	tarina_loppu_cast.merge({"st": st, "hahmot": hahmot, "laatikot": laatikot, "tuoli": tuoli, "auto": auto})
	var fwd: Vector3 = (p.fwd as Vector3).normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var mid: Vector3 = (st.tg as Callable).call(Vector3(0, 0, -1.2))
	var pts := func(lista: Array, kupla: Node3D) -> Array:
		var a: Array = []
		for ch: Node3D in lista:
			a.append(ch.global_position + Vector3(0, 0.1, 0))
			a.append(ch.global_position + Vector3(0, 1.85, 0))
		if kupla != null:
			a.append(kupla.to_global(Vector3(0, 2.2, 0)))
		return a
	var lahi := func(lista: Array) -> Array:  # puolikuva: vyötäröstä päälakeen, kasvot näkyviin
		var a: Array = []
		for ch: Node3D in lista:
			a.append(ch.global_position + Vector3(0, 0.95, 0))
			a.append(ch.global_position + Vector3(0, 1.85, 0))
		return a
	# 1. Yleiskuva kadulta: ovi, laatikot ja hahmot.
	_sub.text = "Muuttopäivä, Paapeli." if p.get("paapeli", false) else "Muuttopäivän aamu."
	var yleis: Array = pts.call(hahmot, null)
	for b: Node3D in laatikot:
		yleis.append(b.global_position)
	if auto != null:
		# Katon päältä (törmäyslaatikon yläpuolelta): auton sisällä oleva piste on aina "peitossa" (_hl_vapaa).
		yleis.append(auto.to_global(Vector3(0, MUUTTO_KATTO[true] + 0.05, 0)))
	if p.has("kyltti"):
		yleis.append(p.kyltti)  # rapun kyltti (osoite) yleiskuvaan
	var k1 := _hl_kuva("loppu_alku", mid + Vector3(0, 1.1, 0), _hl_suunnat(-fwd + side * 0.3 + Vector3(0, -0.35, 0), 1.0),
		yleis, Rect2(0.1, 0.18, 0.8, 0.66), 3.0, 16.0)
	_fade_to(0.0, 0.6)
	await _hl_ajo(k1, 0.06, 3.2)
	await _testikohta("loppu_alku")
	_sub.text = ""
	# 2. Repliikit: puhuja puheanimaatiossa, kupla puhujan yllä, kamera puhujan ja kuulijan edestä.
	var rep: Array = spec.repliikit
	for i in rep.size():
		var r: Array = rep[i]
		var puhuja: Node3D = hahmot[int(r[0])]
		var muut: Array = [puhuja]
		if hahmot.size() > 1:
			muut.append(hahmot[1] if int(r[0]) == 0 else hahmot[0])
		puhuja.play("Idle_Talking", 0.2)
		_farm_say(st, puhuja, r[1], r[2], KUPLA_YLOS)
		# Hahmot kuplan alle: kupla pysyy itse yläpalkin alla (bubble.gd), joten rajaus varaa sille rivien korkeuden. Katsepiste
		# lasketaan niin, että vyötärö ja päälaki osuvat alueen reunoille (0,9 m = 95 % alueesta).
		var yr := minf(0.13 + _kupla_osuus("%s: %s" % [r[1], r[2]]), 0.46)
		var korkeus := 0.9 / ((0.9 - yr) * 0.95)
		var look: Vector3 = (puhuja.global_position + (muut[-1] as Node3D).global_position) * 0.5 + Vector3(0, 1.4 + ((yr + 0.9) / 2.0 - 0.5) * korkeus, 0)
		var suunta := -fwd
		if puhuja.global_basis.z.normalized().dot(-fwd) < 0.2:  # puhuja selin kadulle: kuvataan kuulijan olan yli
			suunta = (puhuja.global_basis.z.normalized() * 0.8 - fwd * 0.6).normalized()
		var kk := _hl_kuva("loppu_repliikki_%d" % i, look, _hl_suunnat(suunta + side * (0.35 if i % 2 == 0 else -0.35) + Vector3(0, -0.08, 0), 1.0),
			lahi.call(muut), Rect2(0.06, yr, 0.88, 0.9 - yr), 1.8, 12.0)
		if spec.get("kassi", false) and i == 0:
			_loppu_kassi(st, hahmot[0])
		await _hl_ajo(kk, 0.05, _puhekesto(3.6, r[1], r[2]))
		await _testikohta("loppu_repliikki_%d" % i)
		puhuja.play("Idle", 0.25)
		_farm_say(st, puhuja, "", "")
	# 3. Otsikko ja jälkikirjoitus (ei avainten kohtauksessa).
	var jalki: RefCounted = load("res://scripts/loppukuvat.gd").new(self)
	if spec.otsikko != "":
		var ala: String = spec.ala
		if cast.get("vaimo", false):
			ala += "\n" + LOPPU_VAIMO
		# Jälkikuva: jälkikirjoituksen asia omassa lavasteessaan (loppukuvat.gd). Otsikko ja alateksti ylös, hahmot niiden alle
		# (V-273 2: alateksti oli hahmojen jalkojen päällä).
		await _fade_to(1.0, 0.5)
		_farm_title(spec.otsikko, ala)
		_band.visible = true
		_otsikko_ylos = true
		_layout_titles()
		await jalki.nayta(n, st, hahmot)
		if spec.get("kortti", false):
			await _fade_to(1.0, 0.8)
			_otsikko_ylos = false  # loppukortti mustalla ruudun keskellä
			_layout_titles()
			_band.visible = false
			_farm_title(LOPPU_KORTTI.replace(". ", ".\n"), "", true)  # kahdelle riville: yhdellä rivillä 78 px leveämpi kuin ruutu
			_title.add_theme_font_size_override("font_size", 64)
			await _wait(3.5)
			await _testikohta("loppu_kortti")
	st.bubble.queue_free()
	helena_linna_cast = {}
	tarina_loppu_cast = {}
	await _end(func() -> void:
		jalki.siivoa()
		_otsikko_ylos = false
		_layout_titles()
		done.call())


## Kolme muuttolaatikkoa pinossa ja yksi vieressä (paikallinen paikka c).
func _loppu_laatikot(st: Dictionary, c: Vector3) -> Array:
	var out: Array = []
	var koot := [Vector3(0.55, 0.42, 0.4), Vector3(0.5, 0.38, 0.38), Vector3(0.45, 0.34, 0.34), Vector3(0.6, 0.4, 0.42)]
	var y := 0.0
	for i in koot.size():
		var b: Node3D = MuuttoProps.muuttolaatikko(koot[i])
		st.g.add_child(b)
		var at: Vector3 = c + (Vector3(0.75, 0, 0.05) if i == 3 else Vector3(0, 0, 0))
		var g: Vector3 = st.on_ground.call(at)
		b.position = g + Vector3(0, (0.0 if i == 3 else y) + koot[i].y / 2.0, 0)
		b.rotation.y = [0.05, -0.12, 0.2, 0.35][i]
		if i < 3:
			y += koot[i].y
		out.append(b)
	return out


## Savukala Santun oikeassa kädessä: roikkuu pyrstöstä nyrkissä rinnan edessä (V-648).
func _loppu_kala(ch: Node3D) -> void:
	var kala := Node3D.new()
	var malli := Ruoka.savukala()
	# Pää alas, pyrstö ylös (+Y), kylki kameraan (kapea selkä näytti kepiltä). Iso ahven: näkyy puolikuvassa.
	malli.basis = (Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)).scaled(Vector3.ONE * 1.35)
	kala.add_child(malli)
	for mi in malli.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("pehmea", true)  # pyrstö on nyrkin sisällä
	ch.set_ik("kala", "upperarm_r", "lowerarm_r", "hand_r", Vector3(0.2, 1.18, -0.36), Vector3(0.6, 0.7, 0.1))
	Ote.hold(ch, "_r", kala, 0.014, Vector3(0, 0.255, 0), {"pysty": 1.0})
	tarina_loppu_cast["kala"] = kala


## Loppu 2: kassi putoaa ylhäältä (ikkunasta) pelaajan viereen ja tömähtää.
func _loppu_kassi(st: Dictionary, hero: Node3D) -> void:
	var kassi: Node3D = preload("res://scripts/kalusteet.gd").urheilukassi(Color(0.13, 0.2, 0.48), false)
	st.g.add_child(kassi)
	var maa: Vector3 = st.on_ground.call(hero.position + Vector3(0.7, 0, 0.5))
	kassi.position = maa + Vector3(0, 7.5, 0)
	tarina_loppu_cast["kassi"] = kassi
	var tw := kassi.create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(kassi, "position", maa + Vector3(0, 0.02, 0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(kassi, "rotation", Vector3(0.3, 1.2, 0.2), 1.0)
	tw.tween_callback(func() -> void: Sfx.play("punch", -8.0, 0.7))  # tömähdys
