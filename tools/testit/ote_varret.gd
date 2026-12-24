extends Node3D
## Ote ohuista varsista (scripts/ote.gd): ratti, mopon kahva, maila ja keppi (säde 8–20 mm) vanhalla ja sivuavalla sormimallilla.
## Tulostaa jokaisen sormen jaoksen raon varteen (VARSI-rivit, mm tyvi/keski/kärki) ja ottaa lähikuvat kämmenen ja rystysten puolelta.
## Sivuavalla mallilla yksikään jaos ei saa painua yli LAPI:n varteen eikä keskijaos tai sormenpää jäädä yli IRTI:n irti (TESTI
## VIKA): irti oleva sormenpää tarkoittaa, että sormi roikkuu suorana varren yli. TAIVUTUS-rivit: nivelten koukistus (astetta).
## Ajo: tools/testit/aja.sh tscn tools/testit/ote_varret.tscn [--sateet=12.5,16] [--mallit=vanha,sivuava] [--hahmot=mies,nainen]
## [--vinot=0.15,0.5] (varren vinous kämmenessä, rad; vasara 0,4, sorkkarauta 0,5, peitsi 0,6)

const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const LAPI := -0.003
const IRTI := 0.006

var out := "user://ote_varret"
var cam: Camera3D
var vikoja := 0
var vinot := [0.15, 0.5]


func _ready() -> void:
	var sateet := [12.5, 16.0, 20.0]
	var mallit := ["vanha", "sivuava"]
	var hahmot := ["mies", "nainen"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sateet="):
			sateet = Array(a.trim_prefix("--sateet=").split(",")).map(func(s: String) -> float: return s.to_float())
		elif a.begins_with("--vinot="):
			vinot = Array(a.trim_prefix("--vinot=").split(",")).map(func(s: String) -> float: return s.to_float())
		elif a.begins_with("--mallit="):
			mallit = Array(a.trim_prefix("--mallit=").split(","))
		elif a.begins_with("--hahmot="):
			hahmot = Array(a.trim_prefix("--hahmot=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	cam = Camera3D.new()
	cam.fov = 19.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var valo := DirectionalLight3D.new()
	valo.light_energy = 0.9
	cam.add_child(valo)  # valo kameran vierestä: sormien välit erottuvat molemmilta puolilta
	valo.rotation_degrees = Vector3(-35, 30, 0)
	for nimi: String in hahmot:
		var ch: Node3D = Looks.make(self, Looks.player() if nimi == "mies" else {"model": "female"})
		ch.play("Idle", 0.0, 0.0)
		for i in 4:
			await get_tree().process_frame
		for r: float in sateet:
			for vino: float in vinot:
				for malli: String in mallit:
					await _yksi(ch, "%s_r%04.1f_v%.2f_%s" % [nimi, r, vino, malli], r / 1000.0, malli, vino)
		ch.queue_free()
		await get_tree().process_frame
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA varsien otteissa %d vikaa" % vikoja)
	get_tree().quit()


func _yksi(ch: Node3D, nimi: String, r: float, malli: String, vino: float) -> void:
	var sivuava := malli != "vanha"
	var varsi := Node3D.new()
	B.mesh(varsi, B.cyl(r, r, 0.3, 24), Vector3.ZERO, Color(0.75, 0.62, 0.35))
	var opts := {"oblique": vino, "sivuava": sivuava}
	Ote.hold(ch, "_r", varsi, r, Vector3.ZERO, opts)
	for i in 3:
		await get_tree().process_frame
	var g := Ote.solve(ch, "_r", r, opts, Ote.fit(ch, "_r", r, opts))
	var raot := Ote.gaps(ch, "_r", g, 0.09, true)
	var rivi := ["kämmen %.1f" % (float(raot.get("palm", NAN)) * 1000.0)]
	for f: String in Ote.FINGERS + ["thumb"]:
		var o := []
		for k: String in ["01", "02", "03"]:
			var v: float = raot.get("%s_%s" % [f, k], NAN)
			o.append("%.1f" % (v * 1000.0))
			if sivuava and v < LAPI:
				vikoja += 1
				print("TESTI VIKA %s: %s_%s varren sisällä %.1f mm" % [nimi, f, k, -v * 1000.0])
			if sivuava and f != "thumb" and v > IRTI and (k == "03" or (k == "02" and f in ["index", "middle"])):
				vikoja += 1
				print("TESTI VIKA %s: %s_%s irti varresta %.1f mm" % [nimi, f, k, v * 1000.0])
		rivi.append("%s %s" % [f, "/".join(o)])
	print("VARSI %s: %s" % [nimi, ", ".join(rivi)])
	var sk: Skeleton3D = ch.skeleton
	var taivutus := []
	for f: String in Ote.FINGERS:
		var o := []
		for k: String in ["01", "02", "03"]:
			var bi := sk.find_bone("%s_%s_r" % [f, k])
			var asteet := rad_to_deg(sk.get_bone_pose_rotation(bi).angle_to(sk.get_bone_rest(bi).basis.get_rotation_quaternion()))
			o.append("%.0f" % asteet)
		taivutus.append("%s %s" % [f, "/".join(o)])
	print("TAIVUTUS %s: %s" % [nimi, ", ".join(taivutus)])
	var kb := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	var n := (kb * (g.n as Vector3)).normalized()
	var a := (kb * (g.a as Vector3)).normalized()  # kohti etusormea
	var f := (kb * (g.f as Vector3)).normalized()
	var kohde := varsi.global_position
	# Kuvat kämmenen ja rystysten puolelta sekä varren suunnassa: lähitaso leikkaa reiden kameran edestä.
	for s: Array in [["kammen", n * 0.8 + a * 0.35 + f * 0.15, a, 0.4], ["rystyset", f * 0.75 + a * 0.45 - n * 0.35, a, 0.05],
			["paalta", a, -f, 0.05]]:
		cam.near = s[3]
		cam.look_at_from_position(kohde + (s[1] as Vector3).normalized() * 0.48, kohde, s[2])
		await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_%s.png" % [out, nimi, s[0]])
