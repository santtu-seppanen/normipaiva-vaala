extends Node3D
## Kasvojen ilmeet (scripts/ilmeet.gd): koontikuva jokaisesta ilmeestä edestä, vinosta ja sivulta, ja jokaisesta kanavasta edestä.
## tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska] [--esitys]
##   --hahmot: hahmon nimi (_look) tai vartalotyyppi (f_norm, m_old, ...)
##   --iso: lisäksi täysikokoinen lähikuva näistä ilmeistä edestä ja sivulta, kanavista (esim. suu_auki) täysillä viistosta
##   --muunnelmat: säätöapu, suun lähikuva usealla painoyhdistelmällä (MUUNNELMAT)
##   --esitys: ei kuvia, vaan ilmeet vaihtuvat räpytyksen ja puheen kanssa (videota varten: aja.sh --video tscn ...)
## Tulostaa ILMEET-rivit: yhdistettyjen pisteiden määrä, mittakaava, jokaisen kanavan suurin siirto paistetusta verkosta,
## hampaiden näkyvyys ja rungon verkon vaihdon tarkistus. VIKA-rivi = testi epäonnistuu.

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Mokki := preload("res://scripts/mokki.gd")

const RUUTU := 360
const KULMAT := [0.0, 40.0, 90.0]

var out := "user://ilmeet"
var cam: Camera3D
var teksti: Label
var names := ["santtu", "sinikka"]
var isot: PackedStringArray = []
var esitys := false
var muunnelmat := false
var vikoja := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a[0].begins_with("--"):
		out = a[0]
	for s in a:
		if s.begins_with("--hahmot="):
			names = s.substr(9).split(",")
		elif s.begins_with("--iso="):
			isot = s.substr(6).split(",")
		elif s == "--esitys":
			esitys = true
		elif s == "--muunnelmat":
			muunnelmat = true
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)  # edestä yläviistosta (hahmo katsoo -Z)
	add_child(sun)
	var s2 := DirectionalLight3D.new()
	s2.rotation_degrees = Vector3(-20, 140, 0)
	s2.light_energy = 0.5
	add_child(s2)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.6, 0.6, 0.6))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var cl := CanvasLayer.new()
	add_child(cl)
	teksti = Label.new()
	teksti.position = Vector2(292, 6)
	teksti.add_theme_font_size_override("font_size", 56)
	teksti.add_theme_color_override("font_color", Color.WHITE)
	teksti.add_theme_color_override("font_outline_color", Color.BLACK)
	teksti.add_theme_constant_override("outline_size", 12)
	cl.add_child(teksti)
	_run.call_deferred()


func _look(n: String) -> Dictionary:
	var l: Dictionary
	match n:
		"santtu": l = Mokki.SANTTU_LOOK.duplicate()
		"santtu_sile":  # ilman partaa: suupieli näkyy
			l = Mokki.SANTTU_LOOK.duplicate()
			l["beard"] = false
		"sinikka": l = Looks.SINIKKA.duplicate()
		"pelaaja": l = Looks.player()
		"tero": l = Looks.TERO.duplicate()
		"akka": l = Looks.AKKA.duplicate()
		"tiffany":
			l = ((load("res://scripts/kajaani_baari_interior.gd") as GDScript).get_script_constant_map()["STRIPPARI_LOOK"] as Dictionary).duplicate()
			l["cap"] = ""
			return l
		_:
			if n.begins_with("f_") or n.begins_with("m_"):  # vartalotyyppi (assets/characters/mpfb/<tyyppi>.glb)
				l = {"model": "female" if n.begins_with("f_") else "male", "mpfb_kind": n}
			else:
				l = Looks.JUNTTI.duplicate()
	l["cap"] = ""
	l.erase("glam")
	return l


func _g(c: Node3D, b: String) -> Vector3:
	return c.to_global(c.bone_position(b))


