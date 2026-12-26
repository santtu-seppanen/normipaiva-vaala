extends Node3D
## Junaan nousu lähikuvina ilman Kajaanin karttaa (rikos/junaan_nousu.gd, vaunun_ovi.gd, vilkutus.gd): vaunu, laituri, Tiina ja
## Jussi. Ajo: aja.sh tscn tools/testit/nousu_kuvat.tscn <kansio> [--lava=0.55] [--vali=0.6] [--alku=0] [--loppu=99]
## [--kamera=sivu,edesta,sisa,ylh] [--paa=1]. Kuva jokaisesta kamerasta vali sekunnin välein. Mittaa samalla, että tukijalka on
## astimen pinnassa ja että laukku, Jussi ja oven levy eivät mene toistensa sisään.

const Train := preload("res://scripts/train.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const VaununOvi := preload("res://scripts/vaunun_ovi.gd")
const Hyvastit := preload("res://scripts/rikos/hyvastit.gd")
const Helena := preload("res://scripts/rikos/helena.gd")
const Hihnat := preload("res://scripts/porukan_hihnat.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Vilkutus := preload("res://scripts/vilkutus.gd")

var lava := 0.55
var vikoja := 0


func _arvo(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nimi):
			return a.get_slice("=", 1)
	return oletus


func _ready() -> void:
	var out := "user://nousu"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	lava = float(_arvo("lava", "0.55"))
	var paa := float(_arvo("paa", "-1"))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.sky = Sky.new()
	e.sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 60, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(60, 0.1, 120)), Vector3(0, -0.27, 0), Color(0.4, 0.37, 0.34))
	B.mesh(self, B.boxm(Vector3(8, 0.6, 100)), Vector3(5.75, lava - 0.3, 0), Color(0.42, 0.42, 0.42))
	var vaunu := Node3D.new()
	add_child(vaunu)
	Train.build_coach(vaunu, 26.4, false)
	var ovi: Node3D = VaununOvi.tee(vaunu, 26.4, 1.0, paa)
	(vaunu.get_node("Malli") as Node3D).set_meta("pehmea", true)  # ontto kuori: sen sisällä oleminen ei ole läpimeno; ovi ja eteinen tarkistetaan
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(5.35, lava, ovi.oz + 1.0)
	root.rotation.y = -PI / 2.0
	var tiina := Looks.make(root, Hyvastit.TIINA)
	tiina.position = Vector3(-0.4, 0, 0)
	tiina.rotation.y = -PI / 2.0
	tiina.play("Idle", 0.0)
	var jussi := Looks.make(root, Hyvastit.JUSSI)
	jussi.position = Vector3(0.45, 0, 0)
	jussi.rotation.y = PI / 2.0
	jussi.play("Idle", 0.0)
	jussi.anim.advance(0.7)
	var laukku: Node3D = Helena.matkalaukku(root, false)
	laukku.position = Vector3(-1.15, 0, 0.1)
	laukku.rotation.y = deg_to_rad(12.0)
	Hihnat.reppu(tiina, Hyvastit.reppu(root), Color(0.10, 0.10, 0.12))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var oz: float = ovi.oz
	var kamerat := {"sivu": [Vector3(4.2, 1.9, oz - paa * -4.2), Vector3(2.2, 1.45, oz), 50.0], "takaa": [Vector3(7.6, 2.3, oz + paa * 1.6), Vector3(2.0, 1.5, oz), 40.0],
		"lahi": [Vector3(3.4, 2.2, oz + paa * 2.4), Vector3(1.6, 1.5, oz), 50.0], "sisa": [Vector3(-1.1, 2.75, oz + paa * 0.35), Vector3(1.6, 1.7, oz), 70.0],
		"ylh": [Vector3(2.6, 6.0, oz), Vector3(2.0, 0.8, oz + 0.01), 50.0], "kynnys": [Vector3(3.2, 1.35, oz + paa * 1.7), Vector3(1.5, 1.2, oz), 42.0], "ikkuna": [Vector3(3.4, 2.4, oz + paa * 0.5), Vector3(1.2, 2.55, oz), 36.0]}
	for i in 5:
		await get_tree().process_frame
	# Kahden kuvan lähikuva repusta ja vilkutuksesta ennen nousua.
	if _arvo("reppu", "") != "":
		for q: Array in [["reppu_takaa", Vector3(0.9, 1.5, -1.3)], ["reppu_edesta", Vector3(-0.9, 1.4, -1.6)], ["reppu_sivu", Vector3(0.2, 1.35, 1.75)]]:
			var kohde := tiina.to_global(Vector3(0, 1.2, 0))
			var p: Vector3 = tiina.to_global(Vector3(q[1].x, q[1].y, -q[1].z if q[0] == "reppu_takaa" else q[1].z))
			cam.look_at_from_position(p, kohde)
			cam.fov = 42.0
			await get_tree().process_frame
			await Ruutu.kuva(self, out.path_join(q[0] + ".png"))
	if _arvo("vilkutus", "") != "":
		for i in 8:
			for k in 3:
				Vilkutus.aseta(jussi, "_r", 0.28 + i * 0.11, minf(1.0, 0.34 * (i + 1)))
				await get_tree().process_frame
			cam.look_at_from_position(jussi.to_global(Vector3(0.5, 1.6, -2.3)), jussi.to_global(Vector3(0, 1.35, 0)))
			cam.fov = 40.0
			await Ruutu.kuva(self, out.path_join("vilkutus_%d.png" % i))
		get_tree().quit()
		return
	var nousu: RefCounted = load("res://scripts/rikos/junaan_nousu.gd").new(ovi, tiina, jussi, laukku, func(_p: Vector3) -> float: return lava)
	var t := 0.0
	var seuraava := float(_arvo("alku", "0"))
	var loppu := float(_arvo("loppu", "99"))
	var vali := float(_arvo("vali", "0.6"))
	var nro := 0
	var hidas := Engine.time_scale
	RenderingServer.render_loop_enabled = false
	while t < loppu and t < 60.0:
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.05)
		if nousu.valmis:
			nousu.vilkuta_ikkunasta(dt)
			loppu = minf(loppu, t + 2.0) if loppu > 90.0 else loppu
		else:
			nousu.tick(dt)
		t += dt
		if t >= seuraava:
			seuraava += vali
			Engine.time_scale = 0.0
			await get_tree().process_frame
			var rivi := "NOUSU %02d t %.2f vaihe %s ovi %.2f" % [nro, t, nousu.vaihe, ovi.auki]
			for lr: String in ["_l", "_r"]:
				var alin := INF
				for q in Pose.limb_points(tiina, vaunu, ["foot" + lr, "ball" + lr]):
					alin = minf(alin, q.y)
				rivi += " jalka%s %.3f" % [lr, alin]
			for ch: Node3D in [tiina, jussi]:  # yltääkö käsi tavoitteeseensa
				for lr: String in ["_l", "_r"]:
					var c: Array = ch._ik.get("arm" + lr, [])
					if not c.is_empty() and (c.size() < 9 or c[8] == null or float(c[8]) > 0.98):
						var ero: float = (c[3] as Vector3).distance_to(ch.bone_position("hand" + lr))
						rivi += " %s%s %.0f mm" % ["Tiina" if ch == tiina else "Jussi", lr, ero * 1000.0]
						if ero > 0.03:
							vikoja += 1
							print("TESTI VIKA nousu: käsi %.0f mm irti (%s%s, t %.2f, %s)" % [ero * 1000.0, "Tiina" if ch == tiina else "Jussi", lr, t, nousu.vaihe])
			if _arvo("lapi", "") != "":
				for ch: Node3D in [tiina, jussi]:
					var n := Asento.solids(ch, vaunu, 0.4)
					if n > 0:
						vikoja += n
						print("TESTI VIKA nousu: %s %d kappaleen sisällä (t %.2f, %s)" % ["Tiina" if ch == tiina else "Jussi", n, t, nousu.vaihe])
			var varvas := INF
			for q in Pose.limb_points(jussi, vaunu, ["foot_l", "ball_l", "foot_r", "ball_r"]):
				varvas = minf(varvas, q.x)
			rivi += " varvas %.2f" % varvas
			print(rivi)
			for k: String in _arvo("kamera", "sivu").split(","):
				cam.look_at_from_position(kamerat[k][0], kamerat[k][1], Vector3.UP if k != "ylh" else Vector3(-1, 0, 0))
				cam.fov = kamerat[k][2]
				await Ruutu.kuva(self, out.path_join("%02d_%s.png" % [nro, k]))
			nro += 1
			Engine.time_scale = hidas
	print("NOUSU valmis %s, kesto %.1f s, vikoja %d" % [nousu.valmis, t, vikoja])
	get_tree().quit()
