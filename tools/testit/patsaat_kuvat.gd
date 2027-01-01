extends Node3D
## Patsaat läheltä ilman pelimaailmaa: Vaalan Laskumies (vaala_patsaat.gd) ja Kajaanin patsaat ja muistomerkit jalustoineen
## (kajaani_patsaat.gd, sama kokoonpano kuin kaupungissa). Laskumiehelle myös läpimenotarkistus (Asento.solids) ja otteen rako melan varteen.
## Ajo: tools/testit/aja.sh tscn tools/testit/patsaat_kuvat.tscn [kansio] [--patsas=laskumies|kajaani|<Kajaanin patsaan nimi, esim. brahe>]

const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Patsaat := preload("res://scripts/vaala_patsaat.gd")
const KajaaniPatsaat := preload("res://scripts/kajaani_patsaat.gd")

## Kajaanin patsaat: [nimi, rakentaja, katselukorkeus, korkeus, lähikuvan kohde, lähikuvan matka].
var kajaani := [["brahe", KajaaniPatsaat.brahe, 4.3, Vector3(0, 3.5, 0), 2.6], ["leino", KajaaniPatsaat.leino, 3.7, Vector3(0, 3.1, 0), 2.2],
	["lonnrot", KajaaniPatsaat.lonnrot, 2.4, Vector3(0, 1.25, 0), 2.9], ["suuriaika", KajaaniPatsaat.suuriaika, 8.0, Vector3(0, 0.3, 1.1), 2.0],
	["vapaus", KajaaniPatsaat.vapaus, 2.6, Vector3(0, 1.5, 0.3), 2.4], ["hyvasti", KajaaniPatsaat.hyvasti, 3.7, Vector3(0, 2.7, 0), 2.9],
	["lippu", KajaaniPatsaat.lippu, 2.6, Vector3(0, 1.3, 0), 3.0], ["jaakarit", KajaaniPatsaat.jaakarit, 5.0, Vector3(0, 3.9, 0), 3.6],
	["saattue", KajaaniPatsaat.saattue, 3.3, Vector3(0.3, 2.6, 0), 2.6], ["hiljaiset", KajaaniPatsaat.hiljaiset, 2.6, Vector3(0, 1.8, 0), 2.6],
	["unkari", KajaaniPatsaat.unkari, 10.0, Vector3(0, 5.6, 0), 4.5], ["evakko", KajaaniPatsaat.evakko, 1.3, Vector3(0, 0.6, 0.4), 1.5],
	["sparre", KajaaniPatsaat.sparre, 1.1, Vector3(0.06, 0.66, 0.2), 1.0], ["kekkonen", func(b: Node3D) -> void: _seinalle(b), 2.4, Vector3(0, 1.7, 0), 1.3]]

var cam: Camera3D
var out := "user://patsaat_kuvat"


