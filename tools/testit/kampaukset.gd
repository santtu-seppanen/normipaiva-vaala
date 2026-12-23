extends Node3D
## Kampaukset (scripts/kampaus.gd) kuvina: jokainen tyyli ja sivuhahmojen tukan vaihtelu.
##   kampaus_<tyyli>_<kulma>: pää ja hartiat edestä (0), viistosta (45), sivulta (90) ja takaa (180)
##   vaihtelu_<rivi>_edesta | _takaa: sivuhahmojen lookeja (valitse) kuusi rinnakkain
##   lakki_<tyyli>: olkihattu, pipo ja lippis tyylin päällä
##   mummo_<nro>_<kulma>: pelin permanenttilookit läheltä, kaksi viimeistä huopahatulla
## Tarkistukset (TESTI VIKA): yksi näkyvä hiusverkko hahmoa kohti, ei toista tukkaa (curls, long_hair, braid) sen päällä,
## sama look antaa saman kampauksen ja hiuspisteet pysyvät kasvojen ulkopuolella (silmien ja suun edusta vapaana).
## KA_OSAT=tyylit,vaihtelu,lakit,mummot (oletus kaikki). KAMPAUS_LOKI=1: muotoilun kesto. Ajo: tools/testit/aja.sh tscn ...
const Looks := preload("res://scripts/looks.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Kampaus := preload("res://scripts/kampaus.gd")

const VARIT := [Color(0.24, 0.14, 0.09), Color(0.85, 0.7, 0.4), Color(0.55, 0.3, 0.15), Color(0.12, 0.08, 0.06), Color(0.45, 0.28, 0.16),
	Color(0.78, 0.78, 0.76)]

var out := "user://kampaukset"
var cam: Camera3D
var vikoja := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.56, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 152, 0)  # edestä yläviistosta (hahmon etu on -Z)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 26.0
	_run.call_deferred()


func _look(i: int, hair: String, col: Color) -> Dictionary:
	var paidat := [Color(0.7, 0.2, 0.25), Color(0.25, 0.4, 0.6), Color(0.85, 0.82, 0.74), Color(0.3, 0.5, 0.35), Color(0.55, 0.35, 0.6)]
	return {"model": "female", "shirt": paidat[i % paidat.size()], "pants": Color(0.3, 0.32, 0.4), "shoes": Color(0.3, 0.2, 0.15),
		"shoe": "lenkkari", "hair": hair, "hair_color": col, "height": 1.66, "skin": Color(1.0, 0.92, 0.86)}


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA %s" % s)


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nimi])


func _hiukset(c: Node3D) -> Array:
	var r := []
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and n.visible and String(n.name).trim_prefix("Human_") in Mpfb.HAIR.values():
			r.append(n)
	return r


func _tarkista(c: Node3D, nimi: String) -> void:
	var h := _hiukset(c)
	if h.size() != 1:
		_vika("%s: hiusverkkoja %d (pitää olla 1)" % [nimi, h.size()])
		return
	# Kasvojen edusta: silmien ja suun korkeudella (rungon avaruus, laesta 9–19 cm) keskellä ei hiuksia kasvojen edessä.
	var mi: MeshInstance3D = h[0]
	var top := -INF
	var ps := PackedVector3Array()
	var arr := mi.mesh.surface_get_arrays(0)
	for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		var p: Vector3 = mi.transform * v
		ps.append(p)
		top = maxf(top, p.y)
	var edessa := 0
	for p in ps:
		if absf(p.x) < 0.035 and top - p.y > 0.1 and top - p.y < 0.2 and p.z > 0.09:
			edessa += 1
	if edessa > 0:
		_vika("%s: %d hiuspistettä kasvojen edessä" % [nimi, edessa])


func _run() -> void:
	var osat := OS.get_environment("KA_OSAT")
	if osat == "":
		osat = "tyylit,vaihtelu,lakit,mummot"
	if "tyylit" in osat:
		await _tyylit()
	if "vaihtelu" in osat:
		await _vaihtelu()
	if "lakit" in osat:
		await _lakit()
	if "mummot" in osat:
		await _mummot()
	_yksi_tukka()
	print("KAMPAUKSET valmis: %d vikaa" % vikoja if vikoja > 0 else "KAMPAUKSET valmis: ei vikoja")
	get_tree().quit()


## Vanhan hahmomallin lisätukat (look.curls, long_hair, braid) eivät saa tulla MPFB-rungon tukan päälle: hahmossa on yhtä
## monta verkkoa niiden kanssa ja ilman.
func _yksi_tukka() -> void:
	var maara := []
	for lisa: Dictionary in [{}, {"curls": true, "long_hair": true, "braid": true}]:
		var look := _look(0, "Hair_Long", VARIT[0])
		look["kampaus"] = "suora"
		look.merge(lisa)
		var c: Node3D = Looks.make(self, look)
		maara.append(c.find_children("*", "MeshInstance3D", true, false).size())
		c.queue_free()
	print("KAMPAUKSET verkkoja ilman lisätukkaa %d, avainten kanssa %d" % [maara[0], maara[1]])
	if maara[0] != maara[1]:
		_vika("curls, long_hair tai braid tekee toisen tukan MPFB-rungolle (%d -> %d verkkoa)" % [maara[0], maara[1]])


