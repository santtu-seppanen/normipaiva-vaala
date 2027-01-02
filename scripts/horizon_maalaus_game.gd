extends Node3D
## Talbot Horizonin maalaus (#104, rikos/amikset.gd): pelaaja maalaa auton vapaalla kädellä pelimaailmassa amiksen
## pihalla. Hiiri osoittaa auton pintaa (säde korin törmäysverkkoon), ja osumakohta muunnetaan maalikuvan pisteeksi
## (HorizonMaali.uv_m: sama heijastus kuin korin varjostimessa), joten jälki syntyy täsmälleen kursorin alle ja jää auton
## väritykseksi. Näkymä on maalarin omista silmistä (pelaajan hahmoa ei näy): kädessä oleva maalipurkki ja suihke
## näkyvät 3D:nä osumakohdan edessä. Amikset seisovat sivussa katsomassa (rikos/amikset.gd siirtää heidät).
## Solmun kehys = auton kehys (kutsuja asettaa transformin auton mukaan): -Z keula, -X vasen kylki.
## Lasit, puskurit, valot ja pyörät eivät maalaudu: säde osuu niihin, mutta vain korin pinta ottaa maalia.

const B := preload("res://scripts/build.gd")
const Maali := preload("res://scripts/horizon_maali.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
## Peliohjaimen poikkeukset (syote.gd): A maalaa, Y valmis, ristiohjain vaihtaa väriä.
const OHJAIN := {"paa": "bell", "kyyti": "interact", "ristikko": "rulla"}

signal finished(valmis: bool)  # true = valmis (E), false = keskeytetty (kuva säilyy img:ssä)

const KERROS_KAIKKI := 1 << 19  # törmäyskerros: koko auto (säde pysähtyy laseihin ja puskureihin)
const KERROS_KORI := 1 << 20  # törmäyskerros: vain maalattava kori
const VARIT := [["punainen", Color(0.85, 0.07, 0.05)], ["oranssi", Color(0.97, 0.45, 0.04)], ["keltainen", Color(0.98, 0.82, 0.06)],
	["vihreä", Color(0.1, 0.58, 0.18)], ["turkoosi", Color(0.05, 0.62, 0.66)], ["sininen", Color(0.06, 0.22, 0.75)],
	["pinkki", Color(0.93, 0.25, 0.6)], ["valkoinen", Color(0.96, 0.96, 0.94)], ["musta", Color(0.05, 0.05, 0.06)]]
## Suuttimet: [nimi, säde m, kova (osuus säteestä täydellä peitolla), peitto per täplä].
const SUUTTIMET := [["tussi", 0.022, 0.75, 1.0], ["spray", 0.065, 0.2, 0.45], ["maaliruisku", 0.15, 0.25, 0.4]]
## Näkymät auton kehyksessä: [nimi, kameran paikka, katseen kohde, ylös-vektori].
const NAKYMAT := [
	["Vasen kylki", Vector3(-4.7, 1.25, -0.03), Vector3(0, 0.78, -0.03), Vector3.UP],
	["Keula", Vector3(-1.5, 1.5, -4.6), Vector3(0, 0.72, -1.3), Vector3.UP],
	["Katto ja konepelti", Vector3(-0.05, 5.6, -0.03), Vector3(0, 0.9, -0.03), Vector3(1, 0, 0)],
	["Oikea kylki", Vector3(4.7, 1.25, -0.03), Vector3(0, 0.78, -0.03), Vector3.UP],
	["Perä", Vector3(1.5, 1.6, 4.6), Vector3(0, 0.75, 1.2), Vector3.UP],
]
const MIN_MAALIA := 0.012  # valmiiksi vaaditaan, että kuvan pisteistä näin suuri osuus on maalattu

var img: Image  # maalikuva (kutsuja antaa: pohjamaali tai keskeneräinen); muuttuu paikallaan
var tex: ImageTexture  # sama kuva auton materiaalissa
var auto: Node3D  # pihan Horizon (kori HorizonMaali.materiaali(tex))
var bot := false  # testi: syöte tulee testi_*-funktioista, ei hiirestä
var maalattu_osuus := 0.0

var _cam: Camera3D
var _prev_cam: Camera3D
var _hiiri0 := Input.MOUSE_MODE_VISIBLE
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _nakyma := 0
var _vari := 0
var _suutin := 1
var _cam_t := 1.0
var _cam_a := Transform3D()
var _cam_b := Transform3D()
var _lmb := false
var _hiiri := Vector2.ZERO
var _viime := {}  # viimeisin osuma {m: Vector2, a: int}
var _kumoa: Image
var _likainen := false
var _purkki: Node3D
var _purkki_runko: MeshInstance3D
var _sumu: CPUParticles3D
var _osuma := {}  # tämän ruudun osuma {p, n, kori}
var _puhe := ""
var _puhe_t := 0.0
var _suhina_t := 0.0
var _vetoja := 0
var _napit: Array = []  # [Rect2, id]
var _ohi := false
var _valmis_varoitus := 0.0


func _ready() -> void:
	add_to_group("ohjain")
	_prev_cam = get_viewport().get_camera_3d()
	_hiiri0 = Input.mouse_mode
	Syote.kursori_peliin(self, true)  # muuten kamera lukitsee kursorin ja hiiren vasen painaisi myös Valmis
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if tex == null:
		tex = ImageTexture.create_from_image(img)
	_tormays()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 2500.0
	add_child(_cam)
	_cam.transform = _nakyma_xf(0)
	_cam.current = true
	_purkki = Node3D.new()
	add_child(_purkki)
	# Purkin kehys: -Z = suihkun suunta (kohti pintaa), +Y = purkin yläpää; suutin on osumakohdan korkeudella.
	_purkki_runko = B.mesh(_purkki, B.cyl(0.033, 0.033, 0.19, 14), Vector3(0, -0.125, 0), VARIT[_vari][1])
	B.mesh(_purkki, B.cyl(0.028, 0.033, 0.02, 14), Vector3(0, -0.02, 0), Color(0.8, 0.8, 0.78))
	B.mesh(_purkki, B.cyl(0.012, 0.012, 0.025, 8), Vector3(0, 0.0, 0), Color(0.95, 0.95, 0.93))
	B.mesh(_purkki, B.boxm(Vector3(0.008, 0.008, 0.02)), Vector3(0, 0.003, -0.012), Color(0.2, 0.2, 0.2))
	_sumu = CPUParticles3D.new()
	_sumu.amount = 60
	_sumu.lifetime = 0.22
	_sumu.direction = Vector3(0, 0, -1)
	_sumu.spread = 14.0
	_sumu.initial_velocity_min = 0.7
	_sumu.initial_velocity_max = 1.0
	_sumu.gravity = Vector3.ZERO
	_sumu.scale_amount_min = 0.5
	_sumu.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 6
	sm.rings = 3
	_sumu.mesh = sm
	_sumu.material_override = B.unshaded(Color.WHITE)
	_sumu.position = Vector3(0, 0.003, -0.025)
	_sumu.emitting = false
	_purkki.add_child(_sumu)
	_purkki.visible = false
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_keys.oma_hiiri = {}  # klikkaus maalaa tai painaa ruudun nappia
	_keys.set_text("%s maalaa   [Rulla] väri   %s kumoa veto   %s näkymä   %s suutin   %s valmis   %s keskeytä" % [
		Settings.cap("bell", "Hiiri vasen"), Settings.cap("jump", "Hiiri oikea"), Settings.pair("left", "right"),
		Settings.pair("forward", "back"), Settings.cap("interact"), Lopetus.cap()])
	_sano("Masa: Pohjamaali on pinnassa. Purkit on tuossa, maalaa miten huvittaa, me ei katota.")
	_vari_purkkiin()


func _exit_tree() -> void:
	Input.mouse_mode = _hiiri0
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.make_current()


## Törmäysverkot auton yhdistetystä verkosta: koko auto ja pelkkä kori (pinta, jonka materiaali on maalivarjostin).
func _tormays() -> void:
	var kaikki := PackedVector3Array()
	var kori := PackedVector3Array()
	for c in auto.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is ArrayMesh) or mi.mesh.get_surface_count() < 3:
			continue
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix = arr[Mesh.ARRAY_INDEX]
			var on_kori: bool = mi.mesh.surface_get_material(s) is ShaderMaterial
			var n: int = (ix as PackedInt32Array).size() if ix != null else vs.size()
			for i in n:
				var v: Vector3 = mi.transform * vs[ix[i] if ix != null else i]
				kaikki.append(v)
				if on_kori:
					kori.append(v)
	for t: Array in [[kaikki, KERROS_KAIKKI], [kori, KERROS_KORI]]:
		var body := StaticBody3D.new()
		body.collision_layer = t[1]
		body.collision_mask = 0
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(t[0])
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
		add_child(body)
	if kori.is_empty():
		push_warning("horizon_maalaus: korin pintaa ei löytynyt autosta")