func _kamera(c: Node3D, yaw_deg: float, fov := 18.0, dist := 1.0) -> void:
	var target := _g(c, "Head") + Vector3(0, 0.005, 0)
	var fwd := _g(c, "ball_l") - _g(c, "foot_l")
	fwd.y = 0
	fwd = fwd.normalized()
	cam.fov = fov
	cam.global_position = target + fwd.rotated(Vector3.UP, deg_to_rad(yaw_deg)) * dist
	cam.look_at(target, Vector3.UP)


func _kuva() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	var img := get_viewport().get_texture().get_image()
	var h := img.get_height()
	return img.get_region(Rect2i((img.get_width() - h) / 2, 0, h, h))


func _run() -> void:
	for n: String in names:
		var c: Node3D = Looks.make(self, _look(n))
		c.restart("Idle", 0.0, 0.0)
		for i in 6:
			await get_tree().process_frame
		var ilm: Node = Ilmeet.liita(c)
		if ilm == null:
			print("ILMEET VIKA %s: ilmeitä ei saatu (ei MPFB-hahmo?)" % n)
			vikoja += 1
			c.queue_free()
			continue
		ilm.rapsytys = false
		_mittaa(n, c, ilm)
		if esitys:
			await _esitys(c, ilm)
		elif muunnelmat:
			await _muunnelmat(n, c, ilm)
		else:
			await _koonti(n, c, ilm)
			await _vaihto(n, c, ilm)
		c.queue_free()
		await get_tree().process_frame
	print("valmis ", out, " vikoja ", vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Kanavan suurin siirto paistetusta rungon verkosta lepoon verrattuna: [liikkuneita pisteitä, suurin siirto (m)].
func _siirto(mi: MeshInstance3D, ilm: Node, kan: String) -> Array:
	ilm.aseta("neutraali", 1.0, true)
	var a0: PackedVector3Array = mi.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ilm.aseta({kan: 1.0}, 1.0, true)
	var a1: PackedVector3Array = mi.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ilm.aseta("neutraali", 1.0, true)
	var suurin := 0.0
	var liikkui := 0
	for v in a0.size():
		var d := a0[v].distance_to(a1[v])
		suurin = maxf(suurin, d)
		if d > 1e-5:
			liikkui += 1
	return [liikkui, suurin]


## Jokainen kanava täysillä: pisteitä pitää liikkua, eikä siirto saa olla järjetön (suun avaus n. 39 mm x mittakaava / 0,1).
func _mittaa(n: String, c: Node3D, ilm: Node) -> void:
	var rivit := PackedStringArray()
	for kan: String in Ilmeet.kanavat():
		var r := _siirto(c.body_mi, ilm, kan)
		rivit.append("%s %d / %.1f mm" % [kan, r[0], r[1] * 1000.0])
		if r[0] == 0 or r[1] > 0.08:
			print("ILMEET VIKA %s kanava %s: siirto ei ole järkevä (%d pistettä, %.1f mm)" % [n, kan, r[0], r[1] * 1000.0])
			vikoja += 1
	print("ILMEET %s kanavat (pisteitä / suurin siirto): %s" % [n, ", ".join(rivit)])
	var suu: MeshInstance3D = c.find_child("Hampaat", true, false)
	if suu == null or suu.mesh.get_surface_count() != 2 or suu.visible:
		print("ILMEET VIKA %s: hampaat ja kieli puuttuvat tai näkyvät levossa" % n)
		vikoja += 1
	else:
		ilm.aseta("nauru", 1.0, true)
		var nakyy := suu.visible
		ilm.aseta("neutraali", 1.0, true)
		print("ILMEET %s hampaat: %d + %d pistettä, näkyy naurussa %s, levossa %s" % [n,
			(suu.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
			(suu.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), nakyy, suu.visible])
		if not nakyy or suu.visible:
			vikoja += 1


## Rungon verkon vaihto kuten amatoori_asu.gd _inset_body tekee: uusi verkko samoista tauluista ilman muotoavaimia,
## metatiedot kopioituna. Ilmeiden pitää palata seuraavilla ruuduilla uudelle verkolle, ja takaisin vaihdettu ilmeverkko
## pitää kelvata sellaisenaan (ei uutta rakennusta).
func _vaihto(n: String, c: Node3D, ilm: Node) -> void:
	var mi: MeshInstance3D = c.body_mi
	var vanha: ArrayMesh = mi.mesh
	var kopio := ArrayMesh.new()
	for s in vanha.get_surface_count():
		var fmt := vanha.surface_get_format(s)
		var flags := fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		for sh in [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,
				Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]:
			flags |= fmt & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << sh)
		kopio.add_surface_from_arrays(vanha.surface_get_primitive_type(s), vanha.surface_get_arrays(s), [], {}, flags)
		kopio.surface_set_material(s, vanha.surface_get_material(s))
	for mk in vanha.get_meta_list():
		kopio.set_meta(mk, vanha.get_meta(mk))
	mi.mesh = kopio
	for i in 3:
		await get_tree().process_frame
	var uusi: Mesh = mi.mesh
	var r1 := _siirto(mi, ilm, "suu_auki") if uusi.get_blend_shape_count() > 0 else [0, 0.0]
	var ok1: bool = uusi != kopio and uusi != vanha and r1[1] > 0.01
	mi.mesh = vanha
	for i in 3:
		await get_tree().process_frame
	var r2 := _siirto(mi, ilm, "suu_auki") if mi.mesh.get_blend_shape_count() > 0 else [0, 0.0]
	var ok2: bool = mi.mesh == vanha and r2[1] > 0.01
	print("ILMEET %s verkon vaihto: uudelle verkolle %s (suu aukeaa %.1f mm), palautus %s (%.1f mm)" % [n,
		"OK" if ok1 else "VIKA", r1[1] * 1000.0, "OK" if ok2 else "VIKA", r2[1] * 1000.0])
	if not ok1 or not ok2:
		vikoja += 1


func _koonti(n: String, c: Node3D, ilm: Node) -> void:
	var nimet: Array = Ilmeet.ILMEET.keys()
	var arkki := Image.create(RUUTU * nimet.size(), RUUTU * KULMAT.size(), false, Image.FORMAT_RGBA8)
	for i in nimet.size():
		ilm.aseta(nimet[i], 1.0, true)
		for k in KULMAT.size():
			_kamera(c, KULMAT[k])
			teksti.text = String(nimet[i]) if k == 0 else ""
			var img: Image = await _kuva()
			if isot.has(nimet[i]) and k != 1:
				img.save_png("%s/%s_%s_%s.png" % [out, n, nimet[i], "etu" if k == 0 else "sivu"])
			img.resize(RUUTU, RUUTU, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			arkki.blit_rect(img, Rect2i(0, 0, RUUTU, RUUTU), Vector2i(i * RUUTU, k * RUUTU))
	arkki.save_png("%s/%s_ilmeet.png" % [out, n])
	# kanavat yksi kerrallaan täysillä, edestä (6 saraketta)
	var kan: Array = Ilmeet.kanavat()
	var sar := 6
	var rivit := ceili(float(kan.size()) / sar)
	var arkki2 := Image.create(RUUTU * sar, RUUTU * rivit, false, Image.FORMAT_RGBA8)
	_kamera(c, 20.0)
	for i in kan.size():
		ilm.aseta({kan[i]: 1.0}, 1.0, true)
		teksti.text = String(kan[i])
		var img: Image = await _kuva()
		if isot.has(kan[i]):
			img.save_png("%s/%s_%s_viisto.png" % [out, n, kan[i]])
		img.resize(RUUTU, RUUTU, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		arkki2.blit_rect(img, Rect2i(0, 0, RUUTU, RUUTU), Vector2i((i % sar) * RUUTU, (i / sar) * RUUTU))
	arkki2.save_png("%s/%s_kanavat.png" % [out, n])
	teksti.text = ""


## Säätöapu (--muunnelmat): suun lähikuva usealla painoyhdistelmällä rinnakkain, jotta ilmeen painot voi valita kuvasta.
## Lista on työlista: vaihda rivit, kun säädät jotain ilmettä. Nykyiset nauru (n1) ja tuska (t2) valittiin näistä;
## n3, n4 ja t1 (suu_irvi hymyn tai suu_leven kanssa) vetävät miehillä suupieleen tumman viivan.
const MUUNNELMAT := [
	["n0", {"hymy": 1.0, "suu_auki": 0.5, "suu_ylos": 0.25}],
	["n1", {"hymy": 1.0, "suu_auki": 0.4, "suu_ylos": 0.8, "suu_rako": 0.5}],
	["n2", {"hymy": 1.0, "suu_auki": 0.4, "suu_ylos": 1.0, "suu_rako": 0.8}],
	["n3", {"hymy": 1.0, "suu_auki": 0.35, "suu_irvi": 0.6, "suu_ylos": 0.6}],
	["n4", {"hymy": 0.8, "suu_auki": 0.3, "suu_irvi": 0.8, "suu_ylos": 0.8}],
	["n5", {"hymy": 1.0, "suu_auki": 0.5, "suu_ylos": 1.2, "suu_rako": 1.0}],
	["n6", {"hymy": 1.0, "suu_auki": 0.61, "suu_ylos": 0.8, "suu_rako": 0.5}],  # nauru ja puheen suurin avaus
	["t0", {"suu_auki": 0.35, "suu_leve": 1.0, "nena": 0.9, "suu_irvi": 0.5}],
	["t1", {"suu_auki": 0.35, "suu_leve": 1.0, "nena": 0.9, "suu_irvi": 0.5, "suu_ylos": 0.7}],
	["t2", {"suu_auki": 0.25, "suu_leve": 1.0, "nena": 0.9, "huulet_auki": 0.5}],
	["y0", {"suu_auki": 0.45, "suu_torvi": 0.25}],
	["y1", {"suu_auki": 0.5, "suu_torvi": 0.5}],
	["y2", {"suu_auki": 0.4, "suu_torvi": 0.7}],
]


func _muunnelmat(n: String, c: Node3D, ilm: Node) -> void:
	var sar := 6
	var koko := 480
	var arkki := Image.create(koko * sar, koko * ceili(float(MUUNNELMAT.size()) / sar), false, Image.FORMAT_RGBA8)
	for i in MUUNNELMAT.size():
		ilm.aseta(MUUNNELMAT[i][1], 1.0, true)
		# suu on n. 7,5 cm pääluun alapuolella (pään mittakaavassa): kuva-ala n. 14 cm
		var target := _g(c, "Head") + Vector3(0, -0.068 * c.scale.y, 0)
		var fwd := _g(c, "ball_l") - _g(c, "foot_l")
		fwd.y = 0
		cam.fov = 8.0
		cam.global_position = target + fwd.normalized().rotated(Vector3.UP, deg_to_rad(12.0)) * 1.0
		cam.look_at(target, Vector3.UP)
		teksti.text = String(MUUNNELMAT[i][0])
		var img: Image = await _kuva()
		img.resize(koko, koko, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		arkki.blit_rect(img, Rect2i(0, 0, koko, koko), Vector2i((i % sar) * koko, (i / sar) * koko))
	arkki.save_png("%s/%s_muunnelmat.png" % [out, n])
	teksti.text = ""


func _esitys(c: Node3D, ilm: Node) -> void:
	ilm.rapsytys = true
	c.restart("Idle", 0.0, 1.0)
	_kamera(c, 15.0, 22.0)
	for nimi: String in ["neutraali", "hymy", "nauru", "yllattynyt", "vihainen", "surullinen", "tuska", "neutraali"]:
		teksti.text = nimi
		ilm.aseta(nimi)
		await get_tree().create_timer(1.6).timeout
	teksti.text = "puhe"
	ilm.puhu(3.5)
	await get_tree().create_timer(3.8).timeout
	teksti.text = ""
	(await _kuva()).save_png("%s/%s_esitys_loppu.png" % [out, String(c.name).validate_filename()])  # aja.sh odottaa kuvaa
