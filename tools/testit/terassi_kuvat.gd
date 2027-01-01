extends Node3D
## Siitarin terassi (scripts/terassi.gd) ilman karttaa: yleiskuva, tuoli edestä, sivulta ja takaa, pöytä, varjo alta, kaide ja kulkuaukko.
## Tarkistaa kolmiomäärän ja sen, etteivät tuolit mene pöytien jalkojen, varjon jalan eivätkä kaiteen läpi.
## Ajo: tools/testit/aja.sh tscn tools/testit/terassi_kuvat.tscn

const Terassi := preload("res://scripts/terassi.gd")
const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var _out := "."


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.68, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)
	var maa := B.mesh(self, B.boxm(Vector3(60, 0.1, 60)), Vector3(0, -0.27, 0), Color(0.33, 0.33, 0.32))
	maa.name = "Maa"
	var t := Terassi.rakenna(Vector2(14.0, 4.6), func(_q: Vector2) -> float: return -0.22)
	add_child(t)
	var tuoli := MeshInstance3D.new()
	tuoli.mesh = Terassi.tuoli()
	tuoli.material_override = B.talo_mat()
	tuoli.position = Vector3(0, -0.22, 6.0)
	add_child(tuoli)
	var n := 0
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		n += mi.mesh.get_faces().size() / 3
	print("TERASSI %d kolmiota, tuoli %d, piirtokutsuja %d" % [n, Terassi.tuoli().get_faces().size() / 3, t.find_children("*", "MeshInstance3D", true, false).size()])
	var vikoja := _lapimenot(Vector2(14.0, 4.6))
	var cam := Camera3D.new()
	add_child(cam)
	var tp := tuoli.position + Vector3(0, 0.45, 0)
	for q: Array in [["yleis", Vector3(6.5, 2.6, 8.0), Vector3(0.5, 0.7, 0), 48.0], ["tuoli_etu", tp + Vector3(0.7, 0.55, 1.5), tp, 34.0], ["tuoli_sivu", tp + Vector3(1.8, 0.1, 0.0), tp, 32.0],
			["tuoli_taka", tp + Vector3(-0.8, 0.6, -1.5), tp, 34.0], ["poyta", Vector3(-3.4, 1.55, 1.7), Vector3(-5.2, 0.55, 0.1), 50.0],
			["varjo", Vector3(-3.7, 1.1, 0.9), Vector3(-5.4, 2.2, 0.1), 55.0], ["kaide", Vector3(3.2, 1.2, 4.6), Vector3(5.0, 0.5, 2.2), 44.0],
			["aukko", Vector3(9.6, 1.6, 0.4), Vector3(6.6, 0.3, -1.4), 46.0], ["ylha", Vector3(-1.75, 6.5, 0.2), Vector3(-1.75, 0, 0), 60.0]]:
		cam.fov = q[3]
		cam.look_at_from_position(q[1], q[2], Vector3.FORWARD if q[0] == "ylha" else Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s.png" % [_out, q[0]])
	print("TESTI %s terassi kuvattu, läpimenoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
	get_tree().quit(0 if vikoja == 0 else 1)


## Tuolin pinnan pisteet (kolmiot tihennettyinä) pöydän levyyn, jalkoihin, varjon tankoon ja jalkaan, kaiteeseen sekä toisten tuolien runkoon.
func _lapimenot(koko: Vector2) -> int:
	var pisteet := PackedVector3Array()
	var f := Terassi.tuoli().get_faces()
	for i in range(0, f.size(), 3):
		for a in 5:
			for b in 5 - a:
				pisteet.append(f[i] + (f[i + 1] - f[i]) * (a / 4.0) + (f[i + 2] - f[i]) * (b / 4.0))
	var vikoja := 0
	var kaikki: Array = []
	for t in Terassi.POYTIA:
		var p := Terassi.poyta_paikka(koko, t)
		for xf: Transform3D in Terassi.tuolipaikat(koko, t):
			var lahin := {"levy": 9.0, "jalka": 9.0, "varjo": 9.0, "kaide": 9.0}
			for q0 in pisteet:
				var q: Vector3 = xf * q0
				var d := q - p
				var r := Vector2(d.x, d.z).length()
				if d.y > 0.69 and d.y < 0.75:
					lahin["levy"] = minf(lahin["levy"], r - 0.45)
				if r < 0.45 and d.y < 0.70:
					lahin["levy"] = minf(lahin["levy"], 0.698 - d.y)
				lahin["varjo"] = minf(lahin["varjo"], r - (0.22 if d.y < 0.09 else 0.03))
				for k in 4:
					var u := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0)
					var c := u * lerpf(0.40, 0.30, clampf(d.y / 0.71, 0.0, 1.0))
					lahin["jalka"] = minf(lahin["jalka"], Vector2(d.x - c.x, d.z - c.z).length() - 0.03)
				lahin["kaide"] = minf(lahin["kaide"], minf(koko.y / 2.0 - 0.08 - q.z, koko.x / 2.0 - 0.10 - absf(q.x)))
			for avain: String in lahin:
				if lahin[avain] < 0.005:
					vikoja += 1
					print("LÄPIMENO pöytä %d tuoli %s: %s %.3f m" % [t, xf.origin, avain, lahin[avain]])
			for muu: Transform3D in kaikki:
				var v := Vector2(muu.origin.x - xf.origin.x, muu.origin.z - xf.origin.z).length()
				if v < 0.66:
					vikoja += 1
					print("LÄPIMENO tuolit %s ja %s: väli %.2f m" % [xf.origin, muu.origin, v])
			kaikki.append(xf)
	return vikoja