func _nakyma_xf(i: int) -> Transform3D:
	var v: Array = NAKYMAT[i]
	return Transform3D(Basis.IDENTITY, v[1]).looking_at(v[2], v[3])


func _vaihda_nakyma(d: int) -> void:
	_nakyma = posmod(_nakyma + d, NAKYMAT.size())
	_cam_a = _cam.transform
	_cam_b = _nakyma_xf(_nakyma)
	_cam_t = 0.0
	_viime = {}
	Sfx.play("whoosh", -16.0, 0.8)


func _vari_purkkiin() -> void:
	_purkki_runko.material_override = B.mat(VARIT[_vari][1])
	_sumu.material_override = B.unshaded(VARIT[_vari][1])


func _valitse_vari(i: int) -> void:
	_vari = posmod(i, VARIT.size())
	_vari_purkkiin()
	Sfx.nappi("liike")


func _sano(t: String) -> void:
	_puhe = t
	_puhe_t = 6.0


## Säde ruudun pisteestä autoon: {p, n} auton kehyksessä ja kori = osuiko maalattavaan pintaan.
func _sade(sp: Vector2) -> Dictionary:
	var from := _cam.project_ray_origin(sp)
	var dir := _cam.project_ray_normal(sp)
	var tila := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 30.0, KERROS_KAIKKI)
	var h := tila.intersect_ray(q)
	if h.is_empty():
		return {}
	var q2 := PhysicsRayQueryParameters3D.create(from, from + dir * 30.0, KERROS_KORI)
	var h2 := tila.intersect_ray(q2)
	var n: Vector3 = h.normal
	if n.dot(dir) > 0.0:
		n = -n
	return {"p": to_local(h.position), "n": (global_basis.inverse() * n).normalized(),
		"kori": not h2.is_empty() and (h2.position as Vector3).distance_to(h.position) < 0.004}


