extends Node3D
## Tiskaus (Santun homma) minäkuvana mökin tiskialtaan ääreltä. Astia kerrallaan altaassa:
## hankaa A/D vuorotellen (tai hiirtä edestakaisin), kunnes astia on puhdas, ja nosta se altaan yläpuolella olevaan
## astiankuivauskaappiin (välilyönti tai E): pohjaton seinäkaappi, alaritilällä lautaset pystyssä, yläritilällä kupit
## ja lasit alassuin, vesi valuu ritilöiden läpi altaaseen. Humalassa märkä astia lipsahtaa ja särkyy altaan reunaan. F / Esc lopettaa kesken.
## Pelillä on oma pieni näkymä (tiskipöytä, allas, hana, välitila ja teline) omalla näkyvyyskerroksellaan, joten mökin
## karkea keittiö ei näy kameralle. Origo = altaan keskikohta työtason pinnan korkeudella, pelaaja +Z:ssa katse -Z:aan.
## Rajapinta: dishes_left, drunk, washed, broken, signaalit finished(washed, broken) ja comment (Santun repliikki).

signal finished(washed: int, broken: int)
signal comment(text: String)

const B := preload("res://scripts/build.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const S := preload("res://scripts/sisustus.gd")
const Tiskipoyta := preload("res://scripts/tiskipoyta.gd")
const DISHES := [["lautanen", Color(0.95, 0.95, 0.92)], ["muki", Color(0.85, 0.3, 0.2)], ["lautanen", Color(0.95, 0.95, 0.92)],
	["kattila", Color(0.6, 0.62, 0.65)], ["lasi", Color(0.75, 0.88, 0.95)], ["mummon kukkalautanen", Color(0.92, 0.88, 0.95)]]
const SCRUB := 0.09  # yksi veto puhdistaa
const LINES := {
	"start": ["Tiskiaine on altaan reunalla. Kuumaa vettä riittää.", "Mummon astiastoa, varovasti!"],
	"clean": ["Kiiltää!", "Hyvä. Seuraava.", "Tuo on puhdas."],
	"break": ["Se oli mummon astiastosta!", "No voi... lattia on kova.", "Sirpaleet roskiin, ei mitään."],
	"lazy": ["Tuohon jäi vielä kahvinporoja.", "Pohjat kanssa!"],
	"done": ["Tiskit tehty! Kuivauskaappi täynnä."],
}
const LAYER := 1 << 19  # oma näkyvyyskerros (20)

const BASIN := Vector3(0.5, 0.18, 0.38)  # altaan sisämitat
const WATER_Y := -0.075
const DISH_AT := Vector3(0.0, -0.035, 0.02)  # pestävän astian paikka
const CABINET := Vector3(0.8, 0.62, 0.3)  # kuivauskaapin leveys, korkeus, syvyys
const CABINET_AT := Vector3(0.0, 0.5, -0.215)  # kaapin alareunan keskikohta (pohjaton) altaan yläpuolella
const UPPER_Y := 0.33  # yläritilän korkeus kaapissa
const COUNTER := Color(0.66, 0.48, 0.3)
const HARJA_Y := 0.55  # harjan varren suunta: oikealle taakse
# Syvissä astioissa harja on kärjellään, ettei varsi mene seinän läpi: varren nousukulma, kierto, paikka x, vedon pituus, vedon kallistus ja korotus.
const HARJAN_OTE := {"kattila": [0.87, 0.0, 0.015, 0.045, 0.1, 0.0], "lasi": [1.48, PI, 0.0, 0.002, 0.02, 0.005]}

var dishes_left := DISHES.size()
var drunk := 0.0
var washed := 0
var broken := 0

var _cam: Camera3D
var _prev_cam: Camera3D
var _dish: Node3D
var _dish_at := DISH_AT  # pestävä astia altaassa: alin kohta juuri vedessä (_vedessa)
var _spots: Array[StandardMaterial3D] = []
var _brush: Node3D
var _rack: Node3D
var _rack_items: Array = []
var _rack_list: Array = []  # kaappiin nostetut astiat (DISHES-rivit)
var _pile: Node3D  # likaiset astiat pinossa työtasolla
var _look_up := 0.0  # 0 = katse altaaseen, 1 = kuivauskaappiin
var _dirt := 1.0
var _last_dir := 0
var _wobble := 0.0
var _shake := 0.0
var _busy_t := -1.0  # nosto tai särkyminen käynnissä
var _t := 0.0
var _kiilsi := false  # puhtaan astian kiilto kerran astiaa kohti
var _done := false
var _layer: CanvasLayer
var _info: Label
var _keys: Control
var _sub: Label
var _sub_t := 0.0
var _bar_fill: ColorRect
var _bar_label: Label
var _krash: Label


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	_prev_cam = get_viewport().get_camera_3d()
	_build_scene()
	_cam = Camera3D.new()
	_cam.cull_mask = LAYER
	_cam.fov = 62.0
	_cam.near = 0.03
	# Oma ympäristö: lämmin tasainen ympäristövalo ilman taivasta (mökin ympäristö värjäisi kaiken siniseksi).
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.18, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.88)
	env.ambient_light_energy = 0.55
	Tiskipoyta.heijastus(env)  # metalli ja lasitteet heijastavat keittiötä; tausta ja ympäristövalo ovat yllä
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_cam.environment = env
	add_child(_cam)
	_cam.current = true
	_build_hud()
	_new_dish()
	_rebuild_rack()
	_say(LINES.start.pick_random())


