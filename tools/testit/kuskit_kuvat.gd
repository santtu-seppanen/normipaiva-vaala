extends Node3D
## Kuski Kaisuan puimurin ja traktorin penkillä (scripts/kaisua_ajoneuvo.gd kuski) ilman maailmaa: lantio istuimen pinnassa, selkä
## selkänojassa, jalkapohjat tasanteella, kädet ratin kehällä, läpimenot ja kuvat joka puolelta. Aja aina, kun ajettavan koneen
## ohjaamoa tai mittoja muutetaan. Ajo: tools/testit/aja.sh tscn tools/testit/kuskit_kuvat.tscn [--vain=puimuri]

const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Ajoneuvo := preload("res://scripts/kaisua_ajoneuvo.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")

const KUVAT := {"oikea": Vector3(1, 0.10, -0.15), "vasen": Vector3(-1, 0.10, -0.15), "etu": Vector3(-0.35, 0.35, -1), "ylhaalta": Vector3(0.02, 1, 0.15), "kadet": Vector3(-0.6, 0.8, -0.7), "jalat": Vector3(-1, 0.12, -0.5)}

var _cam: Camera3D
var _out := "user://kuskit"
var _viat := 0


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.70, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	_cam.fov = 38.0
	if vain in ["", "puimuri"]:
		await _kone("puimuri", Koneet.C_SEAT, 2.30, Koneet.C_WHEEL, Koneet.C_WHEEL_TILT)
	if vain in ["", "traktori"]:
		await _kone("traktori", Koneet.T_SEAT, Koneet.T_PLATE_Y, Koneet.T_WHEEL, Koneet.T_WHEEL_TILT)
	print("KUSKIT valmis, vikoja %d" % _viat)
	get_tree().quit()


func _kone(laji: String, istuin: Vector3, lattia: float, ratti: Vector3, kallio: float) -> void:
	var kone := Node3D.new()
	add_child(kone)
	if laji == "puimuri":
		Koneet.puimuri(kone)
	else:
		Koneet.traktori(kone)
	# Koneen omat pinnat säteitä varten: istuin ja lattia mitataan mallista, ei vakioista (malli voi muuttua vakion jäädessä).
	for mi: MeshInstance3D in kone.find_children("*", "MeshInstance3D", true, false):
		mi.create_trimesh_collision()
	for i in 3:
		await get_tree().physics_frame
	istuin.y = _pinta(kone, Vector3(istuin.x, istuin.y + 0.35, istuin.z))
	var kuski: Node3D = Ajoneuvo.kuski(kone, laji, Looks.player())
	for i in 5:
		await get_tree().process_frame
	var viat := 0
	# Lantio ja reidet istuimen kohdalla: alin piste istuimen pintaan nähden (pehmuste painuu enintään 3 cm).
	var alin := INF
	for p in Pose.limb_points(kuski, kone, ["pelvis", "thigh_l", "thigh_r"]):
		if absf(p.x - istuin.x) < 0.17 and absf(p.z - istuin.z) < 0.16:
			alin = minf(alin, p.y)
	var rako := alin - istuin.y
	viat += _mittaa(laji, "lantion rako istuimeen", rako, -0.03, 0.015)
	for lr: String in ["_l", "_r"]:
		var pohja := INF
		var keski2 := Vector3.ZERO
		var pisteet: PackedVector3Array = Pose.limb_points(kuski, kone, ["foot" + lr, "ball" + lr])
		for p in pisteet:
			pohja = minf(pohja, p.y)
			keski2 += p / pisteet.size()
		lattia = _pinta(kone, keski2 + Vector3(0, 0.05, 0))
		if kuski.shoe_mi != null:
			pohja -= kuski.shoe_sole
		viat += _mittaa(laji, "jalkapohja%s lattiaan" % lr, pohja - lattia, -0.01, 0.035)
		# Rystysten etäisyys ratin kehään (säde 0,185 m).
		var g: Vector3 = Basis(Vector3.RIGHT, kallio).inverse() * (kuski.transform * kuski.bone_position("middle_01" + lr) - ratti)
		var keha := Vector2(Vector2(g.x, g.z).length() - 0.185, g.y).length()
		viat += _mittaa(laji, "rystyset%s kehältä" % lr, keha, 0.0, 0.06)
	viat += Asento.seat_report(kuski, kone, istuin.y, lattia, Vector3.FORWARD)
	print("KUSKI %s: istuimen pinta %.3f, lattia %.3f" % [laji, istuin.y, lattia])
	viat += Asento.solids(kuski, self, 2.0)
	_viat += viat
	if viat > 0:
		print("TESTI VIKA %s: kuskin asennossa %d vikaa" % [laji, viat])
	var keski := istuin + Vector3(0, 0.25, -0.30)
	for nimi: String in KUVAT:
		var d: Vector3 = (KUVAT[nimi] as Vector3).normalized()
		if nimi == "kadet":
			keski = ratti
		elif nimi == "jalat":
			keski = Vector3(0, lattia + 0.12, istuin.z - 0.45)
		_cam.look_at_from_position(keski + d * (1.2 if nimi in ["kadet", "jalat"] else 3.0), keski, Vector3.UP if nimi != "ylhaalta" else Vector3.FORWARD)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, laji, nimi])
	kone.free()


## Koneen ylin pinta pisteen alla (koneen kehys = maailma).
func _pinta(kone: Node3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -1.5, 0))
	q.hit_back_faces = false
	var o := kone.get_world_3d().direct_space_state.intersect_ray(q)
	return (o.position as Vector3).y if not o.is_empty() else -INF


func _mittaa(laji: String, mika: String, arvo: float, ala: float, yla: float) -> int:
	var ok := arvo >= ala and arvo <= yla
	print("KUSKI %s: %s %.1f cm %s" % [laji, mika, arvo * 100.0, "OK" if ok else "VIKA (%.1f…%.1f)" % [ala * 100.0, yla * 100.0]])
	return 0 if ok else 1