## Maalaa osumakohtaan ja täyttää välin edellisestä osumasta (sama alue ja lähellä), jotta nopea veto on yhtenäinen.
func _maalaa(o: Dictionary) -> void:
	if o.is_empty() or not o.kori:
		_viime = {}
		return
	var s: Array = SUUTTIMET[_suutin]
	var a := Maali.alue(o.n)
	var m := Maali.uv_m(o.p, o.n)
	var c: Color = VARIT[_vari][1]
	c.a = 1.0
	var pisteet: Array[Vector2] = [m]
	if not _viime.is_empty() and int(_viime.a) == a and (_viime.m as Vector2).distance_to(m) < 0.6:
		var d: float = (_viime.m as Vector2).distance_to(m)
		var n := mini(int(d / (float(s[1]) * 0.45)), 7)
		pisteet.clear()
		for k in range(1, n + 2):
			pisteet.append((_viime.m as Vector2).lerp(m, float(k) / (n + 1)))
	for q in pisteet:
		Maali.tayta(img, a, q, s[1], c, s[3], s[2])
	_viime = {"m": m, "a": a}
	_likainen = true


func _nappi(id: String) -> void:
	if id.begins_with("vari"):
		_valitse_vari(int(id.substr(4)))
	elif id.begins_with("suutin"):
		_suutin = int(id.substr(6))
		Sfx.nappi("valinta")
	elif id == "vasen":
		_vaihda_nakyma(-1)
	elif id == "oikea":
		_vaihda_nakyma(1)
	elif id == "kumoa":
		_kumoa_veto()
	elif id == "valmis":
		_yrita_valmis()


func _kumoa_veto() -> void:
	if _kumoa == null:
		return
	img.copy_from(_kumoa)
	_kumoa = null
	_likainen = true
	Sfx.nappi("valinta", 0.0, 0.85)


func _laske_osuus() -> float:
	var n := 0
	var k := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			n += 1
			if img.get_pixel(x, y).a > 0.5:
				k += 1
	return float(k) / maxf(1.0, n)