# --- Näkymä ---------------------------------------------------------------------------------------------------------

func _mesh(parent: Node3D, m: Mesh, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := B.mesh(parent, m, pos, col, rot)
	mi.layers = LAYER
	return mi


## Tiskipöytä (tiskipoyta.gd): rosterinen allas valutustasoineen, vesi vaahtoineen, hana, puutaso, laatoitettu välitila, ikkuna,
## tiskiainepullo, sieni, likaisten astioiden pino ja astiankuivauskaappi altaan yläpuolella. Oma valo, ettei mökin valaistus pimennä lähikuvaa.
func _build_scene() -> void:
	var poyta := Node3D.new()
	add_child(poyta)
	Tiskipoyta.rakenna(poyta, BASIN, WATER_Y, COUNTER)
	S.yhdista(poyta)
	Tiskipoyta.kerros(poyta, LAYER)
	# Astiankuivauskaappi altaan yläpuolella: ei pohjaa, alaritilä lautasille (langat edestä taakse, lautaset pystyyn lankojen väliin),
	# yläritilä kupeille; ovet auki.
	_rack = Node3D.new()
	_rack.position = CABINET_AT
	add_child(_rack)
	Tiskipoyta.kuivauskaappi(_rack, CABINET, UPPER_Y)
	Tiskipoyta.kerros(_rack, LAYER)
	# Likaiset astiat pinossa altaan oikealla puolella.
	_pile = Node3D.new()
	_pile.position = Vector3(0.48, 0.0, 0.02)
	add_child(_pile)
	# Valo ylhäältä (vain tämän kerroksen kappaleille).
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.1, 0.9, 0.4)
	lamp.omni_range = 3.0
	lamp.light_energy = 1.2
	lamp.light_color = Color(1.0, 0.95, 0.85)
	lamp.light_cull_mask = LAYER
	lamp.shadow_enabled = true
	add_child(lamp)


## Astian paikka altaassa: kallistetun astian alin kohta käy 4 mm veden pinnan alla (muki ja lasi leijuivat ilmassa, V-855).
func _vedessa(d: Node3D) -> Vector3:
	var kallistus := Basis(Vector3.RIGHT, 0.35)
	var alin := INF
	for mi: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var tf := Transform3D.IDENTITY
		var n: Node = mi
		while n != d:
			tf = (n as Node3D).transform * tf
			n = n.get_parent()
		for v: Vector3 in mi.mesh.get_faces():
			alin = minf(alin, (kallistus * (tf * v)).y)
	return Vector3(DISH_AT.x, WATER_Y - 0.004 - alin, DISH_AT.z) if alin != INF else DISH_AT


