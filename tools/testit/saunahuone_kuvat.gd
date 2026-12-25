extends Node3D
## Naisen saunan huone (loyly_game.gd, osat saunahuone.gd) ilman hahmoja: yhdeksän kuvaa huone_0..8.png samoista kulmista, joten
## ennen- ja jälkeen-kuvat voi verrata suoraan. Hahmot ovat piilossa jokaisessa kuvassa. Tulostaa HUONE-rivin (rakennusaika ja
## verkkojen määrä), LAPIMENOT-rivit (alku, löylynheitto, pako, ovi; mitataan ennen kuvia) ja kauhan pienimmän raon piippulinjaan.
## Ajo: tools/testit/aja.sh tscn tools/testit/saunahuone_kuvat.tscn
## Huone (m): x 0..2,8 (ROOM), takaseinä ja lauteet z = 0, ovi oikealla seinällä, kiuas vasemmalla.

const LoylyGame := preload("res://scripts/loyly_game.gd")
const Rasva := preload("res://scripts/rasvanappi_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
## [mistä, mihin]: 0 kiuas ja kaide, 1 ikkuna, 2 ovi, 3 lauteet, 4 lattia ja kaivo, 5 katto, 6 vasen seinä, 7 yleiskuva, 8 kiuas läheltä.
const KAMERAT := [
	[Vector3(1.35, 1.35, 2.35), Vector3(0.3, 0.62, 1.4)], [Vector3(1.6, 1.55, 1.9), Vector3(0.45, 1.75, 0.0)],
	[Vector3(0.75, 1.55, 0.9), Vector3(2.8, 1.0, 1.65)], [Vector3(2.35, 1.6, 2.3), Vector3(0.9, 0.75, 0.2)],
	[Vector3(2.3, 1.9, 2.35), Vector3(1.2, 0.0, 1.4)], [Vector3(1.4, 0.9, 2.35), Vector3(1.4, 2.25, 0.7)],
	[Vector3(2.3, 1.45, 1.3), Vector3(0.0, 1.25, 1.2)], [Vector3(1.75, 1.75, 4.2), Vector3(1.3, 1.0, 0.6)],
	[Vector3(0.95, 0.75, 1.95), Vector3(0.42, 0.75, 1.5)]]

var out := "user://saunahuone_kuvat"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	var anchor := Node3D.new()
	add_child(anchor)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var g := LoylyGame.new()
	g.anchor = anchor
	g.sun = sun
	g.people = [{"id": "pelaaja", "name": "Sinä", "look": preload("res://scripts/looks.gd").player()},
		{"id": "tero", "name": "Tero", "look": Rasva.real_look("tero")},
		{"id": "timo", "name": "Timo", "look": Rasva.real_look("timo")},
		{"id": "katja", "name": "Katja", "look": Rasva.real_look("katja")}]
	var t0 := Time.get_ticks_msec()
	add_child(g)
	print("HUONE sauna: %d ms, meshejä %d, solmuja %d, valoja %d" % [Time.get_ticks_msec() - t0,
		g._room.find_children("*", "MeshInstance3D", true, false).size(), g._room.find_children("*", "", true, false).size(),
		g._room.find_children("*", "Light3D", true, false).size()])
	g.set_process(false)
	for k in 8:
		await get_tree().process_frame
	_lapi(g, "alku")
	g._phase = "kisa"
	g._throw_anim = 0.82
	g._place_ladle(0.0)
	for k in 30:
		await get_tree().process_frame
	_lapi(g, "heitto")
	g._throw_anim = 9.0
	g._place_ladle(0.0)
	g._flee(1)
	g._flee(2)
	for k in 30:
		await get_tree().process_frame
	_lapi(g, "pako")
	# Pako oven kohdalla: mitataan jokainen pakenija silloin, kun sen juuri on oviaukossa (seinän paksuuden keskellä).
	var ovella := {}
	for k in 240:
		for s: int in [1, 2]:
			var ch: Node3D = g._chars[s]
			if not ovella.has(s) and is_instance_valid(ch) and ch.position.x >= g.ROOM.x + 0.05:
				ovella[s] = Asento.solids(ch, self, 2.0)
		if ovella.size() == 2:
			break
		await get_tree().process_frame
	var n_ovi := 0
	for s: int in ovella:
		n_ovi += int(ovella[s])
	print("LAPIMENOT sauna ovi: %d läpimenoa, mitattu %d hahmoa" % [n_ovi, ovella.size()])
	if n_ovi > 0 or ovella.size() < 2:
		print("TESTI VIKA läpimeno saunassa (ovi)")
	print("KAUHA pienin rako piippulinjaan %.3f" % g._ladle_min_gap)
	# Kuvat: pelkkä huone. Käyttöliittymä, hahmot, kauha, pyyhkeet ja höyry piiloon.
	g.visible = false
	g._keys.visible = false
	var piiloon: Array = [g._ladle, g._steam]
	piiloon.append_array(g._chars)
	piiloon.append_array(g._towels)
	for n: Node3D in piiloon:
		if is_instance_valid(n):
			n.visible = false
	var cam: Camera3D = g._cam
	cam.fov = 60.0
	for i in KAMERAT.size():
		cam.transform = Transform3D(Basis.looking_at(KAMERAT[i][1] - KAMERAT[i][0], Vector3.UP), KAMERAT[i][0])
		for k in 2:
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("huone_%d.png" % i))
		print("kuva huone_%d" % i)
	print("TESTI valmis")
	get_tree().quit()


func _lapi(g: Node, vaihe: String) -> void:
	var n := 0
	for ch: Node3D in g._chars:
		n += Asento.solids(ch, self, 2.0)
	print("LAPIMENOT sauna %s: %d läpimenoa, hahmoja %d" % [vaihe, n, g._chars.size()])
	if n > 0:
		print("TESTI VIKA läpimeno saunassa (%s)" % vaihe)
