extends Node3D
## Katse (scripts/katse.gd, V-525). Vihreät iirikset, jotta niiden paikan voi mitata kuvasta.
## 1) Suunnat: kaksi hahmoa katsoo viiteen suuntaan. Iiriksen näkyvän osan siirtymää eteen-katseesta verrataan laskettuun
##    (säde * suunta): luomi ja silmäkulma peittävät osan iiriksestä, joten siirtymä jää vajaaksi (OSUUS). 2) Keskustelu: hahmo valitsee katsottavan itse: puhujaa katsotaan yli puolet ajasta, selän takana
##    olevaa ei koskaan. Ajo: tools/testit/aja.sh tscn tools/testit/katse.tscn

const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const VIHREA := Color(0.0, 0.9, 0.0)
const SADE := 0.0145  # silmämunan säde (m)
const OSUUS := 0.5  # sivulle siirtymästä näkyy vähintään tämä osa
const PYSTY := 0.25  # ylös ja alas luomi peittää iiriksestä suurimman osan: siirtymä vähintään näin monta mm oikeaan suuntaan

var out := "user://katse"
var cam: Camera3D
var vikoja := 0
var _eteen := {}  # silmän puoli -> iiriksen paikka (mm), kun hahmo katsoo eteen


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not String(args[0]).begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.55, 0.62)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 160, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 20.0
	add_child(cam)
	cam.current = true
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	await _suunnat()
	await _keskustelu()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _hahmo(look: Dictionary, p: Vector3, kohti: Vector3, vihreat := false) -> Node3D:
	var l := look.duplicate()
	if vihreat:
		l["silmat"] = VIHREA
	var c: Node3D = Looks.make(self, l)
	c.position = p
	c.rotation.y = atan2(-(kohti.x - p.x), -(kohti.z - p.z))  # hahmon etu on -Z
	c.restart("Idle", 0.0, 0.0)
	return c


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _suunnat() -> void:
	for look: Dictionary in [Looks.ARTO, Looks.MINTTU]:
		var c := _hahmo(look, Vector3.ZERO, Vector3(0, 0, -5), true)
		c.ilmeet.rapsytys = false
		await _odota(3)
		var k = c.ilmeet.katse
		for s: Array in [["eteen", 0.0, 0.0], ["vasen", 22.0, 0.0], ["oikea", -22.0, 0.0], ["ylos", 0.0, 12.0], ["alas", 0.0, -16.0], ["yli", 70.0, 0.0]]:
			var paa: Transform3D = c.skeleton.global_transform * c.skeleton.get_bone_global_pose(k._luu) * k._lepo
			var silmat: Vector3 = paa * k._keski
			var a := deg_to_rad(s[1])
			var b := deg_to_rad(s[2])
			c.ilmeet.katso(silmat + paa.basis.orthonormalized() * Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b)) * 2.0)
			cam.look_at_from_position(silmat + paa.basis.orthonormalized() * Vector3(0, 0, 1.0), silmat)
			await _odota(25)
			paa = c.skeleton.global_transform * c.skeleton.get_bone_global_pose(k._luu) * k._lepo
			silmat = paa * k._keski
			cam.look_at_from_position(silmat + paa.basis.orthonormalized() * Vector3(0, 0, 1.0), silmat)
			var tied := "%s/%s_%s.png" % [out, String(look.kuka), s[0]]
			await Ruutu.kuva(self, tied)
			_mittaa(k, paa, Image.load_from_file(tied), "%s %s" % [look.kuka, s[0]], s)
		c.queue_free()
		await _odota(2)