## Pestävä astia altaassa: muodot astiatyypin mukaan, likaläiskät omilla materiaaleillaan (haalistuvat hangatessa).
func _new_dish() -> void:
	_kiilsi = false
	_dirt = 1.0
	if _dish != null:
		_dish.queue_free()
	_dish = _make_dish(_cur()[0], _cur()[1])
	_dish_at = _vedessa(_dish)
	_dish.position = _dish_at
	_dish.rotation.x = 0.35  # kallistettu pelaajaa kohti
	add_child(_dish)
	_spots.clear()
	var r: float = _dish.get_meta("r")
	var top: float = _dish.get_meta("top")
	for k in 9:
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.65
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.24, 0.1).lerp(Color(0.55, 0.38, 0.15), randf())
		# Lasin läpi näkyy vain peittävä: lasin lika haalistuu rakeina.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH if _cur()[0] == "lasi" else BaseMaterial3D.TRANSPARENCY_ALPHA
		var sr := minf(randf_range(0.016, 0.032) * clampf(r / 0.036, 0.4, 1.0), (r * 1.08 - d) / 1.15)  # roiskeineenkin astian pohjalla
		var s := _mesh(_dish, Tiskipoyta.tahra(k % 4), Vector3(cos(a) * d, top + 0.0003 * k, sin(a) * d), Color.WHITE, Vector3(0, randf() * 360.0, 0))
		s.scale = Vector3(sr, sr, sr * randf_range(0.6, 1.0))
		s.material_override = m
		_spots.append(m)
	if _brush == null:
		_build_brush()


func _cur() -> Array:
	return DISHES[DISHES.size() - dishes_left]


## Astia (tiskipoyta.gd). Meta r ja top = säde ja yläpinta likaa varten. tyhja = kaapissa kuivuva.
func _make_dish(kind: String, col: Color, tyhja := false) -> Node3D:
	var d := Tiskipoyta.astia(kind, col, tyhja)
	Tiskipoyta.kerros(d, LAYER)
	return d


## Tiskiharja (kuten kuvassa, punaisena): litteä pitkänomainen harjaspää pyöristetyllä kärjellä, valkoiset harjakset
## pään alla viuhkana ulos ja eteen, kapea kevyesti kaartuva kahva, joka levenee päätä kohti, ja ripustuskoukku.
## Rungon kehyksessä harjan pituusakseli = +X (kärki -X), harjakset alas.
func _build_brush() -> void:
	_brush = Node3D.new()
	add_child(_brush)
	var body := Node3D.new()
	body.rotation = Vector3(0, HARJA_Y, 0)  # kahva oikealle ja taakse (ei peitä astiaa kameralta)
	_brush.add_child(body)
	Tiskipoyta.harja(body)
	Tiskipoyta.kerros(_brush, LAYER)


## Kuivauskaappi: pestyt astiat paikoilleen (lautaset pystyyn alaritilälle vierekkäin, kattila alaritilän päähän
## alassuin, kupit ja lasit yläritilälle alassuin). Palauttaa viimeisen astian solmun (nostoanimaation kohde).
## Likaisten pino työtasolla päivittyy samalla.
func _rebuild_rack() -> Node3D:
	for n in _rack_items:
		(n as Node3D).queue_free()
	_rack_items.clear()
	var plate_x := -0.33
	var cup_x := -0.3
	var last: Node3D = null
	for d: Array in _rack_list:
		var kind: String = d[0]
		var n := _make_dish(kind, d[1], true)
		_rack.add_child(n)
		_rack_items.append(n)
		last = n
		if kind == "lautanen" or kind.begins_with("mummon"):
			n.position = Vector3(plate_x, 0.03 + 0.127, 0.0)
			n.rotation = Vector3(0, 0, PI / 2.0)  # pystyyn, pinta sivulle
			plate_x += 0.038
		elif kind == "kattila":
			n.position = Vector3(0.24, 0.03 + 0.1, 0.0)
			n.rotation = Vector3(PI, 0, 0)
		else:
			n.position = Vector3(cup_x, UPPER_Y + (0.092 if kind == "muki" else Juomalasit.korkeus("juomalasi")) + 0.004, -0.04)
			n.rotation = Vector3(PI, 0, 0)  # alassuin valumaan
			cup_x += 0.145 if kind == "muki" else 0.11  # mukin korva vie tilaa
	for n in _rack_items:
		for c in (n as Node3D).find_children("*", "VisualInstance3D", true, false):
			(c as VisualInstance3D).layers = LAYER
	# Pino: jäljellä olevat likaiset (pestävää lukuun ottamatta) päällekkäin.
	if _pile != null:
		for c in _pile.get_children():
			c.queue_free()
		# Lautaset pinoon, muut vierekkäin pinon taakse.
		var start := DISHES.size() - dishes_left + 1
		var y := 0.0
		var bx := 0.0
		for k in range(start, DISHES.size()):
			var dd: Array = DISHES[k]
			var n := _make_dish(dd[0], dd[1])
			_pile.add_child(n)
			if dd[0] in ["muki", "lasi", "kattila"]:
				var w := 0.24 if dd[0] == "kattila" else 0.1
				n.position = Vector3(0.1 + bx + w / 2.0, 0.0, -0.17)
				bx += w
				# Korva ja kahva kääntyvät vapaaseen suuntaan, etteivät ne mene viereisen astian sisään.
				n.rotation.y = {"muki": -1.2, "kattila": -0.6}.get(dd[0], 0.0)
			else:
				n.position = Vector3(randf_range(-0.006, 0.006), y, randf_range(-0.006, 0.006))
				y += 0.026
	return last


