extends Node3D
## Kajaanin kujien ja Seurahuoneen julkisivun nopea testi (scripts/kajaani_kujat.gd) ilman muuta kaupunkia: kuvat, kävely kummankin
## kujan läpi molempiin suuntiin (kapseli, oikea maasto ja törmäykset) ja terassin istujien läpimenot.
## aja.sh tscn tools/testit/kajaanin_kujat.tscn
## Talot puuttuvat kuvista: kujat taloineen tools/testit/kajaani_kuvat.tscn --vrt.

const Kajaani := preload("res://scripts/kajaani.gd")
const Kujat := preload("res://scripts/kajaani_kujat.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var kaj: Node3D
var _crowd: Array[Node3D] = []
var _bld_info := {}
var _tree_clear_spots: Array = []
var viat := 0


func h(x: float, z: float) -> float:
	return kaj.h(x, z)


func _poly_surface(st: SurfaceTool, poly: PackedVector2Array, lift: float) -> void:
	kaj._poly_surface(st, poly, lift)


func _surf_mat(laji: String) -> Material:
	return kaj._surf_mat(laji)


func _vika(t: String) -> void:
	viat += 1
	print("TESTI VIKA ", t)


func _ready() -> void:
	var ulos := "user://kajaanin_kujat"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		ulos = args[0]
	DirAccess.make_dir_recursive_absolute(ulos)
	kaj = Kajaani.new()  # vain aineisto ja maasto: ei puuhun, joten kaupunkia ei rakenneta
	_bld_info[37901713] = {"y0": h(-321.0, -643.0) + 0.1, "storey": 3.6, "top": 156.2}
	Kujat.rakenna(self)
	_maa()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 20, 0)
	sun.shadow_enabled = true
	add_child(sun)
	for i in 6:
		await get_tree().physics_frame
	viat += await kavelyt(self, self)
	for i in 6:
		await get_tree().process_frame
	for c in _crowd:
		var n := Asento.solids(c, self, 1.5)
		print("KUJAT istuja %s paikassa %s: läpimenoja %d" % [c.name, c.global_position, n])
		if n > 0:
			_vika("istuja %s menee kappaleen läpi" % c.name)
	if DisplayServer.get_name() != "headless":
		await _kuvat(ulos)
	kaj.free()
	print("KUJAT viat=%d" % viat)
	get_tree().quit()


## Maasto 1 m ruuduin törmäyksineen kujien ympärillä.
func _maa() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-730, -595):
		for x in range(-450, -285):
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(Vector3(x + q.x, h(x + q.x, z + q.y), z + q.y))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = kaj._surf_mat("asphalt")
	add_child(mi)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	b.add_child(cs)
	add_child(b)


## Kapseli kävelee reitin pisteestä toiseen (kehyksen u, n); vika, jos ei pääse perille ajassa. Myös kajaani_kuvat.gd --kujat koko
## kaupungissa (k = kaupunki, h()). Palauttaa vikojen määrän.
static func kavelyt(juuri: Node3D, k: Node3D) -> int:
	var luoti := [Vector2(18.6, -4.0), Vector2(18.6, 13.0), Vector2(17.9, 28.0), Vector2(17.9, 58.0)]
	var city := [Vector2(17.5, -4.0), Vector2(17.5, 22.0), Vector2(17.5, 27.0), Vector2(17.5, 73.0)]
	var clubiin := [Vector2(17.5, -4.0), Vector2(22.4, 14.0), Vector2(22.9, 22.0)]
	var terassille := [Vector2(17.5, 22.0), Vector2(17.5, 32.5), Vector2(22.8, 32.5), Vector2(22.8, 29.5)]
	var n := 0
	RenderingServer.render_loop_enabled = false  # kävely ei tarvitse kuvaa (ohjelmistopiirto veisi minuutteja)
	for r: Array in [["Luotikuja", Kujat.K6, luoti], ["City-käytävä", Kujat.K11, city], ["Club 96:n ovelle", Kujat.K11, clubiin], ["ylemmälle terassille", Kujat.K11, terassille]]:
		for suunta in 2:
			var reitti: Array = r[2].duplicate()
			if suunta == 1:
				reitti.reverse()
			n += await _kavele(juuri, k, r[0] + (" takaisin" if suunta == 1 else ""), r[1], reitti)
	RenderingServer.render_loop_enabled = true
	return n


