extends Node3D
## Vanhat hahmot (docs/vanhat.md): rivi edestä, kasvot läheltä edestä ja sivulta ja koko vartalo sivulta. Lookit luetaan
## pelin vakioista. Ajo: tools/testit/aja.sh tscn tools/testit/vanhat.tscn [--ennen] [--osa=1|2|3] [--kavely]
## --ennen: samat lookit ilman vanhuutta ("old": false), vertailuun. --osa: vain osa hahmoista (rinnakkaisajoon);
## 3 = päähineet harvan tukan päällä (vain osana 3).
## --kavely: kävelyn kahdeksan vaihetta sivulta kahdella hahmolla.
## Tarkistaa: vanha vartalo, vanhan iho, liiketyyli "vanha" ja se, ettei tyyli mene nivelrajoihin.
const Looks := preload("res://scripts/looks.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Lakit := preload("res://scripts/lakit.gd")
const VALI := 1.1
var out := "user://vanhat"
var ennen := false
var osa := 0
var kavely := false
var viat := 0
var cam: Camera3D


func _lista() -> Array:
	var a := [["vaari0", Looks.GRANDPAS[0]], ["vaari1", Looks.GRANDPAS[1]], ["vaari2", Looks.GRANDPAS[2]], ["raimo", Looks.RAIMO],
		["kapteeni", {"shirt": Color(0.06, 0.08, 0.2), "pants": Color(0.06, 0.08, 0.2), "shoes": Color(0.05, 0.05, 0.05), "shoe": "nauhakenka",
			"hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.92, 0.92, 0.9), "beard": true, "height": 1.74, "belly": 0.4}],
		["sulo_iakas", Looks.SULO]]
	var b := [["mummo0", Looks.MUMMOT[0]], ["mummo1", Looks.MUMMOT[1]], ["mummo2", Looks.MUMMOT[2]], ["akka", Looks.AKKA],
		["hilkka", preload("res://scripts/rikos/runoviikko.gd").HILKKA], ["hilja", preload("res://scripts/kirjastoauto_game.gd").HILJA_LOOK]]
	var kapteeni: Dictionary = a[4][1]
	var hatut := []
	for e: Array in [["koppalakki", "laki"], ["pipo", "vetaytynyt"], ["olki", "harva"], ["huopa", "laki"], ["suikka", "vetaytynyt"], ["lippis", "harva"]]:
		hatut.append([e[0], kapteeni.merged({"kalju": e[1]}, true)])
	return a if osa == 1 else b if osa == 2 else hatut if osa == 3 else a + b


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	ennen = "--ennen" in args
	kavely = "--kavely" in args
	for a in args:
		if a.begins_with("--osa="):
			osa = int(a.trim_prefix("--osa="))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.environment.ambient_light_energy = 0.45
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _vika(t: String) -> void:
	viat += 1
	print("TESTI VIKA vanhat: ", t)


func _shot(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde)
	await get_tree().process_frame
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))


func _run() -> void:
	var lista := _lista()
	if kavely:
		lista = [lista[0], lista[6]] if osa == 0 else [lista[0]]
	var hahmot := []
	for i in lista.size():
		var look: Dictionary = (lista[i][1] as Dictionary).duplicate()
		if ennen:
			look["old"] = false
			look.erase("iakas")
		var c: Node3D = Looks.make(self, look)
		if osa == 3:
			match String(lista[i][0]):
				"koppalakki": Lakit.koppalakki(c, "kapteeni")
				"pipo": Lakit.pipo(c, Color(0.62, 0.12, 0.1))
				"olki": Lakit.olkihattu(c)
				"huopa": Lakit.huopahattu(c, Color(0.35, 0.2, 0.25))
				"suikka": Lakit.suikka(c)
				"lippis": Looks.add_cap(c)
		c.position.x = float(i) * VALI
		c.play("Walk" if kavely else "Idle")
		hahmot.append(c)
		if not ennen and not look.get("iakas", false):
			if not String(c._mpfb_kind).ends_with("_old"):
				_vika("%s: vartalo %s" % [lista[i][0], c._mpfb_kind])
			if c.tyyli.get("nimi", "") != "vanha":
				_vika("%s: liiketyyli puuttuu" % lista[i][0])
	await get_tree().create_timer(0.8).timeout
	var n := hahmot.size()
	if kavely:
		for v in 8:
			for i in n:
				var c: Node3D = hahmot[i]
				c.anim.seek(c.anim.current_animation_length * v / 8.0, true)
				c.refresh_pose()
				_rajat(lista[i][0], c)
			await _shot("kavely_%d" % v, Vector3((n - 1) * VALI * 0.5, 0.85, 0), Vector3(1, 0.05, -0.55), 4.6, 30.0)
	else:
		await _shot("rivi_edesta", Vector3((n - 1) * VALI * 0.5, 0.85, 0), Vector3(0, 0.05, -1), 5.4 * n / 6.0, 42.0)
		for i in n:
			var c: Node3D = hahmot[i]
			_rajat(lista[i][0], c)
			var paa: Vector3 = c.global_position + c.bone_position("Head") + Vector3(0, 0.07, 0)
			for m in n:
				hahmot[m].visible = m == i
			await _shot("%s_kasvot" % lista[i][0], paa, Vector3(0.35, 0.03, -1), 0.75, 26.0)
			await _shot("%s_profiili" % lista[i][0], paa, Vector3(1, 0.1, 0.12), 0.75, 26.0)
			await _shot("%s_sivu" % lista[i][0], c.global_position + Vector3(0, 0.86, 0), Vector3(1, 0.05, 0), 4.0, 28.0)
	print("TESTI vanhat: hahmoja %d, vikoja %d" % [n, viat])
	get_tree().quit()


func _rajat(nimi: String, c: Node3D) -> void:
	if not c.tyyli.is_empty() and int(c.tyyli.rajattu) > 0:
		_vika("%s: liiketyyli rajattiin nivelrajoihin (%d luuta)" % [nimi, c.tyyli.rajattu])
