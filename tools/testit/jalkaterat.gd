extends Node3D
## Paljaat jalkaterät ja sukat (MPFB). Varpaankynnet (varpaankynnet.gd, V-562): kymmenen kynttä jokaisella rungolla ja
## kynsien alat; lähikuvat lakatuista (Sinikka, Minttu) ja luonnonkynsistä (mies ja nainen paljain jaloin). Sukat (sukka.gd,
## V-232): mikään jalkaterän piste ei ole sukan ulkopuolella, kuvat ylhäältä, edestä, sivulta ja varpaillaan.
## Ajo: tools/testit/aja.sh tscn tools/testit/jalkaterat.tscn [kansio] [--vain=sinikka,sukat]

const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
## Kynsien alat (mm²) isovarpaasta pikkuvarpaaseen: karkeat rajat, jotta väärä tai puuttuva leikkaus näkyy.
const ALA := [[70.0, 260.0], [15.0, 90.0], [10.0, 70.0], [10.0, 70.0], [8.0, 60.0]]

var _out := "user://jalkaterat"
var _cam: Camera3D
var _vikoja := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.02
	add_child(_cam)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var aur := DirectionalLight3D.new()
	aur.rotation_degrees = Vector3(-52, 28, 0)
	aur.shadow_enabled = true
	add_child(aur)
	_aja.call_deferred()


func _vika(s: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + s)


func _aja() -> void:
	var vain := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
	var paljas_m := {"shirt": Color(0.3, 0.4, 0.5), "pants": Color(0.2, 0.2, 0.3), "mpfb_pants": "short", "shoe": "paljas", "hair": "Hair_Buzzed", "height": 1.8}
	var paljas_n := {"model": "female", "shirt": Color(0.6, 0.3, 0.3), "pants": Color(0.2, 0.2, 0.3), "mpfb_pants": "short", "shoe": "paljas", "hair": "Hair_Buns", "height": 1.68}
	var sukat_m := (load("res://scripts/tuppi_game.gd") as GDScript).rasy_look(Looks.player("farkut"), 1) as Dictionary
	var sukat_n := paljas_n.merged({"sukat": Color(0.9, 0.9, 0.88), "sukka_raidat": Color(0.75, 0.1, 0.1)})
	for x: Array in [["sinikka", Looks.SINIKKA], ["sinikka_bikini", Looks.sinikka_bikini()], ["minttu", Looks.MINTTU], ["mies", paljas_m], ["nainen", paljas_n],
			["sukat", sukat_n], ["sukat_mies", sukat_m]]:
		if not vain.is_empty() and not vain.has(x[0]):
			continue
		var c := Looks.make(self, x[1])
		c.play("Idle", 0.0)
		for i in 6:
			await get_tree().process_frame
		if (x[1] as Dictionary).has("sukat"):
			_mittaa_sukka(x[0], c)
		else:
			_mittaa(x[0], c)
		var k := Vector3.ZERO
		var sk: Skeleton3D = c.skeleton
		for b in ["ball_l", "ball_r"]:
			k += sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin * 0.5
		var eteen: Vector3 = -c.global_basis.z.normalized()  # hahmon etu on -Z
		for kulma: Array in [["ylta", Vector3(0, 0.62, 0) + eteen * 0.55], ["edesta", Vector3(0.12, 0.3, 0) + eteen * 0.8],
				["sivu", Vector3(0.95, 0.2, 0.05)]]:
			_cam.fov = 40.0
			_cam.look_at_from_position(k + kulma[1], k + eteen * 0.04, Vector3.UP)
			await Ruutu.kuva(self, "%s/%s_%s.png" % [_out, x[0], kulma[0]])
		# Isovarvas läheltä: reunan terävyys ja asettuminen kynsivalliin.
		var j: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("ball_l")).origin
		_cam.fov = 24.0
		_cam.look_at_from_position(j + Vector3(0, 0.26, 0) + eteen * 0.2, j + eteen * 0.055, Vector3.UP)
		await Ruutu.kuva(self, "%s/%s_lahi.png" % [_out, x[0]])
		if (x[1] as Dictionary).has("sukat"):  # sukan taipuminen päkiästä
			c.play("Walk", 0.0)
			for i in 14:
				await get_tree().process_frame
			_cam.look_at_from_position(k + Vector3(1.1, 0.25, 0.1), k + Vector3(0, 0.05, 0), Vector3.UP)
			await Ruutu.kuva(self, "%s/%s_kavely.png" % [_out, x[0]])
		c.queue_free()
		await get_tree().process_frame
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


