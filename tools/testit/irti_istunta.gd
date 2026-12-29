extends Node3D
## Istuja, joka asetellaan kartan taustarakennuksessa irti kohtauksesta (pose.gd _odota_puuta): asennon pitää olla sama kuin
## kohtauksessa asetellulla. Godotin animaatio ei asetu luurangolle irti puusta, ja istuja vajosi ennen penkin läpi.
## Ajo: tools/testit/aja.sh tscn tools/testit/irti_istunta.tscn  (kuva irti_istunta.png: vasen kohtauksessa, oikea irti)

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")
const ISTUIN := 0.43
const RAJA := 0.01  # m: suurin sallittu ero

var ulos := "user://irti"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			ulos = a
	DirAccess.make_dir_recursive_absolute(ulos)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color(0.6, 0.65, 0.7)
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 30, 0)
	l.shadow_enabled = true
	add_child(l)
	var mitat: Array[Dictionary] = []
	for irti in [false, true]:
		var paikka := Node3D.new()
		paikka.position = Vector3(1.6 if irti else 0.0, 0, 0)
		if not irti:
			add_child(paikka)
		B.mesh(paikka, B.boxm(Vector3(0.46, 0.03, 0.42)), Vector3(0, ISTUIN - 0.015, 0), Color(0.2, 0.35, 0.25))
		var h := Looks.make(paikka, {"shirt": Color(0.55, 0.5, 0.35), "pants": Color(0.22, 0.3, 0.2), "hair": "Hair_Buzzed", "height": 1.76, "belly": 0.4})
		h.play("Sitting_Idle", 0.0)
		Pose.seat(h, Vector3(0, 0, 1), Vector3(0, ISTUIN + 0.012, 0))
		Pose.feet_to_floor(h, 0.0, Vector3(0, 0, 1))
		h.refresh_pose()
		Pose.hands_on_thighs(h, paikka)
		if irti:
			add_child(paikka)
		for k in 3:
			await get_tree().process_frame
		h.process_mode = Node.PROCESS_MODE_DISABLED
		h.anim.seek(0.0, true)
		h.refresh_pose()
		var m := {}
		for luu in ["pelvis", "Head", "hand_l", "hand_r", "foot_l", "foot_r"]:
			m[luu] = Pose.rel_xf(h, paikka) * h.bone_position(luu)
		mitat.append(m)
	var vikoja := 0
	var lantio: float = mitat[1].pelvis.y - ISTUIN
	if absf(lantio - Pose.HIP_OVER_SEAT) > 0.03:
		vikoja += 1
		print("TESTI VIKA irti_istunta: lantio %.3f m istuimesta" % lantio)
	for luu: String in mitat[0]:
		var ero: float = (mitat[0][luu] as Vector3).distance_to(mitat[1][luu])
		print("IRTI %s ero %.4f m" % [luu, ero])
		if ero > RAJA:
			vikoja += 1
			print("TESTI VIKA irti_istunta: %s on %.3f m eri paikassa kuin kohtauksessa aseteltu" % [luu, ero])
	var c := Camera3D.new()
	c.fov = 38
	add_child(c)
	c.look_at_from_position(Vector3(2.6, 1.5, 2.6), Vector3(0.8, 0.65, 0.2))
	c.current = true
	for k in 6:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ulos.path_join("irti_istunta.png"))
	print("IRTI valmis, vikoja %d" % vikoja)
	get_tree().quit()
