extends Node3D
## Neittävä Golf oikeassa maastossa (golf_rata.gd) ilman koko peliä: mökin maasto, metsä ja rakennukset, rata päälle.
## Tarkistaa: väylät kuivalla maalla ja pellolla, esteettömyys (suora lyönti tiiltä griinille tekoälyllä), tasanteet maan
## yllä, laskennan ajat. Kuvat joka väylältä tiiltä, ylhäältä ja griiniltä.
## Ajo: tools/testit/aja.sh tscn tools/testit/golf_rata.tscn

const Mokki := preload("res://scripts/mokki.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Fys := preload("res://scripts/golf_fysiikka.gd")

var out := "user://golf_rata"
var cam: Camera3D
var _viat := 0


func _ok(e: bool, m: String) -> void:
	print(("GOLF OK " if e else "TESTI VIKA ") + m)
	_viat += 0 if e else 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 130, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.light_energy = 1.2
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	var t0 := Time.get_ticks_msec()
	var m := Mokki.new()
	add_child(m)
	m.ensure_built(true)
	print("GOLF mökki rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	var r := Rata.new()
	r.name = "Golf"
	m.add_child(r)
	r.setup(Rata.NEITTAVA, Mokki.mesh_h, Mokki.vesi_y, Mokki.in_field, m._forests)
	print("GOLF maasto luettu %d ms" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	r.rakenna()
	print("GOLF rata rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	for k in 5:
		await get_tree().process_frame
	for i in r.vaylia():
		r.valitse(i)
		_tarkista(r, i)
		await _kuvat(r, i)
	print("TESTI %s" % ("valmis" if _viat == 0 else "VIKA %d" % _viat))
	get_tree().quit()


func _tarkista(r: Node3D, i: int) -> void:
	var v: Dictionary = r.vayla()
	var tii: Vector3 = r.tii_paikka()
	print("GOLF väylä %d %s: pituus %.0f m, tii (%.1f, %.1f, %.1f), kuppi %s, puuruutuja %d" % [i + 1, v.nimi, r.pituus(), tii.x, tii.y, tii.z, r.kuppi, r.puuruudut.size()])
	var pelto := 0
	var n := 0
	for p: Vector2 in r._linjat[i]:
		n += 1
		pelto += 1 if Mokki.in_field(p) else 0
		if r.vesi(p.x, p.y) > -1000.0:
			_ok(false, "väylän %d keskilinja vedessä %s" % [i + 1, p])
	_ok(pelto >= n - 2, "väylä %d on pellolla (%d/%d)" % [i + 1, pelto, n])
	for t: Dictionary in r._tasanteet[i]:
		print("GOLF tasanne r %.1f: kaltevuus (%.3f, %.3f), maaston yllä keskellä %.2f m" % [t.r, t.bx, t.bz, float(t.a) - Mokki.mesh_h(t.c.x, t.c.y)])
	# Puut väylällä.
	var puita := 0
	var nahty := {}
	for k in r.puuruudut:
		for t: Vector4 in r.puuruudut[k]:
			if not nahty.has(t) and r.vayla_sd(Vector2(t.x, t.z)) < 1.0:
				nahty[t] = true
				puita += 1
				print("GOLF puu väylällä ", t)
	_ok(puita == 0, "väylällä %d ei ole puita" % (i + 1))
	# Suora täysi lyönti ja lyhyt puttisarja.
	var p := tii + Vector3.UP * Fys.R
	var koh: Vector3 = r.kohde(p, Fys.matka("rauta", 1.0))
	var su := Vector3(koh.x - p.x, 0, koh.z - p.z)
	var l: Array = Fys.lahto("rauta", Fys.voima("rauta", su.length()), su.normalized())
	var t0 := Time.get_ticks_usec()
	var d: Dictionary = Fys.laske(r, p, l[0], l[1])
	print("GOLF avaus %d: kohde %.0f m, loppu %s, %s, %s, %.1f ms" % [i + 1, su.length(), d.loppu, d.tila, r.pinta(d.loppu.x, d.loppu.z), (Time.get_ticks_usec() - t0) / 1000.0])
	for q in d.tapahtumat:
		print("GOLF   ", q.slice(0, 5))
	_ok(d.tila == "maa" and Vector2(d.loppu.x - koh.x, d.loppu.z - koh.z).length() < 30.0, "avauslyönti %d pysyy pelissä" % (i + 1))


func _kuvat(r: Node3D, i: int) -> void:
	var tii: Vector3 = r.tii_paikka()
	var k: Vector3 = r.kuppi
	var ens: Vector2 = r._linjat[i][1]
	var su := (Vector3(ens.x, 0, ens.y) - Vector3(tii.x, 0, tii.z)).normalized()
	var o := su.cross(Vector3.UP)
	await _kuva(r, tii - su * 5.0 + o * 0.8 + Vector3.UP * 2.3, tii + su * 25.0, "gr_%d_tii" % (i + 1))
	var kesk := (tii + k) / 2.0
	await _kuva(r, kesk + Vector3(0, 105.0, 45.0), kesk + Vector3(0, 0, 6), "gr_%d_yla" % (i + 1))
	var s2 := (Vector3(r._linjat[i][-3].x, 0, r._linjat[i][-3].y) - Vector3(k.x, 0, k.z)).normalized()
	await _kuva(r, k + s2 * 13.0 + Vector3.UP * 3.0, k + Vector3.UP * 0.6, "gr_%d_griini" % (i + 1))
	await _kuva(r, k + s2 * 1.6 + Vector3.UP * 1.1, k, "gr_%d_kuppi" % (i + 1))


func _kuva(r: Node3D, p: Vector3, q: Vector3, nimi: String) -> void:
	cam.look_at_from_position(r.to_global(p), r.to_global(q), Vector3.UP)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