func _yrita_valmis() -> void:
	maalattu_osuus = _laske_osuus()
	if maalattu_osuus < MIN_MAALIA:
		_sano("Pertza: Ei tuota voi vielä sanoa maalatuksi. Vedä nyt edes raita kylkeen.")
		_valmis_varoitus = 2.0
		Sfx.play("groan", -10.0, 1.2)
		Sfx.palaute("virhe", -4.0)
		return
	_lopeta(true)


func _lopeta(valmis: bool) -> void:
	if _ohi:
		return
	_ohi = true
	if _likainen:
		tex.update(img)
	maalattu_osuus = _laske_osuus()
	if valmis:
		Sfx.palaute("onnistuminen")
	finished.emit(valmis)


func _input(ev: InputEvent) -> void:
	if _ohi or bot:
		return
	if ev is InputEventMouseMotion:
		_hiiri = ev.position
	elif ev is InputEventMouseButton:
		_hiiri = ev.position
		if ev.button_index == Settings.hiiren("interact"):
			if ev.pressed:
				for nb: Array in _napit:
					if (nb[0] as Rect2).has_point(ev.position):
						_nappi(nb[1])
						get_viewport().set_input_as_handled()
						return
				_aloita_veto()
			else:
				_lmb = false
			get_viewport().set_input_as_handled()
		elif ev.pressed and ev.button_index == Settings.hiiren("jump"):
			_kumoa_veto()
			get_viewport().set_input_as_handled()
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_valitse_vari(_vari - 1)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_valitse_vari(_vari + 1)


## Näppäimet ja ohjain. Kursoria voi siirtää myös liikenäppäimillä juoksunäppäin pohjassa, ja Q maalaa (V-1006).
func _nappaimet(delta: float) -> void:
	Syote.nappaimet_hiirena(delta, "bell", true)
	if Input.is_action_just_pressed("jump"):
		_kumoa_veto()
	elif Input.is_action_just_pressed("interact"):
		_yrita_valmis()
	if Input.is_action_pressed("sprint"):
		return
	if Input.is_action_just_pressed("left"):
		_vaihda_nakyma(-1)
	elif Input.is_action_just_pressed("right"):
		_vaihda_nakyma(1)
	elif Input.is_action_just_pressed("forward"):
		_suutin = mini(_suutin + 1, SUUTTIMET.size() - 1)
	elif Input.is_action_just_pressed("back"):
		_suutin = maxi(_suutin - 1, 0)


func _aloita_veto() -> void:
	_lmb = true
	_viime = {}
	_kumoa = img.duplicate()
	_vetoja += 1
	if _vetoja == 1:
		_sano("Pertza: Noin! Lisää liekkejä kylkeen.")
	elif _vetoja == 12:
		_sano("Make: Katolle kans jotain, se näkyy sillalta.")
	elif _vetoja == 30:
		_sano("Jipe: Tästä tulee Vaalan komein Talbotti. Ainoa kans.")


func _process(delta: float) -> void:
	if _ohi:
		return
	if Lopetus.pyydetty():
		_lopeta(false)
		return
	if not bot:
		_nappaimet(delta)
		if _ohi:
			return
	if _cam_t < 1.0:
		_cam_t = minf(_cam_t + delta / 0.45, 1.0)
		var k := smoothstep(0.0, 1.0, _cam_t)
		_cam.transform = _cam_a.interpolate_with(_cam_b, k)
	_puhe_t = maxf(_puhe_t - delta, 0.0)
	_valmis_varoitus = maxf(_valmis_varoitus - delta, 0.0)
	_osuma = _sade(_hiiri) if _cam_t >= 1.0 else {}
	var maalaa := _lmb and not _osuma.is_empty() and bool(_osuma.kori)
	if _lmb and _cam_t >= 1.0:
		_maalaa(_osuma)
	# Purkki ja suihke osumakohdan edessä: suutin kohti pintaa.
	_purkki.visible = not _osuma.is_empty()
	if _purkki.visible:
		var p: Vector3 = _osuma.p
		var n: Vector3 = _osuma.n
		var up := Vector3.UP if absf(n.y) < 0.9 else _cam.transform.basis.y  # katolla purkin yläpää ruudun yläreunaan päin
		_purkki.transform = Transform3D(Basis.IDENTITY, p + n * 0.22).looking_at(p, up)
	_sumu.emitting = maalaa
	if maalaa:
		_suhina_t -= delta
		if _suhina_t <= 0.0:
			Sfx.play("spray", -10.0)
			_suhina_t = 1.3  # suihkaus kestää noin 2 s: päällekkäin yhtenäinen suhina
	if _likainen:
		tex.update(img)
		_likainen = false
	_hud_c.queue_redraw()


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------