## Iiriksen näkyvän osan keskikohta kuvassa (vihreät pisteet silmän ympärillä) millimetreinä kasvojen tasossa.
func _mittaa(k, paa: Transform3D, kuva: Image, nimi: String, s: Array) -> void:
	var koko := Vector2(kuva.get_size()) / get_viewport().get_visible_rect().size
	var kulma: Vector2 = k.suunta
	var odotus := Vector2(clampf(s[1], -26.0, 26.0), s[2])
	if (Vector2(rad_to_deg(kulma.x), rad_to_deg(kulma.y)) - odotus).length() > 3.0:
		_vika("%s: katse %s, piti olla %s astetta" % [nimi, Vector2(rad_to_deg(kulma.x), rad_to_deg(kulma.y)), odotus])
	for puoli: float in [-1.0, 1.0]:
		var ke: Vector3 = paa * (k._keski + Vector3(0.0295 * puoli, 0, 0))
		var kp := cam.unproject_position(ke) * koko
		var mm := (cam.unproject_position(ke + paa.basis.orthonormalized() * Vector3(0.01, 0, 0)) * koko - kp).length() / 10.0
		var summa := Vector2.ZERO
		var n := 0
		var r := int(mm * 14.0)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := Vector2i(int(kp.x) + x, int(kp.y) + y)
				if q.x < 0 or q.y < 0 or q.x >= kuva.get_width() or q.y >= kuva.get_height():
					continue
				var v := kuva.get_pixelv(q)
				if v.g > v.r * 1.6 and v.g > v.b * 1.6 and v.g > 0.12:
					summa += Vector2(x, y)
					n += 1
		if n < 12:
			_vika("%s silmä %d: iiris ei näy (%d pistettä)" % [nimi, puoli, n])
			continue
		var on := summa / n / mm  # mm: x = hahmon vasemmalle (kamera on kasvojen edessä), y = alas
		if s[0] == "eteen":
			_eteen[puoli] = on
			continue
		var siirto: Vector2 = on - _eteen[puoli]
		var piti := Vector2(sin(kulma.x), -sin(kulma.y)) * SADE * 1000.0
		print("KATSE %s silmä %d: iiris siirtyi %.1f, %.1f mm, laskettu %.1f, %.1f mm (%d pistettä)" % [nimi, puoli, siirto.x, siirto.y, piti.x, piti.y, n])
		if absf(piti.x) > 1.0 and (siirto.x / piti.x < OSUUS or siirto.x / piti.x > 1.2):
			_vika("%s silmä %d: iiris siirtyi sivulle %.1f mm, piti %.1f mm" % [nimi, puoli, siirto.x, piti.x])
		if absf(piti.y) > 1.0 and siirto.y * signf(piti.y) < PYSTY:
			_vika("%s silmä %d: iiris siirtyi pystyyn %.1f mm, piti %.1f mm" % [nimi, puoli, siirto.y, piti.y])


func _keskustelu() -> void:
	seed(7)
	var a := _hahmo(Looks.ARTO, Vector3(0, 0, 0.6), Vector3(0, 0, -0.6))
	var b := _hahmo(Looks.MINTTU, Vector3(-0.45, 0, -0.6), Vector3(0, 0, 0.6))
	var c := _hahmo(Looks.TERO, Vector3(0.45, 0, -0.6), Vector3(0, 0, 0.6))
	var taka := _hahmo(Looks.PEKKA, Vector3(0.0, 0, 1.6), Vector3(0, 0, 0.6))
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(1.6, 1.7, 1.1), Vector3(0, 1.45, -0.3))
	await _odota(3)
	for puhuja: Node3D in [b, c]:
		var osuu := 0
		var selka := 0
		var n := 0
		puhuja.ilmeet.puhu(20.0)
		for i in 600:
			await get_tree().process_frame
			if i < 260:
				continue  # edellinen valinta ehtii vaihtua
			n += 1
			var k = a.ilmeet.katse
			if not k._sivussa and k._katsottu == puhuja:
				osuu += 1
			if k._katsottu == taka:
				selka += 1
		puhuja.ilmeet.vaikene()
		print("KATSE keskustelu: puhujaa katsottu %d / %d ruutua, selän takana olevaa %d" % [osuu, n, selka])
		if osuu < n / 2:
			_vika("puhujaa katsotaan liian vähän: %d / %d" % [osuu, n])
		if selka > 0:
			_vika("hahmo katsoo selkänsä taakse")
		await Ruutu.kuva(self, "%s/keskustelu_%s.png" % [out, "vasen" if puhuja == b else "oikea"])
