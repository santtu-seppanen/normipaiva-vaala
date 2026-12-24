extends Node3D
## Nimettyjen sivuhahmojen kasvot (scripts/ilmeet.gd, docs/ilmeet.md "Kenellä on kasvot"): jokainen hahmo rakennetaan
## pelin omasta ulkonäöstä (vakiot ladataan skripteistä), ja tarkistetaan, että kasvot tulevat avaimesta "kuka", tunnus on
## oikea, muotoavaimet ja hampaat ovat paikallaan ja ilme liikuttaa kasvoja. Jokaisesta lähikuva ja koontikuvat.
## tools/testit/aja.sh tscn tools/testit/ilmeet_hahmot.tscn
## Tulostaa HAHMO-rivit; TESTI VIKA -rivi = testi epäonnistuu.
## Ei kata hahmoja, joiden ulkonäkö on kirjoitettu suoraan rakentajaan (Marjatta, Dingo, Raija, Routasielu, Kemppainen,
## Pöllänen, perho-Reijo, linnan teinit, Lönnrot, mopopojat, Sari): niiden rungot ovat samoja tyyppejä kuin tässä, ja
## kolme on tehty tähän samoin arvoin (merkitty tähdellä).

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const VALI := 1.6
const ILMEET := ["neutraali", "hymy", "nauru", "yllattynyt", "epaluulo", "vihainen"]