func _mittaa(nimi: String, c: Node3D) -> void:
	var feet: MeshInstance3D = c.skeleton.get_node_or_null("Feet")
	if feet == null:
		_vika("%s: jalkaterää ei ole" % nimi)
		return
	var mi: MeshInstance3D = feet.get_node_or_null("Varpaankynnet")
	if mi == null or mi.mesh == null:
		_vika("%s: kynsiä ei ole" % nimi)
		return
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# Kynnet erikseen: kolmioiden keskipisteet ryhmiin (alle 4 mm:n ketju ja sama jalka).
	var ryhmat: Array = []
	for t in range(0, ix.size(), 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		var k := (p + q + r) / 3.0
		var ala := (q - p).cross(r - p).length() * 0.5e6 * pow(mi.global_basis.get_scale().x, 2.0)
		var omat: Array = ryhmat.filter(func(g: Array) -> bool: return (g[0] as Array).any(func(e: Vector3) -> bool: return e.distance_to(k) < 0.004))
		var uusi: Array = [[k], ala]
		for g: Array in omat:
			(uusi[0] as Array).append_array(g[0])
			uusi[1] += g[1]
			ryhmat.erase(g)
		ryhmat.append(uusi)
	for puoli: float in [1.0, -1.0]:
		var omat: Array = ryhmat.filter(func(g: Array) -> bool: return (g[0][0] as Vector3).x * puoli > 0.0)
		omat.sort_custom(func(g: Array, h: Array) -> bool: return absf(g[0][0].x) < absf(h[0][0].x))
		var alat: Array = omat.map(func(g: Array) -> int: return roundi(g[1]))
		print("KYNNET %s %s: %d kynttä, alat mm² %s, %d kolmiota" % [nimi, "vasen" if puoli > 0.0 else "oikea", omat.size(), alat, ix.size() / 3])
		if omat.size() != 5:
			_vika("%s: kynsiä %d, pitäisi olla 5" % [nimi, omat.size()])
			continue
		for i in 5:
			if omat[i][1] < ALA[i][0] or omat[i][1] > ALA[i][1]:
				_vika("%s: kynnen %d ala %.0f mm²" % [nimi, i + 1, omat[i][1]])


## Sukan kärki peittää varpaat: jokainen paljaan jalkaterän varvaspiste on kärkipussin poikkileikkauksen sisällä.
func _mittaa_sukka(nimi: String, c: Node3D) -> void:
	var feet: MeshInstance3D = c.skeleton.get_node_or_null("Feet")
	var paljas: ArrayMesh = (load("res://scripts/mpfb_rig.gd") as GDScript).extras(c._mpfb_kind)["Feet"][0]
	if feet == null or feet.mesh == paljas or not feet.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
		_vika("%s: sukkaa ei ole" % nimi)
		return
	var iho: PackedVector3Array = paljas.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var a := feet.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var zp := -INF
	for p in iho:
		zp = maxf(zp, p.z)
	var ulkona := 0
	for puoli: float in [1.0, -1.0]:
		for z in range(1, 12):
			var taso := zp - z * 0.005
			var sukka := PackedVector2Array()
			for p in v:
				if p.x * puoli > 0.0 and p.z > taso - 0.006:
					sukka.append(Vector2(p.x, p.y))
			var verho := Geometry2D.convex_hull(sukka)
			for p in iho:
				if p.x * puoli > 0.0 and absf(p.z - taso) < 0.002 and not Geometry2D.is_point_in_polygon(Vector2(p.x, p.y), verho):
					var d := INF
					for i in verho.size() - 1:
						d = minf(d, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.y), verho[i], verho[i + 1]).distance_to(Vector2(p.x, p.y)))
					if d > 0.0003:
						ulkona += 1
						print("SUKKA %s: varvas ulkona %.1f mm, z kärjestä %.0f mm, y %.0f mm, x %.0f mm" % [nimi, d * 1000.0, (zp - p.z) * 1000.0, p.y * 1000.0, p.x * 1000.0])
	print("SUKKA %s: %d pistettä, %d kolmiota, varpaiden pisteitä ulkona %d" % [nimi, v.size(), a[Mesh.ARRAY_INDEX].size() / 3, ulkona])
	if ulkona > 0:
		_vika("%s: varpaan pisteitä sukan ulkopuolella %d" % [nimi, ulkona])