func _laatikko(r: Rect2, bg := Color(0.09, 0.08, 0.07, 0.82)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.border_color = Color(0.95, 0.85, 0.6, 0.9)
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, r)


func _draw_hud() -> void:
	var vs := _hud_c.size
	var f := ThemeDB.fallback_font
	_napit.clear()
	# Otsikko ja näkymä.
	var ots := "MAALAA TALBOT   ·   %s (%d/%d)" % [NAKYMAT[_nakyma][0], _nakyma + 1, NAKYMAT.size()]
	var ow := f.get_string_size(ots, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_laatikko(Rect2(24, 20, ow + 36, 46))
	_hud_c.draw_string(f, Vector2(42, 52), ots, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.93, 0.7))
	# Kerronta: amisten kommentit.
	if _puhe_t > 0.0 and _puhe != "":
		var pw := minf(f.get_string_size(_puhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40.0, vs.x - 80.0)
		var pr := Rect2((vs.x - pw) / 2.0, 84, pw, 44)
		var al := clampf(_puhe_t / 0.5, 0.0, 1.0)
		_laatikko(pr, Color(0.09, 0.08, 0.07, 0.82 * al))
		_hud_c.draw_string(f, pr.position + Vector2(20, 30), _puhe, HORIZONTAL_ALIGNMENT_LEFT, pw - 40.0, 22, Color(1, 1, 1, al))
	# Alapalkki: suuttimet, väripurkit, näkymän nuolet, kumoa ja valmis.
	var y := vs.y - 150.0
	var pal_w := VARIT.size() * 62.0
	var x0 := (vs.x - pal_w) / 2.0
	_laatikko(Rect2(x0 - 250, y - 16, pal_w + 500, 104))
	for i in SUUTTIMET.size():
		var c := Vector2(x0 - 205 + i * 68.0, y + 36)
		var r := Rect2(c - Vector2(30, 36), Vector2(60, 84))
		_napit.append([r, "suutin%d" % i])
		if i == _suutin:
			_hud_c.draw_rect(r, Color(1.0, 0.9, 0.55, 0.22))
			_hud_c.draw_rect(r, Color(1.0, 0.9, 0.55), false, 2.0)
		var rr: float = [5.0, 12.0, 22.0][i]
		_hud_c.draw_circle(c - Vector2(0, 6), rr, Color(VARIT[_vari][1], 0.35 if i > 0 else 1.0))
		if i > 0:
			_hud_c.draw_circle(c - Vector2(0, 6), rr * 0.45, VARIT[_vari][1])
		var nm: String = SUUTTIMET[i][0]
		_hud_c.draw_string(f, Vector2(r.position.x - 4, r.end.y - 6), nm, HORIZONTAL_ALIGNMENT_CENTER, 68, 11, Color(1, 1, 1, 0.9))
	for i in VARIT.size():
		var cx := x0 + i * 62.0 + 31.0
		var nosto := 10.0 if i == _vari else 0.0
		var r2 := Rect2(cx - 28, y - 10, 56, 92)
		_napit.append([r2, "vari%d" % i])
		_purkki_2d(Vector2(cx, y + 70 - nosto), VARIT[i][1], i == _vari)
	var nx := x0 + pal_w + 22.0
	for t: Array in [["vasen", "◀"], ["oikea", "▶"]]:
		var r3 := Rect2(nx, y + 6, 44, 60)
		_napit.append([r3, t[0]])
		_hud_c.draw_rect(r3, Color(1, 1, 1, 0.1))
		_hud_c.draw_rect(r3, Color(1, 1, 1, 0.6), false, 1.5)
		var kk := r3.get_center()
		var sx := -1.0 if t[0] == "vasen" else 1.0
		_hud_c.draw_colored_polygon(PackedVector2Array([kk + Vector2(sx * 11, 0), kk + Vector2(-sx * 8, -13), kk + Vector2(-sx * 8, 13)]), Color(1.0, 0.93, 0.7))
		nx += 50.0
	for t: Array in [["kumoa", "Kumoa"], ["valmis", "Valmis"]]:
		var r4 := Rect2(nx + 6, y + 6 + (0 if t[0] == "kumoa" else 32), 84, 28)
		_napit.append([r4, t[0]])
		var on: bool = t[0] != "kumoa" or _kumoa != null
		_hud_c.draw_rect(r4, Color(0.2, 0.5, 0.25, 0.9) if t[0] == "valmis" else Color(1, 1, 1, 0.12 if on else 0.04))
		_hud_c.draw_rect(r4, Color(1, 1, 1, 0.7 if on else 0.25), false, 1.5)
		_hud_c.draw_string(f, Vector2(r4.position.x, r4.position.y + 20), t[1], HORIZONTAL_ALIGNMENT_CENTER, 84, 16, Color(1, 1, 1, 1.0 if on else 0.4))
	# Kursori: suuttimen kokoinen rengas osumakohdassa (koko kameran etäisyyden mukaan).
	if not _osuma.is_empty():
		var wp: Vector3 = to_global(_osuma.p)
		var etaisyys := _cam.global_position.distance_to(wp)
		var px := float(SUUTTIMET[_suutin][1]) / (2.0 * etaisyys * tan(deg_to_rad(_cam.fov) / 2.0)) * vs.y
		var col: Color = VARIT[_vari][1] if _osuma.kori else Color(1, 1, 1, 0.35)
		_hud_c.draw_arc(_hiiri, maxf(px, 3.0), 0.0, TAU, 32, Color(0, 0, 0, 0.6), 3.0)
		_hud_c.draw_arc(_hiiri, maxf(px, 3.0), 0.0, TAU, 32, col, 1.5)


## Maalipurkki paletissa: sävytetty lieriö, korkki, suutin ja etiketti.
func _purkki_2d(pohja: Vector2, c: Color, valittu: bool) -> void:
	var w := 34.0
	var h := 56.0
	var r := Rect2(pohja.x - w / 2.0, pohja.y - h, w, h)
	_hud_c.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.35))
	_hud_c.draw_rect(r, c)
	_hud_c.draw_rect(Rect2(r.position, Vector2(w * 0.28, h)), c.lightened(0.28))
	_hud_c.draw_rect(Rect2(r.position + Vector2(w * 0.78, 0), Vector2(w * 0.22, h)), c.darkened(0.3))
	_hud_c.draw_rect(Rect2(r.position + Vector2(0, h * 0.34), Vector2(w, h * 0.3)), Color(0.96, 0.95, 0.9, 0.92))
	_hud_c.draw_rect(Rect2(r.position + Vector2(5, h * 0.42), Vector2(w - 10, 5)), c.darkened(0.1))
	_hud_c.draw_rect(Rect2(pohja.x - w / 2.0 + 3, pohja.y - h - 8, w - 6, 8), Color(0.82, 0.82, 0.8))
	_hud_c.draw_rect(Rect2(pohja.x - 5, pohja.y - h - 15, 10, 7), Color(0.95, 0.95, 0.93))
	_hud_c.draw_rect(r, Color(0.05, 0.05, 0.05), false, 2.0)
	if valittu:
		_hud_c.draw_rect(r.grow(4), Color(1.0, 0.9, 0.55), false, 3.0)