var out := "user://ilmeet_hahmot"
var cam: Camera3D
var nimi_l: Label
var vikoja := 0
var kuvat: Array = []  # [otsikko, Image]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a[0].begins_with("--"):
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	add_child(sun)
	var s2 := DirectionalLight3D.new()
	s2.rotation_degrees = Vector3(-20, 140, 0)
	s2.light_energy = 0.5
	add_child(s2)
	B.mesh(self, B.boxm(Vector3(200, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.6, 0.6, 0.6))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var cl := CanvasLayer.new()
	add_child(cl)
	nimi_l = Label.new()
	nimi_l.add_theme_font_size_override("font_size", 44)
	nimi_l.add_theme_color_override("font_color", Color.WHITE)
	nimi_l.add_theme_color_override("font_outline_color", Color.BLACK)
	nimi_l.add_theme_constant_override("outline_size", 10)
	nimi_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	nimi_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nimi_l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	nimi_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_child(nimi_l)
	_run.call_deferred()


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ilmeet_hahmot: ", s)


func _vakio(polku: String, nimi: String) -> Variant:
	var s: GDScript = load(polku)
	var m := s.get_script_constant_map() if s != null else {}
	if not m.has(nimi):
		_vika("%s: vakio %s puuttuu" % [polku, nimi])
		return {}
	return m[nimi]


## [otsikko, tunnus, ulkonäkö, permanentti]. Tähti = ulkonäkö on tehty tässä samoin arvoin kuin pelin rakentajassa.
## Permanentti lisätään kuten pelissä (spray.gd: Looks.add_perm rakentamisen jälkeen).
func _lista() -> Array:
	var r := "res://scripts/"
	var amis: Dictionary = _vakio(r + "rikos/amikset.gd", "LOOKS")
	var teatteri: Dictionary = _vakio(r + "teatteri_game.gd", "ACTORS")
	var asukkaat: Dictionary = _vakio(r + "kolmio_kohtaus.gd", "RESIDENTS")
	var reservi: Dictionary = _vakio(r + "rk_ammunta_game.gd", "RESERVISTS")
	var hilma: Dictionary = (Looks.MUMMOT[1] as Dictionary).duplicate()
	hilma["shirt"] = Color(0.42, 0.3, 0.5)
	hilma["kuka"] = "hilma"
	var aili: Dictionary = (Looks.MUMMOT[0] as Dictionary).duplicate()
	aili.erase("perm")
	aili["hair"] = "Hair_Buns"
	aili["hair_color"] = Color(0.6, 0.45, 0.35)
	aili["kuka"] = "aili"
	var sotilas: Variant = load(r + "sotilas.gd")
	var maatila: Variant = load(r + "maatila_paikka.gd")
	var kaisua: RefCounted = maatila.kaisua()
	var kyllonen: Dictionary = sotilas.look((reservi.get("valvoja", {}) as Dictionary).merged({"kuka": "kyllonen"}))
	var pasanen: Dictionary = sotilas.look((reservi.get("a2", {}) as Dictionary).merged({"kuka": "pasanen"}))
	return [
		["Tero", "tero", Looks.TERO], ["Pentti", "pentti", Looks.PENTTI], ["Arto", "arto", Looks.ARTO], ["Pekka", "pekka", Looks.PEKKA],
		["Roivainen", "roivainen", _vakio(r + "ratsia.gd", "COP")], ["Janttu", "janttu", _vakio(r + "janttu.gd", "LOOK")],
		["Eila", "eila", _vakio(r + "kauppa_auto.gd", "EILA")], ["Toivo", "toivo", _vakio(r + "vaala.gd", "OSTAJA_LOOK")],
		["Maire", "maire", _vakio(r + "kirjastoauto.gd", "MAIRE")], ["Aarne", "aarne", Looks.AARNE], ["Raimo", "raimo", Looks.RAIMO],
		["Pannu-Sulo", "sulo", Looks.SULO], ["Hevari-Tero", "hevari_tero", Looks.HEVARI_TERO],
		["Sivikki-Timo", "sivikki_timo", Looks.SIVIKKI_TIMO], ["Katja", "katja", Looks.KATJA], ["Joni", "joni", Looks.JONI],
		["Esa", "esa", Looks.ESA], ["Minttu", "minttu", Looks.MINTTU], ["Reijo", "reijo", Looks.REIJO],
		["Reiska", "reiska", _vakio(r + "rikos/getaway.gd", "REISKA_LOOK")], ["Kimmo", "kimmo", _vakio(r + "rikos/temppu_patsas.gd", "KIMMO")],
		["Sepi", "sepi", _vakio(r + "rikos/temppu_tynnyri.gd", "SEPI_LOOK")], ["Kake", "kake", _vakio(r + "rikos/temppu_karry.gd", "KAKE_LOOK")],
		["Jani", "jani", _vakio(r + "rikos/temppu_keulinta.gd", "JANI_LOOK")], ["Jere", "jere", _vakio(r + "korkki_game.gd", "JERE")],
		["Masa", "masa", amis.get("masa", {})], ["Pertza", "pertza", amis.get("pertza", {})], ["Make (amis)", "make_amis", amis.get("make", {})],
		["Jipe", "jipe", amis.get("jipe", {})], ["Hilkka", "hilkka", _vakio(r + "rikos/runoviikko.gd", "HILKKA")],
		["Jarno", "jarno", _vakio(r + "rikos/pilluralli.gd", "JARNO")], ["Tiina", "tiina", _vakio(r + "rikos/hyvastit.gd", "TIINA")],
		["Jussi", "jussi", _vakio(r + "rikos/hyvastit.gd", "JUSSI")], ["Kauko", "kauko", _vakio(r + "jaahalli_game.gd", "KAUKO")],
		["Aune", "aune", _vakio(r + "keitto_game.gd", "AUNE")], ["Heikkinen", "heikkinen", _vakio(r + "megamanta_game.gd", "HEIKKINEN")],
		["Vero-Raimo", "vero_raimo", asukkaat.get("Verotoimiston Raimo", {})],
		["Hilma (teatteri)", "hilma_teatteri", (teatteri.get("hilma", {}) as Dictionary).get("look", {})],
		["Matti", "matti", (teatteri.get("matti", {}) as Dictionary).get("look", {})],
		["Hilma-mummo*", "hilma", hilma, true], ["Aili*", "aili", aili], ["Pasanen*", "pasanen", pasanen],
		# Lähikuvissa näkyvät roolihahmot (lähikuvaselvitys 2026-12-22).
		["Kaisuan isäntä", "isanta_kaisua", kaisua.isanta_look], ["Kaisuan emäntä", "emanta_kaisua", kaisua.emanta_look],
		["Kyllönen*", "kyllonen", kyllonen], ["Portsari", "rasva_portsari", _vakio(r + "rasvanappi_game.gd", "BOUNCER")],
		["Myyjä", "manta_myyja", _vakio(r + "megamanta_game.gd", "MYYJA")],
		["Paperimies", "paperimies", _vakio(r + "megamanta_game.gd", "PAPERIMIES")],
		["Opiskelija", "opiskelija", _vakio(r + "megamanta_game.gd", "OPISKELIJA")],
	]


func _g(c: Node3D, b: String) -> Vector3:
	return c.to_global(c.bone_position(b))


func _kamera(c: Node3D) -> void:
	var target := _g(c, "Head") + Vector3(0, 0.005, 0)
	var fwd := _g(c, "ball_l") - _g(c, "foot_l")
	fwd.y = 0
	fwd = fwd.normalized()
	cam.fov = 20.0
	cam.global_position = target + fwd.rotated(Vector3.UP, deg_to_rad(12.0)) * 1.15
	cam.look_at(target, Vector3.UP)


func _kuva(otsikko: String) -> void:
	nimi_l.text = otsikko
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	var img := get_viewport().get_texture().get_image()
	var k := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - k) / 2, 0, k, k))
	kuvat.append([otsikko, img])


