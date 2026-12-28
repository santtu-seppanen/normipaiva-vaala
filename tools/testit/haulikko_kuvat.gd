extends Node3D
## Metsästyshaulikko pelaajan käsissä (scripts/hunt_game.gd ja omat_tyokalut.gd) ilman mökin maailmaa: lepo, tähtäys, laukaus, katse
## ylös ja alas sekä latauksen vaiheet. Tarkistaa, että kädet pysyvät otteessa ja ettei nivelrajausta tarvita.
## Ajo: tools/testit/aja.sh tscn tools/testit/haulikko_kuvat.tscn [--hae] (--hae = otteiden kierto ja kyynärpää pelin vakioihin)

const B := preload("res://scripts/build.gd")
const HuntGame := preload("res://scripts/hunt_game.gd")
const Omat := preload("res://scripts/omat_tyokalut.gd")

# nimi -> [zoom, nyökkäys, latauksen aika (0 = ei lataa), rekyyli]
const TILAT := {
	"1_lepo": [0.0, -0.05, 0.0, 0.0], "2_tahtays": [1.0, -0.05, 0.0, 0.0], "3_laukaus": [0.0, -0.05, 0.0, 1.0], "4_ylos": [0.0, 0.85, 0.0, 0.0], "5_alas": [0.0, -0.55, 0.0, 0.0],
	"6_lataus_030": [0.0, -0.05, 0.30, 0.0], "6_lataus_046": [0.0, -0.05, 0.46, 0.0], "6_lataus_060": [0.0, -0.05, 0.60, 0.0], "6_lataus_090": [0.0, -0.05, 0.90, 0.0],
	"6_lataus_102": [0.0, -0.05, 1.02, 0.0], "6_lataus_113": [0.0, -0.05, 1.13, 0.0], "6_lataus_120": [0.0, -0.05, 1.20, 0.0], "6_lataus_134": [0.0, -0.05, 1.34, 0.0], "6_lataus_150": [0.0, -0.05, 1.50, 0.0],
}

var vikoja := 0
var out := "user://haulikko_kuvat"
var g: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.60, 0.72, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.88, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 60, 0)
	sun.shadow_enabled = true
	add_child(sun)
	g = HuntGame.new()
	add_child(g)
	B.mesh(self, B.boxm(Vector3(200, 0.1, 200)), g._eye - Vector3(0, 2.4, 0), Color(0.30, 0.38, 0.18))
	for i in 5:
		await get_tree().process_frame
	g.set_process(false)
	g._layer.visible = false
	if "--hae" in OS.get_cmdline_user_args():
		_hae()
		get_tree().quit()
		return
	for nimi: String in TILAT:
		await _tila(nimi, TILAT[nimi])
	print("HAULIKKO vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _aseta(o: Array) -> void:
	g._t = 0.0
	g._shake = 0.0
	g._zoom = o[0]
	g._pitch = o[1]
	g._recoil = o[3]
	g._heitetty = true
	g._reload_t = HuntGame.RELOAD - float(o[2]) if float(o[2]) > 0.0 else 0.0
	g._update_camera(0.0)


func _tila(nimi: String, o: Array) -> void:
	_aseta(o)
	for i in 4:
		await get_tree().process_frame
	g._omat.hahmo.refresh_pose()
	for lr: String in ["_l", "_r"]:
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr])
		var ok := v < 0.02
		vikoja += 0 if ok else 1
		print("%s%s %s: käsi %.1f mm otteesta, nivelkorjauksia %d" % ["" if ok else "TESTI VIKA haulikko: ", nimi, lr, v * 1000.0, g._omat.hahmo.nivel_korjaukset])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Otteen kierto ja kyynärpää niin, että ranne pysyy rajoissa kaikissa tiloissa.
func _hae() -> void:
	var a := {"kahva": [], "etu": [], "patr": []}
	for nimi: String in TILAT:
		_aseta(TILAT[nimi])
		var t: float = TILAT[nimi][2]
		var tk: Dictionary = g._omat._tyokalut
		(a.kahva as Array).append(tk["_r"][1])
		if t >= 0.75 and t < 1.22:
			(a.patr as Array).append(tk["_l"][1])
		elif t < 0.55 or t > 1.3:
			(a.etu as Array).append(tk["_l"][1])
	for h: Array in [["OTE_KAHVA", "_r", Omat.TUKKI_R, a.kahva], ["OTE_ETU", "_l", Omat.ETU_R, a.etu]]:
		var t: Array = g._omat.hae(h[1], h[2], Vector3.ZERO, h[3], 0.1)
		print("HAKU %s: hinta %.3f  [%.3f, Vector3%s]" % [h[0], t[0], t[1], t[2]])
	# Patruunat: ranteen on oltava aseen vasemmalla puolella, muuten käsivarsi kulkisi tukin läpi. hae() ei tunne asetta, joten
	# jokainen kierto haetaan erikseen ja tulostetaan ranteen sivu kameran kehyksessä (x < 0 = vasemmalla).
	var parhaat := []
	for i in 24:
		var kierto := i * TAU / 24.0
		for ky: Vector3 in [Vector3(0.3, -1, 0.1), Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(1, 0.6, 0.1), Vector3(0.6, -0.3, 0.8)]:
			var o: Dictionary = g._omat.ote("_l", HuntGame.PATRUUNAT_R, Vector3.ZERO, kierto, ky)
			var hinta := 0.0
			var sivu := -INF
			for x: Transform3D in a.patr:
				g._omat.paivita(0.1, {"_l": [o, x]})
				g._omat.hahmo.refresh_pose()
				var sk: Skeleton3D = g._omat.hahmo.skeleton
				var nyt: Transform3D = g._omat.hahmo.transform * g._omat.hahmo.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_l"))
				var ero: Vector3 = g._cam.transform.basis.inverse() * (nyt.origin - x.origin)
				sivu = maxf(sivu, ero.x)
				hinta += g._omat.virhe("_l", [o, x]) * 10.0 + nyt.basis.orthonormalized().get_rotation_quaternion().angle_to((x * (o.kasi as Transform3D)).basis.orthonormalized().get_rotation_quaternion())
			parhaat.append([hinta + maxf(sivu + 0.03, 0.0) * 40.0, hinta, sivu, kierto, ky])
	parhaat.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for p: Array in parhaat.slice(0, 5):
		print("HAKU OTE_PATRUUNAT: hinta %.3f, ranne %.0f mm sivulla  [%.3f, Vector3%s]" % [p[1], float(p[2]) * 1000.0, p[3], p[4]])