static func _kavele(juuri: Node3D, k: Node3D, nimi: String, kehys: Array, reitti: Array) -> int:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.3
	kap.height = 1.75
	cs.shape = kap
	cs.position.y = 0.875
	b.add_child(cs)
	b.floor_snap_length = 0.3
	b.collision_mask = 1 | Terrain.COLLISION_LAYER
	juuri.add_child(b)
	var p := Kujat.piste(kehys, reitti[0].x, reitti[0].y)
	b.global_position = Vector3(p.x, k.h(p.x, p.y) + 0.6, p.y)
	var ylin := -INF
	var tikki := 1.0 / Engine.physics_ticks_per_second
	for i in range(1, reitti.size()):
		var q := Kujat.piste(kehys, reitti[i].x, reitti[i].y)
		var aika := 0.0
		var raja := Vector2(b.global_position.x, b.global_position.z).distance_to(q) / 3.0 + 2.0
		while Vector2(b.global_position.x, b.global_position.z).distance_to(q) > 0.25:
			await juuri.get_tree().physics_frame
			aika += tikki
			var d := q - Vector2(b.global_position.x, b.global_position.z)
			var v := d.normalized() * minf(4.0, d.length() / tikki)
			b.velocity = Vector3(v.x, b.velocity.y - 9.8 * tikki if not b.is_on_floor() else 0.0, v.y)
			b.move_and_slide()
			ylin = maxf(ylin, b.global_position.y - k.h(b.global_position.x, b.global_position.z))
			if aika > raja or b.global_position.y < k.h(b.global_position.x, b.global_position.z) - 1.0:
				print("TESTI VIKA %s: kävelijä jäi kohtaan %s matkalla pisteeseen %s" % [nimi, b.global_position, reitti[i]])
				b.queue_free()
				return 1
	print("KUJAT kävely %s perillä, korkeus lopussa %.2f, suurin korkeus maastosta %.2f" % [nimi, b.global_position.y, ylin])
	b.queue_free()
	return 0


func _kuvat(ulos: String) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for e: Array in [["kuja_silta", Kujat.K6, Vector3(17.9, 41.6, 1.7), Vector3(17.9, 14.0, 1.9), 58.0],
			["kuja_istujat", Kujat.K6, Vector3(18.3, 34.0, 1.5), Vector3(15.7, 36.7, 0.75), 60.0],
			["kuja_istuja2", Kujat.K6, Vector3(18.0, 33.0, 1.5), Vector3(20.1, 35.4, 0.8), 55.0],
			["kuja_paaty", Kujat.K6, Vector3(18.0, 27.0, 1.6), Vector3(18.2, 13.5, 2.6), 65.0],
			["kuja_tuoli", Kujat.K6, Vector3(17.9, 24.6, 1.35), Vector3(15.9, 25.4, 0.5), 50.0],
			["city_pilarit", Kujat.K11, Vector3(17.5, 7.0, 1.6), Vector3(17.5, 30.0, 1.9), 66.0],
			["city_club", Kujat.K11, Vector3(16.0, 12.5, 1.6), Vector3(22.5, 21.5, 2.3), 72.0],
			["city_taulu", Kujat.K11, Vector3(18.6, 16.6, 1.6), Vector3(23.6, 16.6, 1.6), 60.0],
			["city_portaat", Kujat.K11, Vector3(13.2, 19.0, 1.6), Vector3(18.5, 24.8, 1.2), 62.0],
			["city_terassi", Kujat.K11, Vector3(17.4, 31.5, 1.6), Vector3(22.0, 26.5, 0.8), 60.0],
			["city_video", Kujat.K11, Vector3(20.0, 20.5, 1.6), Vector3(11.5, 29.0, 3.0), 62.0],
			["seura_erkkeri", Kujat.K6, Vector3(58.0, -17.0, 1.7), Vector3(55.0, 0.0, 6.5), 70.0],
			["seura_torni", Kujat.K6, Vector3(33.0, -16.0, 1.7), Vector3(44.0, 0.0, 8.5), 62.0]]:
		var a := Kujat.piste(e[1], e[2].x, e[2].y)
		var b := Kujat.piste(e[1], e[3].x, e[3].y)
		cam.fov = e[4]
		cam.look_at_from_position(Vector3(a.x, maxf(h(a.x, a.y), _pinta(a)) + e[2].z, a.y), Vector3(b.x, maxf(h(b.x, b.y), _pinta(b)) + e[3].z, b.y))
		for i in 3:
			await Ruutu.piirra(self)
		get_viewport().get_texture().get_image().save_png(ulos.path_join("%s.png" % e[0]))


## Kävelypinta pisteessä (ylempi piha on laatta maaston päällä).
func _pinta(p: Vector2) -> float:
	var y := h(p.x, p.y)
	var o := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 2.3, p.y), Vector3(p.x, y - 1.0, p.y)))
	return o.position.y if not o.is_empty() and o.normal.y > 0.8 and o.position.y < y + 1.9 else y