## Vaalan kehyksen korvike: tasainen maa eikä puita.
class Alusta extends Node3D:
	func h(_x: float, _z: float) -> float:
		return 0.0

	func clear_trees_poly(_poly: PackedVector2Array) -> void:
		pass


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--patsas="):
			vain = a.trim_prefix("--patsas=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.66, 0.72, 0.78)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var aur := DirectionalLight3D.new()
	aur.rotation_degrees = Vector3(-48, 35, 0)
	aur.shadow_enabled = true
	add_child(aur)
	var tay := DirectionalLight3D.new()  # täytevalo etuvasemmalta: varjon puoli näkyy
	tay.rotation_degrees = Vector3(-12, -60, 0)
	tay.light_energy = 0.55
	add_child(tay)
	if vain != "laskumies":  # kajaani: valo ja sävytys kuin pelissä (main.gd _setup_environment)
		we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
		aur.light_energy = 1.35
		tay.light_energy = 0.15
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var vikoja := 0
	if vain in ["", "laskumies"]:
		vikoja += await _laskumies()
	if vain != "laskumies":
		await _kajaani("" if vain == "kajaani" else vain)
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _laskumies() -> int:
	var v := Alusta.new()
	add_child(v)
	Patsaat.laskumies(v)
	var root: Node3D = v.get_node("Laskumies")
	v.position = -root.position
	var boat: Node3D = root.get_node("Koskivene")
	var fig: Node3D = null
	for c in boat.get_children():
		if c.has_method("bone_position"):
			fig = c
	for i in 12:
		await get_tree().process_frame
	var lapi: int = Asento.solids(fig, self, 1.5)
	print("PATSAS laskumies: läpimenoja %d" % lapi)
	if lapi > 0:
		print("TESTI VIKA Laskumies menee kappaleiden läpi (%d)" % lapi)
	_ote_raot(fig, boat)
	var bt := boat.global_transform
	var k: Vector3 = bt * Vector3(0, 0.75, -0.1)
	for o: Array in [["edesta", Vector3(0, 0.25, 1), 2.6, 40.0], ["vasen", Vector3(1, 0.3, 0.1), 2.6, 40.0], ["oikea", Vector3(-1, 0.3, 0.1), 2.6, 40.0],
			["takaa", Vector3(0.2, 0.4, -1), 3.6, 40.0], ["ylhaalta", Vector3(0, 1, 0.05), 3.4, 45.0]]:
		await _kuva("laskumies_" + o[0], k, bt.basis * (o[1] as Vector3), o[2], o[3])
	await _kuva("laskumies_esikuva", bt * Vector3(0.3, 0.4, -0.3), bt.basis * Vector3(0.75, 0.14, 0.7), 6.2, 40.0)  # Laskumies_1_AB.JPG:n suunta
	for o: Array in [["kadet_edesta", Vector3(0.1, 0.35, 1)], ["kadet_ylhaalta", Vector3(0, 1, 0.3)], ["kadet_alta", Vector3(0.7, -0.05, 0.7)], ["kadet_pohjasta", Vector3(0.25, -0.75, 0.8)]]:
		await _kuva("laskumies_" + o[0], bt * Vector3(0.08, 0.72, 0.22), bt.basis * (o[1] as Vector3), 0.9, 40.0)
	await _kuva("laskumies_paa", fig.to_global(fig.bone_position("Head")) + Vector3(0, 0.08, 0), bt.basis * Vector3(0.6, 0.1, 1), 0.9, 36.0)
	await _kuva("laskumies_jalat", bt * Vector3(0, 0.15, 0.3), bt.basis * Vector3(0.8, 0.5, 1), 1.3, 40.0)
	v.queue_free()
	await get_tree().process_frame
	return lapi


## Kummankin käden kämmenen ja sormien pinnan rako melan varren pintaan (mm): kaikkien pitää olla lähellä nollaa.
func _ote_raot(fig: Node3D, boat: Node3D) -> void:
	for lr: String in ["_l", "_r"]:
		var rivi := ""
		for osa: String in ["hand", "index", "middle", "ring", "pinky", "thumb"]:
			var luut: Array = [osa + lr] if osa == "hand" else [osa + "_01" + lr, osa + "_02" + lr, osa + "_03" + lr]
			var pienin := INF
			for q in Pose.limb_points(fig, boat, luut):
				var c := Geometry3D.get_closest_point_to_segment(q, Patsaat.MELA_PAA, Patsaat.MELA_LAPA)
				pienin = minf(pienin, q.distance_to(c) - Patsaat.MELA_R)
			rivi += "  %s %.1f" % [osa, pienin * 1000.0]
		print("OTE laskumies%s (mm):%s" % [lr, rivi])


func _seinalle(b: Node3D) -> void:
	var p := Node3D.new()
	p.position = Vector3(0, 1.7, 0)
	b.add_child(p)
	KajaaniPatsaat.kekkonen(p, true)


func _kajaani(vain: String) -> void:
	var maa := MeshInstance3D.new()
	maa.mesh = BoxMesh.new()
	(maa.mesh as BoxMesh).size = Vector3(60, 0.1, 60)
	maa.position.y = -0.05
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.3, 0.4, 0.2)
	maa.material_override = mm
	add_child(maa)
	for o: Array in kajaani:
		if vain != "" and vain != o[0]:
			continue
		var b := StaticBody3D.new()
		add_child(b)
		(o[1] as Callable).call(b)
		for i in 3:
			await get_tree().process_frame
		var h: float = o[2]
		var kork := maxf(h, 2.4)
		await _kuva("kajaani_%s_edesta" % o[0], Vector3(0, h * 0.5, 0), Vector3(0.0, 0.12, 1), kork * 1.55 + 1.2, 45.0)
		await _kuva("kajaani_%s_viisto" % o[0], Vector3(0, h * 0.48, 0), Vector3(0.75, 0.3, 1), kork * 1.7 + 1.6, 45.0)
		await _kuva("kajaani_%s_lahi" % o[0], o[3], Vector3(0.3, 0.12, 1), o[4], 42.0)
		b.free()


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	var s := suunta.normalized()
	cam.look_at_from_position(kohde + s * matka, kohde, Vector3.UP if absf(s.y) < 0.95 else Vector3(0, 0, -1))
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))