# --- Testin apurit (bot = true) ----------------------------------------------------------------------------------------

func testi_nakyma(i: int) -> void:
	_nakyma = i
	_cam.transform = _nakyma_xf(i)
	_cam_t = 1.0
	_viime = {}


func testi_vari(i: int) -> void:
	_valitse_vari(i)


func testi_suutin(i: int) -> void:
	_suutin = i


## Veto ruudun suhteellisesta pisteestä a pisteeseen b (0–1) n askeleella; palauttaa korin osumien määrän.
func testi_veto(a: Vector2, b: Vector2, n: int) -> int:
	var vs := get_viewport().get_visible_rect().size
	_aloita_veto()
	var osumia := 0
	for i in n + 1:
		_hiiri = a.lerp(b, float(i) / n) * vs
		var o := _sade(_hiiri)
		if not o.is_empty() and o.kori:
			osumia += 1
		_maalaa(o)
		_osuma = o
	_lmb = false
	if _likainen:
		tex.update(img)
		_likainen = false
	return osumia


func testi_osuma(sp: Vector2) -> Dictionary:
	return _sade(sp * get_viewport().get_visible_rect().size)


func testi_kumoa() -> void:
	_kumoa_veto()
	tex.update(img)


func testi_valmis() -> void:
	_yrita_valmis()


func testi_keskeyta() -> void:
	_lopeta(false)