# --- HUD ------------------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 6
	add_child(_layer)
	_info = _label(24, 40.0)
	_sub = _label(22, -146.0)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_krash = _label(72, 0.0)
	_krash.anchor_top = 0.42
	_krash.offset_top = 0.0
	_krash.text = "KRÄSH!"
	_krash.add_theme_color_override("font_color", Color(1, 0.3, 0.2))
	_krash.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06, 0.85)
	bg.anchor_left = 0.5
	bg.anchor_right = 0.5
	bg.anchor_top = 1.0
	bg.anchor_bottom = 1.0
	bg.offset_left = -164
	bg.offset_right = 164
	bg.offset_top = -86
	bg.offset_bottom = -62
	_layer.add_child(bg)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.35, 0.82, 0.5)
	_bar_fill.position = Vector2(4, 4)
	_bar_fill.size = Vector2(0, 16)
	bg.add_child(_bar_fill)
	_bar_label = _label(18, -112.0)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_layer.add_child(_keys)


func _label(size: int, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.anchor_right = 1.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if y < 0.0:
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
	l.offset_top = y
	_layer.add_child(l)
	return l


func _say(t: String) -> void:
	comment.emit(t)
	_sub.text = "Santtu: " + t
	_sub_t = 3.5


# --- Peli -----------------------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseMotion and absf(event.relative.x) > 12.0:
		_scrub(1 if event.relative.x > 0.0 else -1)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_wobble = maxf(0.0, _wobble - delta * 2.0)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_sub_t -= delta
	if _sub_t <= 0.0:
		_sub.text = ""
	_update_camera()
	_update_brush()
	for i in _spots.size():
		_spots[i].albedo_color.a = _dirt * 0.95
	_bar_fill.size.x = 320.0 * (1.0 - _dirt)
	_bar_label.text = "Puhtaus %d %%" % roundi((1.0 - _dirt) * 100.0)
	if _busy_t >= 0.0:
		_busy_t -= delta
		if _busy_t < 0.0:
			_krash.visible = false
			_next()
		return
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish()
		return
	if Input.is_action_just_pressed("left"):
		_scrub(-1)
	if Input.is_action_just_pressed("right"):
		_scrub(1)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		_lift()
	_info_teksti(dishes_left)
	_keys.set_text("%s hankaa (tai hiiri)   [%s / %s] kuivauskaappiin   %s lopeta" % [Settings.pair("left", "right"),
		Settings.action_key("jump"), Settings.action_key("interact"), Settings.cap("mount")])


func _update_camera() -> void:
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.008 * _shake
	var sway := Vector3(sin(_t * 0.9) * 0.004 + sin(_t * 1.7) * drunk * 0.02, sin(_t * 1.3) * 0.003, 0)
	var eye := Vector3(0.06, 0.42 + 0.04 * _look_up, 0.36 + 0.5 * _look_up) + sh + sway  # kaappiin katsoessa taaempaa
	var at := Vector3(0.07, -0.05, -0.05).lerp(CABINET_AT + Vector3(0, 0.28, 0.0), _look_up)  # allas / kuivauskaappi
	_cam.look_at_from_position(to_global(eye), to_global(at + sway * 0.5), Vector3.UP)  # maailman koordinaatit


## Harja hankaa viimeisimmän vedon suuntaan ja pomppii; nousee pois, kun astia nostetaan.
func _update_brush() -> void:
	if _brush == null:
		return
	var top: float = _dish.get_meta("top") if _dish != null else 0.0
	var lift := 0.12 if _busy_t >= 0.0 else 0.0
	if HARJAN_OTE.has(_cur()[0]):
		var o: Array = HARJAN_OTE[_cur()[0]]
		var kulma: float = o[0] - _last_dir * o[4] * _wobble
		var kierto := Basis(Vector3.UP, o[1]) * Basis(Vector3(sin(HARJA_Y), 0, cos(HARJA_Y)), kulma)
		var y: float = top + 0.0535 * sin(kulma) + 0.016 * cos(kulma) + o[5] + lift + absf(sin(_t * 3.0)) * 0.003  # kärjen harjakset pohjassa
		_brush.transform = Transform3D(Basis(Vector3.RIGHT, 0.35), _dish_at) * Transform3D(kierto, Vector3(o[2] + _last_dir * o[3] * _wobble, y, 0.0))
		return
	_brush.position = _dish_at + Vector3(_last_dir * 0.05 * _wobble + 0.02, top + 0.018 + lift + absf(sin(_t * 3.0)) * 0.005, 0.0)
	_brush.rotation = Vector3(0.35, 0.0, -_last_dir * 0.25 * _wobble)


func _scrub(dir: int) -> void:
	if dir == _last_dir or _busy_t >= 0.0:
		return
	_last_dir = dir
	_dirt = maxf(0.0, _dirt - SCRUB * randf_range(0.7, 1.2))
	_wobble = 1.0
	Sfx.play("airo", -12.0, randf_range(1.2, 1.5))
	_splash(_dish_at + Vector3(dir * 0.06, 0.03, 0.0), 4)
	if _dirt <= 0.0 and not _kiilsi:
		_kiilsi = true
		_kiilto()
	if _dirt <= 0.0 and randf() < 0.5:
		_say(LINES.clean.pick_random())


## Puhdas astia välähtää kerran: nelisakarainen kiilto reunassa merkkinä siitä, että sen voi nostaa.
func _kiilto() -> void:
	var n := Node3D.new()
	n.position = _dish_at + Vector3(-0.075, float(_dish.get_meta("top")) + 0.012, -0.03)
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	n.look_at(_cam.global_position, Vector3.UP)
	for k in 2:
		var pm := PrismMesh.new()
		for s: float in [-1.0, 1.0]:
			pm.size = Vector3(0.008, 0.045, 0.0005)
			var sakara := _mesh(n, pm, Vector3(0, s * 0.0225, 0).rotated(Vector3.BACK, k * PI / 2.0), Color.WHITE)
			sakara.rotation = Vector3(0, 0, k * PI / 2.0 + (PI if s < 0.0 else 0.0))
			var kirkas := B.unshaded(Color(1.0, 1.0, 0.94))
			kirkas.no_depth_test = true  # kiilto on heijastus: lautanen ei peitä sen sakaroita
			kirkas.render_priority = 2
			sakara.material_override = kirkas
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.26).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## Nostettavasta astiasta tippuu vettä altaaseen.
func _tippuu() -> void:
	for k in 7:
		await get_tree().create_timer(0.05).timeout
		if _done or not is_instance_valid(_dish) or not _dish.visible:
			return
		var d := _mesh(self, B.sphere(randf_range(0.003, 0.0055), 6), _dish.position + Vector3(randf_range(-0.05, 0.05), -0.02, randf_range(-0.02, 0.03)), Color(0.8, 0.9, 0.98))
		var tw := create_tween()
		tw.tween_property(d, "position:y", WATER_Y, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(d.queue_free)


## Vaahtoa ja vesipisaroita lentää harjan kohdalta.
func _splash(at: Vector3, n: int) -> void:
	for k in n:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.85) if k % 2 == 0 else Color(0.75, 0.88, 0.98, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var b := _mesh(self, B.sphere(randf_range(0.004, 0.009), 6), at, Color.WHITE)
		b.material_override = m
		var peak := at + Vector3(randf_range(-0.08, 0.08), randf_range(0.04, 0.1), randf_range(-0.05, 0.05))
		var tw := create_tween()
		tw.tween_property(b, "position", peak, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position", Vector3(peak.x * 1.2, WATER_Y, peak.z), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(b.queue_free)


func _lift() -> void:
	if _dirt > 0.15:
		_say(LINES.lazy.pick_random())
		Sfx.palaute("virhe", -4.0)
		return
	# Märkä astia lipsahtaa humalassa (ja mummon kukkalautanen aina vähän helpommin): särkyy altaan reunaan.
	var slip := drunk * 0.45 + (0.08 if _cur()[0].begins_with("mummon") else 0.02)
	if randf() < slip:
		broken += 1
		_busy_t = 0.9
		_shake = 1.0
		_krash.visible = true
		Sfx.play("glass", 0.0, 0.7)
		_say(LINES["break"].pick_random())
		_shatter()
		_info_teksti(dishes_left - 1)
		return
	# Kamera kääntyy kaappiin, astia nousee paikalleen ritilälle ja katse palaa altaaseen.
	washed += 1
	_info_teksti(dishes_left - 1)  # dishes_left vähenee vasta _next:ssä, kun astia on kaapissa
	Sfx.play("kilahdus", -12.0, 1.2)
	_busy_t = 1.4
	_rack_list.append(_cur())
	var slot := _rebuild_rack()
	slot.visible = false
	_tippuu()
	var tw := create_tween()
	tw.tween_property(self, "_look_up", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_dish, "position", CABINET_AT + slot.position + Vector3(0, 0.04, 0.12), 0.35)
	tw.parallel().tween_property(_dish, "rotation", slot.rotation, 0.35)
	tw.tween_property(_dish, "position", CABINET_AT + slot.position, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		slot.visible = true
		_dish.visible = false
		Sfx.play("kilahdus", -13.0, 1.15))
	tw.tween_interval(0.3)
	tw.tween_property(self, "_look_up", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Astia särkyy: kappale katoaa ja tilalle lentää umpinaisia sirpaleita (kolmiosärmiöt), jotka putoavat veteen.
func _shatter() -> void:
	var col: Color = _cur()[1]
	var at := _dish.position + Vector3(0, 0.03, 0)
	_dish.visible = false
	for k in 12:
		var pm := PrismMesh.new()
		pm.size = Vector3(randf_range(0.02, 0.05), randf_range(0.02, 0.04), 0.006)
		var s := _mesh(self, pm, at, col.darkened(randf_range(0.0, 0.2)))
		var a := k * TAU / 12.0
		var peak := at + Vector3(cos(a) * randf_range(0.08, 0.18), randf_range(0.05, 0.14), sin(a) * randf_range(0.05, 0.12))
		var tw := create_tween().set_parallel()
		tw.tween_property(s, "position", peak, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "rotation", Vector3(randf() * 8, randf() * 8, randf() * 8), 0.7)
		tw.chain().tween_property(s, "position", Vector3(peak.x, WATER_Y - 0.02, peak.z), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_callback(s.queue_free)


func _info_teksti(jaljella: int) -> void:
	_info.text = "%s · jäljellä %d · kuivauskaapissa %d" % [_cur()[0].capitalize(), jaljella, washed]


func _next() -> void:
	dishes_left -= 1
	_rebuild_rack()
	if dishes_left <= 0:
		_say(LINES.done[0])
		_finish()
		return
	_new_dish()


func _finish() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if dishes_left <= 0:
		Sfx.palaute("onnistuminen" if washed > broken else "virhe")
	finished.emit(washed, broken)
	queue_free()