func _run() -> void:
	var lista := _lista()
	var hahmot: Array = []
	var tyypit := {}
	for i in lista.size():
		var e: Array = lista[i]
		var look: Dictionary = e[2]
		if look.is_empty():
			_vika("%s: ulkonäkö puuttuu" % e[0])
			hahmot.append(null)
			continue
		if String(look.get("kuka", "")) != e[1]:
			_vika("%s: ulkonäön kuka on '%s', odotettu '%s'" % [e[0], look.get("kuka", ""), e[1]])
		var t0 := Time.get_ticks_usec()
		var c: Node3D = Looks.make(self, look)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		c.position = Vector3((i - lista.size() * 0.5) * VALI, 0, 0)
		if e.size() > 3 and look.has("perm"):
			Looks.add_perm(c, look.perm, float(look.get("height", 1.8)) / 1.8)
		c.restart("Idle", 0.0, 0.0)
		hahmot.append(c)
		var ilm := c.get_node_or_null("Ilmeet")
		var kind := String(c.get("_mpfb_kind"))
		tyypit[kind] = int(tyypit.get(kind, 0)) + 1
		var muotoja := 0
		var hampaat := false
		if ilm != null:
			for m: Array in ilm._mis:
				muotoja = maxi(muotoja, (m[0] as MeshInstance3D).mesh.get_blend_shape_count())
			hampaat = ilm._suu != null
		print("HAHMO %-18s kuka %-15s tyyppi %-8s luonti %4.0f ms, kasvot %s, muotoavaimia %d, hampaat %s" % [e[0], e[1], kind, ms,
			ilm != null, muotoja, hampaat])
		if ilm == null or c.get("ilmeet") != ilm:
			_vika("%s: kasvot puuttuvat" % e[0])
		elif ilm.kuka != e[1]:
			_vika("%s: tunnus '%s', odotettu '%s'" % [e[0], ilm.kuka, e[1]])
		elif muotoja < Ilmeet.KANAVAT.size() or not hampaat:
			_vika("%s: muotoavaimia %d / %d, hampaat %s" % [e[0], muotoja, Ilmeet.KANAVAT.size(), hampaat])
	print("HAHMO ruumiintyypit: ", tyypit)
	for k in 8:
		await get_tree().process_frame
	# Ilme jokaiselle vuorotellen ja lähikuva; nauru avaa suun (kanava suu_auki liikkuu).
	for i in lista.size():
		var c: Node3D = hahmot[i]
		if c == null or c.get_node_or_null("Ilmeet") == null:
			continue
		var ilm: Node = c.get_node("Ilmeet")
		var ilme: String = ILMEET[i % ILMEET.size()]
		ilm.rapsytys = false
		ilm.aseta(ilme, 1.0, true)
		_kamera(c)
		await get_tree().process_frame
		await get_tree().process_frame
		if ilme == "nauru" and ilm.arvo("suu_auki") < 0.3:
			_vika("%s: nauru ei avaa suuta (%.2f)" % [lista[i][0], ilm.arvo("suu_auki")])
		await _kuva("%s: %s" % [lista[i][0], ilme])
		ilm.aseta("neutraali", 1.0, true)
	_koonti()
	print("HAHMO valmis ", out, " hahmoja ", lista.size(), " vikoja ", vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Koontikuvat: 6 saraketta, enintään 4 riviä kuvaa kohden (koonti_1.png, koonti_2.png).
func _koonti() -> void:
	var k := 320
	var sar := 6
	var per := sar * 4
	var sivu := 0
	while sivu * per < kuvat.size():
		var n := mini(per, kuvat.size() - sivu * per)
		var img := Image.create(sar * k, ceili(n / float(sar)) * k, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.1, 0.1, 0.12))
		for i in n:
			var p: Image = kuvat[sivu * per + i][1].duplicate()
			p.convert(Image.FORMAT_RGBA8)
			p.resize(k, k, Image.INTERPOLATE_LANCZOS)
			img.blit_rect(p, Rect2i(0, 0, k, k), Vector2i((i % sar) * k, (i / sar) * k))
		img.save_png("%s/koonti_%d.png" % [out, sivu + 1])
		sivu += 1