## Pelin permanenttilookit (look.perm, look.perm_col) samoin kutsuin kuin pelissä: tukka on hiusverkko (kampaus "mummo")
## eikä vanhan mallin irtokiharoita (MultiMesh). Viimeiset kaksi huopahatulla.
func _mummot() -> void:
	var lookit := [Looks.MUMMOT[0], Looks.MUMMOT[1], Looks.MUMMOT[2],
		(load("res://scripts/kolmio_kohtaus.gd") as GDScript).get_script_constant_map()["RESIDENTS"]["Mummo kepin kanssa"],
		(load("res://scripts/teatteri_game.gd") as GDScript).get_script_constant_map()["ACTORS"]["hilma"]["look"], Looks.MUMMOT[2], Looks.MUMMOT[1]]
	for i in lookit.size():
		var look: Dictionary = lookit[i]
		var c: Node3D = Looks.make(self, look)
		var k := float(look.get("height", 1.8)) / 1.8
		if look.has("perm"):
			Looks.add_perm(c, look.perm, k, i >= 5)
		if i >= 5:
			Looks.add_felt_hat(c, look.get("hat", Color(0.2, 0.22, 0.3)), k)
		c.play("Idle", 0.0)
		_tarkista(c, "mummo %d" % i)
		if c.kampaus != "mummo" or not c.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
			_vika("mummo %d: kampaus '%s', irtokiharoita %d" % [i, c.kampaus, c.find_children("*", "MultiMeshInstance3D", true, false).size()])
		for f in 3:
			await get_tree().process_frame
		var paa: Vector3 = c.to_global(c.bone_position("Head")) + Vector3(0, 0.07, 0)
		for a: int in [0, 45, 90, 180]:
			cam.position = paa + Vector3(sin(deg_to_rad(a)), 0.08, -cos(deg_to_rad(a))) * 0.95
			cam.look_at(paa)
			await _kuva("mummo_%d_%d" % [i, a])
		c.queue_free()
		await get_tree().process_frame


func _tyylit() -> void:
	var i := 0
	for tyyli: String in Kampaus.TYYLIT:
		var look := _look(i, "Hair_Long", VARIT[i % 5])
		look["kampaus"] = tyyli
		var c: Node3D = Looks.make(self, look)
		c.play("Idle", 0.0)
		_tarkista(c, tyyli)
		for k: int in [0, 45, 90, 180]:
			var a := deg_to_rad(k)
			cam.position = Vector3(sin(a) * 1.75, 1.52, -cos(a) * 1.75)
			cam.look_at(Vector3(0, 1.42, 0))
			await _kuva("kampaus_%s_%d" % [tyyli, k])
		c.queue_free()
		i += 1


func _vaihtelu() -> void:
	var laskuri := {}
	var rivi := 0
	for hair: String in ["Hair_Long", "Hair_Long", "Hair_Buns", "Hair_Buns", "Hair_SimpleParted"]:
		var ryhma := []
		for i in 6:
			var look := _look(i + rivi, hair, (VARIT[i] as Color).lightened(0.04 * rivi) if i < 5 else VARIT[i])
			look["height"] = 1.6 + 0.02 * ((i * 3 + rivi) % 6)
			var c: Node3D = Looks.make(self, look)
			c.position = Vector3((i - 2.5) * 0.62, 0, 0)
			c.play("Idle", 0.0)
			ryhma.append(c)
			laskuri[hair + "/" + c.kampaus] = int(laskuri.get(hair + "/" + c.kampaus, 0)) + 1
			if Kampaus.valitse(look, c._mpfb_kind) != c.kampaus:
				_vika("rivi %d hahmo %d: kampaus vaihtui samalla lookilla" % [rivi, i])
			_tarkista(c, "rivi %d hahmo %d (%s)" % [rivi, i, c.kampaus])
		cam.position = Vector3(0, 1.5, -4.6)
		cam.look_at(Vector3(0, 1.3, 0))
		await _kuva("vaihtelu_%d_edesta" % rivi)
		for c: Node3D in ryhma:
			c.rotation.y = PI
		await _kuva("vaihtelu_%d_takaa" % rivi)
		for c: Node3D in ryhma:
			c.queue_free()
		await get_tree().process_frame
		rivi += 1
	print("KAMPAUKSET vaihtelu: %s" % str(laskuri))


func _lakit() -> void:
	var lakit := load("res://scripts/lakit.gd")
	for tyyli: String in ["hevari", "glamour", "pommi", "permis", "ponnari", "nuttura", "letti", "polkka"]:
		var ryhma := []
		for i in 3:
			var look := _look(i, "Hair_Long", VARIT[i])
			look["kampaus"] = tyyli
			var c: Node3D = Looks.make(self, look)
			if i == 0:
				lakit.olkihattu(c)
			elif i == 1:
				lakit.pipo(c, Color(0.2, 0.3, 0.5))
			else:
				Looks.add_cap(c)
			c.position = Vector3((i - 1) * 0.6, 0, 0)
			c.play("Idle", 0.0)
			ryhma.append(c)
		for k in 2:
			for c: Node3D in ryhma:
				c.rotation.y = PI * k + 0.5
			cam.position = Vector3(0, 1.6, -2.7)
			cam.look_at(Vector3(0, 1.5, 0))
			await _kuva("lakki_%s_%s" % [tyyli, ["edesta", "takaa"][k]])
		for c: Node3D in ryhma:
			c.queue_free()
		await get_tree().process_frame
