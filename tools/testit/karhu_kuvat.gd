extends Node3D
## Karhu (scripts/karhu.gd) ilman pelimaailmaa. aja.sh tscn tools/testit/karhu_kuvat.tscn -- --osa=asennot
##   asennot: jokainen tila sivulta ja viistosti, pää läheltä, pentu.
##   kavely: kävely, laukka ja nousu ruutusarjana sivulta; mittaa tukijalan liu'un.
##   sopivuus: pedon (scripts/beast.gd) karhu joka vaiheessa.

const B := preload("res://scripts/build.gd")
const Beast := preload("res://scripts/beast.gd")
const Karhu := preload("res://scripts/karhu.gd")

var out := "user://karhu"
var vikoja := 0
var cam: Camera3D


func _ok(cond: bool, t: String) -> void:
	print(("KR OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kr_%s.png" % nimi))


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_lava()
	match _arg("--osa", "asennot"):
		"asennot":
			await _asennot()
		"kavely":
			await _kavely()
		"sopivuus":
			await _sopivuus()
	print("KR valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _lava() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.42, 0.33)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.70, 0.86)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-24, 130, 0)
	l.light_color = Color(1.0, 0.82, 0.6)
	l.light_energy = 1.6
	l.shadow_enabled = true
	add_child(l)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.30, 0.33, 0.18))
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()


func _kuvaa(p: Vector3, t: Vector3, fov: float, nimi: String) -> void:
	cam.position = p
	cam.look_at(t)
	cam.fov = fov
	await _snap(nimi)


func _asennot() -> void:
	var k := Karhu.new()
	k.kerroksia = 24
	add_child(k)
	var i := 0
	for tila: String in ["seiso", "kavele", "haistele", "syo", "pysty", "istu"]:
		k.tila = tila
		k.vauhti = 0.9 if tila == "kavele" else 0.0
		for f in 200:
			k.animoi(1.0 / 60.0)
		i += 1
		var yla := 1.05 if tila == "pysty" else 0.68
		await _kuvaa(Vector3(6.4, yla + 0.35, -0.2), Vector3(0, yla, -0.2), 26.0, "%02d_%s_sivu" % [i, tila])
		await _kuvaa(Vector3(2.7, yla + 0.45, -5.4), Vector3(0, yla, -0.2), 26.0, "%02d_%s_viisto" % [i, tila])
	k.vauhti = 0.0
	k.tila = "seiso"
	k.katse = Vector3(3.0, 1.3, -6.0)
	for f in 400:
		k.animoi(1.0 / 60.0)
	await _kuvaa(Vector3(2.7, 1.3, -5.4), k.paikka("paa"), 9.0, "20_paa_katse")
	await _kuvaa(Vector3(3.4, 1.2, -1.1), k.paikka("paa"), 12.0, "21_paa_sivu")
	await _kuvaa(Vector3(2.2, 0.5, -2.4), k.paikka("ranne_o"), 11.0, "22_kapala")
	var pentu := Karhu.new()
	pentu.koko = 0.45
	pentu.paan_koko = 1.28
	pentu.savy = Color(1.15, 1.08, 1.0)
	pentu.position = Vector3(1.1, 0, -0.9)
	pentu.rotation.y = 0.5
	add_child(pentu)
	pentu.animoi(0.1)
	await _kuvaa(Vector3(5.5, 1.0, -4.0), Vector3(0.3, 0.55, -0.3), 22.0, "23_pentu")


func _kavely() -> void:
	var k := Karhu.new()
	k.kerroksia = 12
	add_child(k)
	for q: Array in [["kavely", 0.9], ["laukka", 7.0]]:
		k.vauhti = q[1]
		k.tila = "kavele"
		for f in 120:
			k.animoi(1.0 / 60.0)
		var edellinen := {}
		var liuku := 0.0
		for i in 8:
			var askel := k._askelmitta() / float(q[1]) / 8.0
			for f in 10:
				k.animoi(askel / 10.0)
				for l: String in ["ranne_o", "ranne_v", "nilkka_o", "nilkka_v"]:
					var p: Vector3 = k._p[l]
					if edellinen.has(l) and p.y < (k._lepo[l] as Vector3).y + 0.004 and (edellinen[l] as Vector3).y < (k._lepo[l] as Vector3).y + 0.004:
						liuku = maxf(liuku, absf((p.z - (edellinen[l] as Vector3).z) - float(q[1]) * askel / 10.0) / (askel / 10.0))
					edellinen[l] = p
			await _kuvaa(Vector3(6.4, 1.0, -0.2), Vector3(0, 0.66, -0.2), 26.0, "%s_%d" % [q[0], i])
		print("KR %s: tukijalan liuku enintään %.2f m/s vauhdissa %.1f" % [q[0], liuku, q[1]])
		_ok(liuku < 0.25 * float(q[1]), "%s: tukijalka pysyy maassa" % q[0])
	k.vauhti = 0.0
	k.tila = "pysty"
	for i in 8:
		for f in 12:
			k.animoi(1.0 / 60.0)
		await _kuvaa(Vector3(6.4, 1.2, -0.2), Vector3(0, 0.95, -0.2), 30.0, "nousu_%d" % i)


## Pedon (beast.gd) karhu samoissa vaiheissa kuin pelissä: lähestyy, nousee, ryntää, lähtee.
func _sopivuus() -> void:
	var b := Beast.new()
	b.kind = "karhu"
	add_child(b)
	b.set_physics_process(false)
	for q: Array in [["approach", 1.2, 90], ["standoff", 0.0, 110], ["charge", 9.0, 40], ["leave", 2.0, 60]]:
		b.phase = q[0]
		b._speed = q[1]
		b._t = 0.0
		for f in q[2]:
			b._animate(1.0 / 60.0)
		await _kuvaa(Vector3(5.5, 1.5, -4.0), Vector3(0, 0.95, -0.2), 28.0, "peto_%s" % q[0])
	b._roar()
	for f in 24:
		b._animate(1.0 / 60.0)
	await _kuvaa(Vector3(3.0, 1.4, -4.0), Vector3(0, 1.0, -1.0), 20.0, "peto_karjunta")
