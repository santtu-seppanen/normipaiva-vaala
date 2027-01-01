extends Node
## Pihan nuotio (mokki.gd _build_nuotio, main.gd _nuotio_logic). Ajo: aja.sh scene nuotio
## Tarkistaa: ilman halkoja vihje eikä tulta; syli halkoja sytyttää (kantamus pois, paloaika NUOTIO_SYLI), toinen syli
## lisää ja raja NUOTIO_MAX; liekit, savu ja ääni palaessa; sammuminen ajan loputtua. Kuvat (--shot): _paiva (kannoilta
## nuotiolle), _ilta (hämärässä), _lahi, _sammunut, _yla, _piha (kuistin edestä). Kaivonrenkaan (kaivonrengas.gd) törmäys
## ja soran korkeus hiekkaan nähden mitataan. Rivit NU.

const Mokki := preload("res://scripts/mokki.gd")
const Kaivonrengas := preload("res://scripts/kaivonrengas.gd")

const HIEKKA := Mokki.HIEKKA_NOSTO  # näkyvä hiekkapinta on tämän verran törmäyspinnan yllä (vaala.gd _build_mokki_yard)

var main
var vikoja := 0
var shot := ""


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("NU OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _kuva(nimi: String, silma: Vector3, kohde: Vector3) -> void:
	if shot == "" or DisplayServer.get_name() == "headless":
		return
	var m = main.mokki
	var cam := Camera3D.new()
	add_child(cam)
	var g: float = Mokki.h(kohde.x, kohde.z)
	cam.look_at_from_position(m.to_global(silma + Vector3(0, g, 0)), m.to_global(kohde + Vector3(0, g, 0)), Vector3.UP)
	cam.current = true
	for i in 20:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, shot.replace(".png", "_%s.png" % nimi))
	cam.queue_free()


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot = arg.substr(7)
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < 60.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var m = main.mokki
	m.ensure_built()
	main.clock_min = 12 * 60
	var n := Mokki.NUOTIO_LOCAL
	main.walker_out.global_position = m.gpos(n + Vector3(0.9, 0.4, 0.4))
	main._set_carry("")
	_ok(main._nuotio_logic(false) and not m.nuotio_palaa() and "halkoja" in main._hint.text,
		"tyhjin käsin: '%s', palaa %s" % [main._hint.text, m.nuotio_palaa()])
	_ok(not m._nuotio_fire.visible and not m._nuotio_savu.emitting, "sammunut: ei liekkejä eikä savua")
	main._set_carry("halot")
	main._nuotio_logic(true)
	_ok(m.nuotio_palaa() and main._carry == "" and is_equal_approx(m.nuotio_aika, Mokki.NUOTIO_SYLI),
		"syli halkoja sytyttää: palaa %s, aika %.0f, kantamus '%s'" % [m.nuotio_palaa(), m.nuotio_aika, main._carry])
	_ok(m._nuotio_fire.visible and m._nuotio_savu.emitting and m._nuotio_snd != null, "palaa: liekit, savu ja ääni")
	for k in 4:
		main._set_carry("halot")
		main._nuotio_logic(true)
	_ok(m.nuotio_aika <= Mokki.NUOTIO_MAX + 0.01 and m.nuotio_aika > Mokki.NUOTIO_MAX - 5.0, "lisää puita, enintään %.0f s (%.0f)" % [Mokki.NUOTIO_MAX, m.nuotio_aika])
	var vis: int = m._nuotio_halot.filter(func(x): return x.visible).size()
	_ok(vis == 5, "täysi nuotio: halkoja näkyvissä %d" % vis)
	main._set_carry("")
	main._nuotio_logic(false)
	_ok("palaa" in main._hint.text, "palaessa vihje '%s'" % main._hint.text)
	await _mittaa(m, n)
	# Kuvat: kannoilta nuotiolle, lähikuva, illalla.
	var ke: Vector3 = Mokki.kanto_etu(Mokki.SANTTU_LOCAL)
	main.walker_out.global_position = m.gpos(n + Vector3(4, 0.4, 3))
	await _kuva("paiva", Mokki.SANTTU_LOCAL - ke * 2.5 + Vector3(0.8, 1.7, 0), n + Vector3(0, 0.4, 0))
	await _kuva("lahi", n + Vector3(1.5, 1.2, -1.3), n + Vector3(0, 0.4, 0))
	main.clock_min = 22 * 60 + 30
	await get_tree().create_timer(0.5).timeout
	await _kuva("ilta", Mokki.SANTTU_LOCAL - ke * 2.5 + Vector3(0.8, 1.7, 0), n + Vector3(0, 0.4, 0))
	# Sammuminen: aika loppuu.
	m.nuotio_aika = 0.5
	await get_tree().create_timer(1.2).timeout
	_ok(not m.nuotio_palaa() and not m._nuotio_fire.visible and not m._nuotio_savu.emitting and m._nuotio_snd == null,
		"sammuu ajan loputtua")
	main.clock_min = 12 * 60
	await _kuva("sammunut", n + Vector3(1.2, 1.0, -1.1), n + Vector3(0, 0.25, 0))
	await _kuva("yla", n + Vector3(0.05, 2.7, -1.3), n + Vector3(0, 0.1, 0))
	await _kuva("piha", Vector3(1.5, 1.9, 3.5), n + Vector3(0, 0.4, 0))
	print("NU valmis, vikoja %d" % vikoja)


## Rengas pysäyttää kävelijän, ja sora on hiekan pinnassa (ei uppoa eikä leiju) joka suunnassa.
func _mittaa(m, n: Vector3) -> void:
	for i in 3:  # törmäyskappaleiden paikat päivittyvät fysiikkaruudussa
		await get_tree().physics_frame
	var tila: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var sade := func(a: Vector3, b: Vector3) -> Dictionary: return tila.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
	var r := Kaivonrengas.ULKO
	for k in 4:
		var d := Vector3(cos(k * TAU / 4.0), 0, sin(k * TAU / 4.0))
		var y: float = m.seat_ground(n.x, n.z) + 0.2
		var os: Dictionary = sade.call(m.to_global(Vector3(n.x, y, n.z) + d * 1.4), m.to_global(Vector3(n.x, y, n.z)))
		var vali: float = m.to_global(Vector3(n.x, y, n.z)).distance_to(os.position) if not os.is_empty() else -1.0
		_ok(absf(vali - r) < 0.02, "törmäys suunnasta %d: %.2f m keskeltä" % [k, vali])
	var sora: MeshInstance3D = m._nuotio.find_child("Sora", true, false)
	var lo := INF
	var hi := -INF
	for v: Vector3 in sora.mesh.get_faces():
		var g := sora.to_global(v)
		var os: Dictionary = sade.call(g + Vector3(0, 0.25, 0), g - Vector3(0, 0.6, 0))
		if os.is_empty() or os.collider.name == "Kaivonrengas":
			continue
		lo = minf(lo, g.y - os.position.y)
		hi = maxf(hi, g.y - os.position.y)
	_ok(lo > HIEKKA + 0.003 and hi < 0.1, "sora hiekan päällä %.3f–%.3f m" % [lo - HIEKKA, hi - HIEKKA])
