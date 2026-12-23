extends Node3D
## Yhden hahmon katselmus: koko vartalo edestä, sivuilta ja takaa sekä pään, kauluksen, vyötärön ja käsivarren lähikuvat.
## Ulkonäkö luetaan pelin omasta vakiosta, joten kuvissa on sama hahmo kuin pelissä (lisäosat: viikset, otsatukka, asu).
## Ajo: tools/testit/aja.sh tscn tools/testit/hahmo_lahikuvat.tscn --skripti=rasvanappi_game.gd --vakio=BOUNCER
## Hahmo katsoo -Z:aan (Looks.make), joten "etu" on kuvattu -Z:n puolelta. HAHMO-rivit: luiden paikat, kallon mitat ja
## kasvojen kiintopisteet (Looks.face_marks). --pronssi: Kajaanin sankaripatsaan sotilas (kajaani.gd _bronze_figure:
## yksivärinen hahmo sotilaspuvussa) pelin vakion sijaan. --chaplin: penkkareiden Chaplin (penkkarit_game.gd: musta puku,
## viikset Looks.add_chaplin tavallisella vartalolla). --anim=<nimi>: muu animaatio kuin Idle.
const Looks := preload("res://scripts/looks.gd")
var out := "user://hahmo_lahikuvat"
var skripti := "rasvanappi_game.gd"
var vakio := "BOUNCER"
var pronssi := false
var chaplin := false
var anim := "Idle"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if a.begins_with("--skripti="):
			skripti = a.substr(10)
		elif a.begins_with("--vakio="):
			vakio = a.substr(8)
		elif a.begins_with("--anim="):
			anim = a.substr(7)
		elif a == "--pronssi":
			pronssi = true
		elif a == "--chaplin":
			chaplin = true
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.76, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	for rot in [Vector3(-35, 160, 0), Vector3(-25, -30, 0)]:  # valo edestä ja takaa: kumpikaan puoli ei jää varjoon
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = rot
		sun.light_energy = 0.9
		add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.95 else Vector3(0, 0, 1))
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))


func _run() -> void:
	var gd: GDScript = load("res://scripts/" + skripti)
	var look: Variant = gd.get_script_constant_map().get(vakio) if gd != null else null
	if pronssi:
		var bz := Color(0.32, 0.36, 0.26)  # kajaani.gd BRONZE
		look = {"shirt": bz, "pants": bz, "shoes": bz, "hair_color": bz, "skin": bz, "shine": 0.6, "hair": "Hair_Buzzed", "height": 1.85,
			"army": true}
	if chaplin:
		look = {"shirt": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "hair": "Hair_SimpleParted", "height": 1.7}
	if not look is Dictionary:
		print("TESTI VIKA hahmo_lahikuvat: vakiota %s ei löydy skriptistä %s" % [vakio, skripti])
		get_tree().quit()
		return
	var c: Node3D = Looks.make(self, look)
	if chaplin:
		Looks.add_chaplin(c)
	if pronssi:
		Looks.pronssiksi(c, look.skin)
	c.play(anim)
	await get_tree().create_timer(0.6).timeout  # animaatio asettuu
	var paa: Vector3 = c.bone_position("Head")
	var sd: Dictionary = Looks.skull_dims(c)
	print("HAHMO %s %s: pituus %s, luut Head %s neck_01 %s spine_03 %s spine_01 %s pelvis %s upperarm_l %s" % [skripti, vakio,
		look.get("height", "-"), paa, c.bone_position("neck_01"), c.bone_position("spine_03"), c.bone_position("spine_01"),
		c.bone_position("pelvis"), c.bone_position("upperarm_l")])
	print("HAHMO kallo: ", sd)
	var fm: Dictionary = Looks.face_marks(c)
	var ho: Vector3 = Looks.rest_origin(c, "Head")
	print("HAHMO kasvot (pään attach-paikasta): laki %.3f kulmakaari %.3f silmät %.3f nenänpää %.3f (z %.3f) nenän alus %.3f ylähuuli %.3f" % [
		float(fm.top) - ho.y, float(fm.brow) - ho.y, float(fm.eye) - ho.y, (fm.nose as Vector2).x - ho.y, (fm.nose as Vector2).y - ho.z,
		float(fm.sub) - ho.y, float(fm.lip) - ho.y])
	var keski := Vector3(0, float(look.get("height", 1.75)) * 0.52, 0)
	var kallo := paa + Vector3(0, 0.09, 0)
	for v in [["koko_etu", Vector3(0, 0.05, -1)], ["koko_vasen", Vector3(-1, 0.05, 0)], ["koko_oikea", Vector3(1, 0.05, 0)],
			["koko_taka", Vector3(0, 0.05, 1)]]:
		await _shot(v[0], keski, v[1], 3.3, 36.0)
	for v in [["paa_etu", Vector3(0, 0, -1)], ["paa_vasen", Vector3(-1, 0, 0)], ["paa_oikea", Vector3(1, 0, 0)],
			["paa_viisto", Vector3(-0.7, 0.15, -0.7)], ["paa_yla", Vector3(0, 1, -0.02)], ["paa_taka", Vector3(0, 0, 1)]]:
		await _shot(v[0], kallo, v[1], 0.75, 30.0)
	await _shot("kaulus_etu", c.bone_position("neck_01") + Vector3(0, -0.05, 0), Vector3(0, 0.1, -1), 0.9, 30.0)
	await _shot("kaulus_sivu", c.bone_position("neck_01") + Vector3(0, -0.05, 0), Vector3(-1, 0.1, -0.2), 0.9, 30.0)
	await _shot("vyo_etu", c.bone_position("spine_01"), Vector3(0, 0.1, -1), 1.1, 30.0)
	await _shot("vyo_sivu", c.bone_position("spine_01"), Vector3(-1, 0.1, 0), 1.1, 30.0)
	await _shot("vyo_taka", c.bone_position("spine_01"), Vector3(0, 0.1, 1), 1.1, 30.0)
	await _shot("kasivarsi", c.bone_position("upperarm_l") + Vector3(0, -0.12, 0), Vector3(-1, 0.1, -0.5), 0.8, 30.0)
	print("HAHMO valmis ", out)
	get_tree().quit()
