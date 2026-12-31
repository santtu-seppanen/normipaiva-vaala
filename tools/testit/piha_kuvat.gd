extends Node3D
## Pihan rakennukset ja naapurit yksinään ilman pelimaailmaa (mokki.gd, kaisua_koneet.gd): savusauna, kesäkeittiö, laituri, Keskimmäisen
## laavu ja tynnyrisauna, naapurimökit ja Kaisuan tilan rakennukset. Nopea katselmus pinnoille.
## Ajo: aja.sh tscn tools/testit/piha_kuvat.tscn [-- --vain=savusauna,naapurit,kaisua,ranta]

const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var _kuvat: Array = []  # [nimi, kamera, kohde]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var vain := PackedStringArray(["savusauna", "naapurit", "kaisua", "ranta"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_valo()
	for v in vain:
		call("_" + v)
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	for q: Array in _kuvat:
		cam.look_at_from_position(q[1], q[2])
		for i in 6:
			await get_tree().process_frame
		await Ruutu.kuva(self, out.path_join("%s.png" % q[0]))
		print("KUORMA %s piirtokutsuja %d, kolmioita %d tuhatta" % [q[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	print("TESTI piha_kuvat valmis")
	get_tree().quit()


func _valo() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.sky = Sky.new()
	e.sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 215, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _maa(p: Vector3, koko: float) -> void:
	var maa := MeshInstance3D.new()
	maa.mesh = PlaneMesh.new()
	maa.mesh.size = Vector2(koko, koko)
	maa.material_override = B.maa_mat("res://shaders/sora.gdshader", {"karike": 0.6})
	maa.position = p
	add_child(maa)


## Mökin rakentajan lapset tähän kohtaukseen: siirto = lisäys paikkaan.
func _siirra(m: Node3D, siirto: Vector3) -> Array:
	var out: Array = m.get_children()
	for c: Node in out:
		m.remove_child(c)
		add_child(c)
		if c is Node3D:
			(c as Node3D).position += siirto
	return out


func _savusauna() -> void:
	var m: Node3D = Mokki.new()
	m._build_savusauna()
	var r: Node3D = m._sauna_body
	m.remove_child(r)
	r.position = Vector3.ZERO
	add_child(r)
	m.free()
	_maa(Vector3(0, -0.7, 0), 40)
	_kuvat.append_array([["savusauna_etu", Vector3(-5.5, 1.7, 8.0), Vector3(0, 1.0, 1.5)], ["savusauna_taka", Vector3(6.0, 2.0, -6.0), Vector3(0, 1.2, 0)],
		["savusauna_terassi", Vector3(-1.6, 1.9, 6.8), Vector3(0.4, 0.7, 2.6)]])


func _naapurit() -> void:
	var m: Node3D = Mokki.new()
	m._build_neighbors()
	var talot: Array = m.get_children()
	print("NAAPURIT %d taloa" % talot.size())
	var valitut: Array = []
	for i in [0, 3, 7, 12]:
		if i < talot.size():
			valitut.append(talot[i])
	for i in valitut.size():
		var t: Node3D = valitut[i]
		m.remove_child(t)
		add_child(t)
		t.position = Vector3(100 + i * 26, 0, 0)
		t.rotation.y = 0.35 * i - 0.4
		_kuvat.append(["naapuri_%d" % i, t.position + Vector3(7.5, 2.0, -13.0), t.position + Vector3(0, 1.6, 0)])
		_kuvat.append(["naapuri_%d_lahi" % i, t.position + Vector3(-5.0, 1.7, -8.5), t.position + Vector3(-1.0, 1.7, 0)])
	m.free()
	_maa(Vector3(140, -0.02, 0), 140)


func _kaisua() -> void:
	var x := 300.0
	var d := Koneet.paarakennus(self, 16.8, 9.2, 7.4, 1.0, 0.7, 0.75)
	(d.root as Node3D).position = Vector3(x, 0.75, 0)
	_kuvat.append_array([["kaisua_piha", Vector3(x + 9, 2.2, -16), Vector3(x, 2.6, 0)], ["kaisua_tie", Vector3(x - 9, 2.2, 15), Vector3(x, 2.8, 0)],
		["kaisua_kuisti", Vector3(x + 3.6, 2.4, -10.5), Vector3(x + 0.6, 1.9, -5)]])
	for k: Array in [["lato", 40.0, 9.0, Koneet.lato], ["konevaja", 75.0, 13.0, Koneet.konevaja], ["kuivuri", 110.0, 14.0, Koneet.kuivuri]]:
		var r: Node3D = (k[3] as Callable).call(self).root
		r.position = Vector3(x + k[1], 0, 0)
		var et: float = k[2]
		_kuvat.append(["kaisua_" + str(k[0]), r.position + Vector3(-et * 0.6, 2.0, -et), r.position + Vector3(0, 2.0 if k[0] != "kuivuri" else 3.8, 0)])
		_kuvat.append(["kaisua_%s_taka" % k[0], r.position + Vector3(et * 0.6, 2.0, et), r.position + Vector3(0, 2.0 if k[0] != "kuivuri" else 3.8, 0)])
	_maa(Vector3(x + 50, -0.02, 0), 190)


func _ranta() -> void:
	var m: Node3D = Mokki.new()
	m._build_keskimmainen()
	var lay: Dictionary = Mokki.keskimmainen_layout()
	var lp: Vector2 = lay.laavu
	var sp: Vector2 = lay.sauna
	var d: Vector2 = lay.d
	var s: Vector2 = lay.side
	var siirto := Vector3(600.0 - lp.x, 0, -lp.y)
	_siirra(m, siirto)
	var dd := Vector3(d.x, 0, d.y)
	var ss := Vector3(s.x, 0, s.y)
	var l := Vector3(600, 0, 0)
	var t := Vector3(sp.x, 0, sp.y) + siirto
	_kuvat.append_array([["laavu", l + dd * 6.0 + ss * 3.0 + Vector3(0, 1.8, 0), l + Vector3(0, 1.0, 0)], ["laavu_taka", l - dd * 6.0 - ss * 4.0 + Vector3(0, 2.2, 0), l + Vector3(0, 1.0, 0)],
		["tynnyrisauna", t + dd * 5.5 - ss * 3.0 + Vector3(0, 1.8, 0), t + Vector3(0, 1.4, 0)]])
	var m2: Node3D = Mokki.new()
	m2._build_lake_and_dock()
	var ds := Vector3(700.0 - Mokki.DOCK_LOCAL.x, 0, -Mokki.DOCK_LOCAL.z)
	for c in m2.get_children():
		if c is StaticBody3D and (c as Node3D).position.distance_to(Vector3(Mokki.DOCK_LOCAL.x, 0, Mokki.DOCK_LOCAL.z)) < 25.0:
			m2.remove_child(c)
			add_child(c)
			(c as Node3D).position += ds
			var p := (c as Node3D).position
			_kuvat.append(["laituri", p + Vector3(2.6, 1.9, -2.6), p + Vector3(0, 0.1, 3.5)])
			_kuvat.append(["laituri_lahi", p + Vector3(0.3, 1.7, 0.4), p + Vector3(0, 0.2, 2.6)])
			_maa(p + Vector3(0, -0.6, 0), 40)
			break
	m2._build_summer_kitchen()
	for c in m2.get_children():
		if c is Node3D and (c as Node3D).position.distance_to(Mokki.KITCHEN_LOCAL + Vector3(-0.2, 0, 2.0)) < 0.1:
			m2.remove_child(c)
			add_child(c)
			(c as Node3D).position = Vector3(760, 0, 0)
			_kuvat.append(["kesakeittio", Vector3(764.5, 1.8, -5.0), Vector3(760, 1.1, 0)])
	_maa(Vector3(600, -0.02, 0), 60)
	_maa(Vector3(760, -0.02, 0), 40)
