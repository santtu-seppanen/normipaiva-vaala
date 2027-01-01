extends RefCounted
## Vaalan kiinni olevat ovet eivät päästä läpi: jokaisen rakennuksen oven kohdalla säde 0,4 ja 1 m:n korkeudella osuu törmäyspintaan
## (ilman sitä pelaaja ja kamera kulkevat suljetusta ovesta seinän sisään, kuten Uiton saunalla). Lisäksi kuvat Uiton saunan
## ovelta ja nuotiolta. Osana `--scene=uittorinne`.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const RAKENNUKSET := ["uittosauna", "asema", "kamppa_asema", "kmarket", "apteekki", "urheilutalo", "hotelli", "makasiini", "vaalihuone", "kirkko", "zabuki"]


func tarkista(main: Node, vl: Node3D, path: String) -> void:
	var tila: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var ovet: Array = []
	for d: Dictionary in vl.doors:
		if d.id in RAKENNUKSET:
			ovet.append([d.id, d.pos, d.out])
	for d: Dictionary in vl.house_doors:
		ovet.append(["talo %s" % str(d.get("id", "")), d.pos, d.out])
	var auki := 0
	for o: Array in ovet:
		var p: Vector3 = vl.to_global(o[1])
		var u: Vector3 = (vl.global_basis * (o[2] as Vector3)).normalized()
		var osui := true
		for y: float in [0.4, 1.0]:  # matala säde: rinnetalon törmäyksen on ulotuttava sokkeliin asti
			var korkeudella := false
			for s: float in [-1.0, 1.0]:  # out osoittaa joissakin ovissa rakennukseen päin
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, y, 0) - u * s * 0.3, p + Vector3(0, y, 0) + u * s * 4.5, 1)
				q.hit_from_inside = true
				if not tila.intersect_ray(q).is_empty():
					korkeudella = true
			osui = osui and korkeudella
		if not osui:
			auki += 1
			print("TESTI VIKA vaala_ovet: %s kohdassa %s ei osu törmäyspintaan" % [o[0], o[1]])
	print("VAALA_OVET %d ovea, %d ilman törmäystä" % [ovet.size(), auki])
	# Uiton saunan ovi: pelaaja kävelee ovea kohti eikä pääse sisään, ja kamera jää ulkopuolelle.
	var d := Vector3(vl.uitto_dir.x, 0, vl.uitto_dir.y)
	var ovi: Vector3 = vl.uitto_door
	var ukko: CharacterBody3D = main.walker_out
	var alku: Vector3 = vl.to_global(ovi - d * 2.0 - Vector3.UP.cross(d) * 0.4) + Vector3(0, 0.9, 0)  # terassille oven eteen (uitto_door on portaiden edessä)
	ukko.global_position = alku
	for i in 30:
		await main.get_tree().physics_frame
	for i in 120:
		ukko.move_and_collide(-d * 0.05)
		await main.get_tree().physics_frame
	var matka: float = (ukko.global_position - alku).dot(-d)
	print("VAALA_OVET Uiton sauna: pelaaja terassilla (%.2f m maasta), pääsi %.2f m ovea kohti" % [alku.y - vl.to_global(ovi).y, matka])
	if matka > 1.4:  # oven pinta on 1,6 m:n päässä, pelaajan säde 0,3 m
		print("TESTI VIKA vaala_ovet: pelaaja käveli Uiton saunan suljetusta ovesta läpi (%.2f m)" % matka)
	var c := Camera3D.new()
	c.fov = 55.0
	main.add_child(c)
	c.current = true
	var tuli: Node3D = vl.find_child("UittoNuotio", true, false)
	var t: Vector3 = tuli.global_position
	var sivu := d.cross(Vector3.UP)
	for k: Array in [["nuotio", t + sivu * 2.4 - d * 2.0 + Vector3(0, 1.4, 0), t + Vector3(0, 0.3, 0)],
			["nuotio_kaukaa", t + sivu * 7.0 - d * 5.0 + Vector3(0, 2.4, 0), t + Vector3(0, 0.6, 0)],
			["rantakivet", vl.to_global(ovi) + d * 3.5 - sivu * 1.0 + Vector3(0, 1.7, 0), vl.to_global(ovi) + d * 9.0 + sivu * 5.0],
			["ovi", vl.to_global(ovi) + d * 3.0 + sivu * 2.0 + Vector3(0, 1.9, 0), vl.to_global(ovi) - d * 1.5 + Vector3(0, 1.0, 0)]]:
		c.look_at_from_position(k[1], k[2])
		await main.get_tree().create_timer(2.5).timeout
		await Ruutu.kuva(main, path.replace(".png", "_%s.png" % k[0]))
