extends Node3D
## Santun työliikkeet studiossa (scripts/santtu_tyo.gd, V-929): jokainen työkalu käsissä usean vaiheen kuvina ja lähikuvina, vartalon läpimenot
## (Asento.solids) ja käsien etäisyys työkalun varresta. Ajo: aja.sh tscn tools/testit/santtu_tyo_kuvat.tscn [-- --vain=kirves,saha]
## Pelkkä käsien mittaus koko liikkeen matkalta ilman kuvia (muutama sekunti): aja.sh --headless tscn ... -- --mitta

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Tyo := preload("res://scripts/santtu_tyo.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Puupinta := preload("res://scripts/puupinta.gd")
const ViliMopo := preload("res://scripts/vili.gd")
const VilinPannu := preload("res://scripts/rikos/vilin_pannu.gd")
const Keittaja := preload("res://scripts/korpikeittaja.gd")

## laji -> [animaatio, vaiheet]
const LAJIT := {"kirves": ["Idle", [0.0, 0.05, 0.16, 0.30, 0.50, 0.72, 0.90, 0.96]], "saha": ["Idle", [0.0, 0.25, 0.5]], "talikko": ["Idle", [0.0, 0.2, 0.36, 0.56, 0.8]], "mela": ["Idle", [0.0, 0.25, 0.5, 0.75]],
	"vasara": ["Fixing_Kneeling", [0.0, 0.3, 0.7, 0.92]], "jakoavain": ["Fixing_Kneeling", [0.0, 0.25, 0.5]], "maila": ["Idle", [0.0, 0.25, 0.5]],
	"tikat": ["Idle", [0.0, 0.1, 0.4, 0.7, 0.93]], "onki": ["Sitting_Idle", [0.05, 0.5]], "kiikari": ["Idle", [0.0]], "kiulu": ["Idle", [0.0]], "halot": ["Idle", [0.0]]}

var _cam: Camera3D
var _ulos := "user://santtu_tyo"
var vikoja := 0
var _mitta := false
var _t := 0.0  # työn aika (s): etenee joka ruudulla, jotta häivytykset ehtivät loppuun
const MITTA_ASKEL := 0.02


func _ready() -> void:
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif a == "--mitta":
			_mitta = true
		elif not a.begins_with("--"):
			_ulos = a
	DirAccess.make_dir_recursive_absolute(_ulos)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.96)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 36.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.current = true
	for laji: String in LAJIT:
		if vain.is_empty() or laji in vain:
			await _laji(laji)
	print("TESTI %s santtu_tyo: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)


func _laji(laji: String) -> void:
	var c := Looks.make(self, ViliMopo.LOOK_VILI if laji == "mela" else Mokki.SANTTU_LOOK)  # mäskiä hämmentää Vili
	c.play(LAJIT[laji][0], 0.0)
	if LAJIT[laji][0] == "Fixing_Kneeling":
		c.anim.seek(1.3, true)  # polvillaan asti
	for i in 4:
		await get_tree().process_frame
	var puitteet := _puitteet(laji)
	if laji == "onki":
		preload("res://scripts/pose.gd").seat(c, Vector3(0, 0, -1), Vector3(0, 0, -0.1))
		preload("res://scripts/pose.gd").feet_to_floor(c, -0.4, Vector3(0, 0, -1))
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var kohde := Vector3.INF
	if laji == "onki":
		kohde = c.transform.affine_inverse() * Vector3(0.1, -0.55, -3.3)
	if laji == "mela":  # sama etäisyys kuin pannulla (rikos/vilin_pannu.gd _hammenna)
		var v: Vector3 = Keittaja.TYNNYRI - VilinPannu.PAIKKA
		kohde = Vector3(0, preload("res://scripts/pontikkavehkeet.gd").MASKI_Y, -Vector2(v.x, v.z).length())
	var tyo: RefCounted = Tyo.tee(c, laji, kohde)
	print("TYO %s: aloitus %.0f ms" % [laji, (Time.get_ticks_usec() - t0) / 1000.0])
	_t = 3.0
	for i in 8:  # sormien sovitukset yksi ruutua kohden
		_t += 0.08
		tyo.paivita(LAJIT[laji][1][0], _t)
		await get_tree().process_frame
	if _mitta and LAJIT[laji][1].size() > 1:
		await _mittaa(laji, tyo)
	for u: float in ([] if _mitta else LAJIT[laji][1]):
		for i in 4:
			_t += 0.08
			tyo.paivita(u, _t)
			await get_tree().process_frame
		var koti: Node = tyo.esine.get_parent()
		for n: Node3D in [tyo.esine, tyo.lisa]:
			if n != null and n.visible and laji != "onki":
				n.reparent(self)  # Asento.solids ohittaa hahmon omat lapset
		var lapi: int = Asento.solids(c, self)
		for n: Node3D in [tyo.esine, tyo.lisa]:
			if n != null and n.get_parent() == self:
				n.reparent(koti)
		var d_l: float = tyo.irti("_l")
		var d_r: float = tyo.irti("_r")
		var ok := lapi == 0 and maxf(d_l, d_r) < 0.025
		if not ok:
			vikoja += 1
		print("TYO %s vaihe %.2f: läpimenoja %d, vasen käsi %.3f m ja oikea %.3f m varresta%s" % [laji, u, lapi, d_l, d_r, "" if ok else " TESTI VIKA"])
		var kesk := Vector3(0, 0.95, -0.35)
		var d := 3.6
		if laji in ["vasara", "jakoavain"]:
			kesk = Vector3(0, 0.55, -0.25)
			d = 2.6
		elif laji == "onki":
			kesk = Vector3(0, 0.25, -1.4)
			d = 6.0
		await _kuva("%s_%02d_a" % [laji, roundi(u * 100)], kesk + Vector3(-0.72, 0.22, -0.66).normalized() * d, kesk)
		await _kuva("%s_%02d_b" % [laji, roundi(u * 100)], kesk + Vector3(0.95, 0.12, -0.3).normalized() * d, kesk)
		for lr: String in ["_l", "_r"]:
			var k: Vector3 = c.transform * c.bone_position("middle_01" + lr)
			var s := -1.0 if lr == "_l" else 1.0
			await _kuva("%s_%02d_kasi%s" % [laji, roundi(u * 100), lr], k + Vector3(0.45 * s, 0.35, -0.75).normalized() * 0.62, k)
	tyo.lopeta()
	puitteet.free()
	c.free()
	await get_tree().process_frame


## Kädet varressa koko liikkeen ajan: suurin etäisyys ja vaihe käsittäin.
func _mittaa(laji: String, tyo: RefCounted) -> void:
	var rivit := {"_l": "", "_r": ""}
	var pahin := {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	for k in roundi(1.0 / MITTA_ASKEL):
		var u := k * MITTA_ASKEL
		for i in 2:
			_t += 0.08
			tyo.paivita(u, _t)
			await get_tree().process_frame
		for lr: String in ["_l", "_r"]:
			var d: float = tyo.irti(lr)
			rivit[lr] += "%d " % roundi(d * 100.0) if d >= 0.0 else "- "
			if d > pahin[lr][0]:
				pahin[lr] = [d, u]
	for lr: String in ["_l", "_r"]:
		var ok: bool = pahin[lr][0] < 0.03
		if not ok:
			vikoja += 1
		print("MITTA %s käsi%s: enintään %.3f m varresta (vaihe %.2f)%s | cm: %s" % [laji, lr, pahin[lr][0], pahin[lr][1], "" if ok else " TESTI VIKA", rivit[lr]])


## Työn kohde yksinkertaisena: pölkky, tukki pukilla, kompostin laita, laituri, pultti.
func _puitteet(laji: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var puu := Color(0.5, 0.38, 0.25)
	if laji != "onki":
		B.mesh(n, B.boxm(Vector3(5, 0.1, 5)), Vector3(0, -0.05, 0), Color(0.55, 0.53, 0.48))
	var k: Vector3 = Tyo.KOHTEET.get(laji, Vector3.ZERO)
	match laji:
		"kirves":
			B.mesh(n, B.cyl(0.3, 0.34, 0.5, 24), Vector3(k.x, 0.26, k.z), puu).material_override = Puupinta.manty(0.3)
		"saha":
			var t := B.mesh(n, B.cyl(0.135, 0.135, 1.6, 20), Vector3(-0.4, k.y - 0.135, k.z), puu)
			t.material_override = Puupinta.koivu(0.135, 3)
			t.rotation.z = PI / 2.0
		"talikko":
			for r in 4:
				B.mesh(n, B.boxm(Vector3(1.45, 0.16, 0.04)), Vector3(0, 0.1 + r * 0.2, -0.55), puu)
			B.mesh(n, B.boxm(Vector3(1.36, 0.6, 1.36)), Vector3(0, 0.3, -1.25), Color(0.18, 0.14, 0.09))
		"jakoavain":
			B.mesh(n, B.cyl(0.0095, 0.0095, 0.05, 6), k - Vector3(0, 0, 0.01), Color(0.5, 0.5, 0.52), Vector3(90, 0, 0))
		"onki":
			B.mesh(n, B.boxm(Vector3(1.6, 0.08, 3)), Vector3(0, -0.04, 1.3), puu)
			B.mesh(n, B.boxm(Vector3(8, 0.01, 6)), Vector3(0, -0.56, -3.2), Color(0.2, 0.3, 0.36))
	return n


func _kuva(nimi: String, mista: Vector3, kohti: Vector3) -> void:
	_cam.look_at_from_position(mista, kohti)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_ulos.path_join(nimi + ".png"))
