extends Node3D
## Golflyönnin (golf_lyonti.gd) ja esineiden (golf_mallit.gd) kuvat ilman peliä: vaiheet edestä, takaa ja kohteen suunnasta,
## kädet läheltä, mailat ja pallo läheltä sekä läpimenot. Mittaa lavan matkan palloon osumassa ja käsien raot otteeseen.
## Ajo: tools/testit/aja.sh tscn tools/testit/golf_kuvat.tscn [--pelaaja]  (oletus Joni)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://golf_kuvat"
var vika := 0
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.76, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.36, 0.5, 0.24))
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	var ch := Looks.make(self, Looks.player() if OS.get_cmdline_user_args().has("--pelaaja") else Looks.JONI)
	for k in 4:
		await get_tree().process_frame
	var ly := Lyonti.new(ch, "rauta")
	var pal := Mallit.pallo(1.5)
	add_child(pal)
	pal.position = Vector3(0, Mallit.PALLO_R * 1.5, 0)
	ly.aseta(Vector3.ZERO, Vector3(-1, 0, 0))
	for laji: String in ["rauta", "putti"]:
		ly.vaihda(laji)
		ly.aseta(Vector3.ZERO, Vector3(-1, 0, 0))
		for t: float in ([0.0, 0.5, 1.0, 1.6, 2.0, 2.35, 3.0] if laji == "rauta" else [0.0, 1.0, 3.0]):
			ly.asento(t, 1.0)
			for k in 3:
				await get_tree().process_frame
			ly.asento(t, 1.0)
			var lapa: Vector3 = (ly.maila.get_node("Lapa") as Node3D).global_position
			if t in [0.0, 2.0]:
				print("GOLF %s u %.2f: lapa %s, pallosta %.3f m" % [laji, t, lapa.snapped(Vector3.ONE * 0.001), Vector2(lapa.x, lapa.z).length()])
				if Vector2(lapa.x, lapa.z).length() > 0.06 or absf(lapa.y) > 0.03:
					vika += 1
					print("TESTI VIKA lapa ei osu palloon (%s, u %.1f)" % [laji, t])
			for lr: String in ["_l", "_r"]:
				var h: Vector3 = ch.to_global(ch.bone_position("hand" + lr))
				var k: Vector3 = ch.to_global(ch._ik["arm" + lr][3])
				var sh: Vector3 = ch.to_global(ch.bone_position("upperarm" + lr))
				var el: Vector3 = ch.to_global(ch.bone_position("lowerarm" + lr))
				if t in [0.0, 1.0, 2.0, 3.0]:
					print("GOLF käsi%s %s u %.1f: hartiasta kohteeseen %.3f, käsivarsi %.3f, virhe %.3f" % [lr, laji, t, sh.distance_to(k),
						sh.distance_to(el) + el.distance_to(h), h.distance_to(k)])
				if h.distance_to(k) > 0.05:
					vika += 1
					print("TESTI VIKA käsi %s irti otteesta %.3f m (%s u %.2f)" % [lr, h.distance_to(k), laji, t])
			var c := Vector3(0, 0.95, 0.45)
			if OS.get_cmdline_user_args().has("--mitat"):
				continue
			for v: Array in [["etu", Vector3(0, 0.35, -5.2)], ["taka", Vector3(5.2, 0.6, 0.0)]]:
				cam.look_at_from_position(c + v[1], c, Vector3.UP)
				await _kuva("g_%s_%s_%03d" % [laji, v[0], roundi(t * 100)])
			if laji == "rauta" and t in [0.0, 1.0, 3.0] or t == 0.0:
				var kk: Vector3 = ly.maila.global_position
				cam.look_at_from_position(kk + Vector3(-0.25, 0.25, -0.75), kk, Vector3.UP)
				await _kuva("g_%s_kadet_%03d" % [laji, roundi(t * 100)])
			var n := Asento.solids(ch, self)
			if n > 0:
				vika += 1
	if OS.get_cmdline_user_args().has("--mitat"):
		get_tree().quit()
		return
	# Esineet läheltä.
	ch.visible = false
	var x := 0.0
	for laji: String in ["rauta", "wedge", "putti"]:
		var m := Mallit.maila(laji)
		add_child(m)
		m.position = Vector3(x, 0.8, -3.0)
		x += 0.2
	cam.look_at_from_position(Vector3(0.24, 0.16, -3.42), Vector3(0.24, 0.03, -3.0), Vector3.UP)
	await _kuva("g_lavat")
	var li := Mallit.lippu(2)
	add_child(li)
	li.position = Vector3(3.0, 0, -3.0)
	var ku := Mallit.kuppi()
	add_child(ku)
	ku.position = li.position
	pal.position = li.position + Vector3(-0.25, 0.03, 0.2)
	cam.look_at_from_position(li.position + Vector3(0.5, 1.3, 4.2), li.position + Vector3(0.1, 1.1, 0), Vector3.UP)
	await _kuva("g_lippu")
	cam.look_at_from_position(li.position + Vector3(-0.3, 0.5, 0.9), li.position + Vector3(-0.1, 0.0, 0), Vector3.UP)
	await _kuva("g_reika")
	print("TESTI valmis" if vika == 0 else "TESTI VIKA golflyönti: %d vikaa" % vika)
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 2:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))
