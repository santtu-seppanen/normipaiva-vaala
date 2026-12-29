extends Node3D
## Lintubongauksen kiikari ja omat kädet (scripts/lintu_game.gd) studiossa ilman maailmaa: noston vaiheet eri katselukulmissa.
## Tarkistaa: kädet putkilla (enintään 12 mm) ja nivelet rajoissa. Ajo: tools/testit/aja.sh tscn tools/testit/kiikari_kuvat.tscn [--hae]

const Peli := preload("res://scripts/lintu_game.gd")
const B := preload("res://scripts/build.gd")

var _out := "user://kiikari"
var _vikoja := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	we.environment.sky = taivas
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(400, 0.1, 400)), Vector3(0, -0.05, 180), Color(0.16, 0.33, 0.46))
	B.mesh(self, B.boxm(Vector3(30, 0.1, 6)), Vector3(0, -0.02, 0), Color(0.42, 0.45, 0.25))
	var g := Peli.new()
	g.bot = true
	add_child(g)
	g.set_process(false)
	g._amb = null
	g._ui.visible = false
	if "--hae" in OS.get_cmdline_user_args():
		_hae(g)
	for v: Array in [["0_rinnalla", 0.0, 0.05], ["1_alas", 0.0, -0.25], ["2_ylos", 0.0, 0.7], ["3_nousee", 0.25, 0.05], ["4_nousee", 0.42, 0.05], ["5_silmilla", 0.58, 0.05], ["6_silmilla_ylos", 0.58, 0.8]]:
		g._zoom = v[1]
		g._pitch = v[2]
		for i in 3:
			g._update_cam(0.0)
			await get_tree().process_frame
		for lr: String in ["_r", "_l"]:
			var tk: Array = g._omat._tyokalut[lr]
			var e: float = g._omat.virhe(lr, tk) * 1000.0
			print("KIIKARI %s: käsi%s %.0f mm putkesta, nivelkorjauksia %d" % [v[0], lr, e, g._omat.hahmo.nivel_korjaukset])
			if e > 12.0:
				_vikoja += 1
				push_warning("TESTI VIKA kiikari: %s käsi%s %.0f mm irti putkesta" % [v[0], lr, e])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
	print("KIIKARI %s" % ("OK" if _vikoja == 0 else "VIKOJA %d" % _vikoja))
	get_tree().quit(0 if _vikoja == 0 else 1)


## Rinta-asennon ja otteen haku: pienin käsien siirtymä nivelrajauksen jälkeen rinnalla ja silmillä.
func _hae(g: Node3D) -> void:
	var tulos := []
	for kierto in [18, 19, 20, 21, 22, 23]:
		for ky: Vector3 in [Vector3(0.72, -0.64, -0.26), Vector3(0.3, -1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.5, -0.9, -0.2)]:
			g.ote_kulma = kierto * TAU / 24.0
			g.ote_kyynar = ky
			g._otteet.clear()
			for p: Vector3 in [Vector3(0, -0.15, -0.36), Vector3(0, -0.165, -0.38), Vector3(0, -0.16, -0.34)]:
				for x: float in [-0.45, -0.25, -0.1]:
					g.alhaalla = [p, Vector3(x, 0, 0)]
					var pahin := 0.0
					var korj := 0
					for z: Array in [[0.0, 0.05], [0.0, 0.7], [0.3, 0.4], [0.58, 0.05], [0.58, 0.9]]:
						g._zoom = z[0]
						g._pitch = z[1]
						g._update_cam(0.0)
						g._omat.hahmo.refresh_pose()
						for lr: String in ["_r", "_l"]:
							pahin = maxf(pahin, g._omat.virhe(lr, g._omat._tyokalut[lr]))
						korj += int(g._omat.hahmo.nivel_korjaukset)
					tulos.append([pahin * 1000.0 + korj * 2.0, pahin * 1000.0, korj, kierto, ky, p, x])
	tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for t: Array in tulos.slice(0, 12):
		print("HAKU %.0f mm, korjauksia %d, kierto %d/24, kyynär %s, paikka %s, kallistus %.2f" % [t[1], t[2], t[3], t[4], t[5], t[6]])
	var t: Array = tulos[0]
	g.ote_kulma = t[3] * TAU / 24.0
	g.ote_kyynar = t[4]
	g.alhaalla = [t[5], Vector3(t[6], 0, 0)]
	g._otteet.clear()
