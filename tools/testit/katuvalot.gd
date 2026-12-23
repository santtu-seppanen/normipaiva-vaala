extends Node
## Katuvalot kellon mukaan (scripts/katuvalot.gd, entinen V-569): Vaalantie ja Kajaanin Kauppakatu päivällä, illalla ja yöllä.
## Tarkistaa, että valot palavat vain, kun aurinko on alhaalla, että valot siirtyvät kameran lähimpiin valaisimiin ja että
## yögolfin oma valo (valo_ohitus) sammuttaa ne. Ajo: tools/testit/aja.sh scene katuvalot --nopea [--vain=vaala|kajaani]

var main
var shot_dir := ""
var cam: Camera3D


func _vika(t: String) -> void:
	print("TESTI VIKA " + t)


func _kuva(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi + ".png"))


func _kello(t: float) -> void:
	main.clock_min = t * 60.0
	main._day_rhythm()


func run() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
	main._hud.visible = false
	cam = Camera3D.new()
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	if vain != "kajaani":
		main._ensure_mopo_trip()  # herätyksessä valmiina, testin alussa ei
		main.mopo_trip.vaala.ensure_built()
		main.mopo_trip.vaala.visible = true
		main.mopo_trip.vaala.process_mode = Node.PROCESS_MODE_INHERIT
		var l: Array = main.mopo_trip.vaala.get_meta("raitin_lyhdyt", [])
		if l.size() < 6:
			_vika("Vaalantiellä on vain %d pylvästä" % l.size())
		else:
			var d: Dictionary = l[l.size() / 2]
			var tie: Vector3 = d.tie
			await _paikka("vaala", main.mopo_trip.vaala, d.at + tie * 3.0, Vector3(tie.z, 0, -tie.x))
	if vain != "vaala":
		main._ensure_kajaani()
		main.kajaani.ensure_built()
		main.kajaani.visible = true
		main.kajaani.process_mode = Node.PROCESS_MODE_INHERIT
		var k: Node3D = main.kajaani
		var paras := Transform3D.IDENTITY
		for xf: Transform3D in k._lamps:  # Kauppakadun puoliväli
			if Vector2(xf.origin.x + 330.0, xf.origin.z + 660.0).length() < Vector2(paras.origin.x + 330.0, paras.origin.z + 660.0).length():
				paras = xf
		var tie: Vector3 = paras.basis.z
		await _paikka("kajaani", k, paras.origin + tie * 3.0, Vector3(tie.z, 0, -tie.x))
	print("TESTI valmis")


func _paikka(nimi: String, kartta: Node3D, at: Vector3, suunta: Vector3) -> void:
	var v: Node3D = kartta.get_node_or_null("Katuvalot")
	if v == null:
		_vika("%s: kartalla ei ole Katuvalot-solmua" % nimi)
		return
	print("KATUVALOT %s: valaisimia %d" % [nimi, v._paat.size()])
	cam.global_position = kartta.to_global(at + Vector3(0, 1.75, 0) - suunta * 14.0)
	cam.look_at(kartta.to_global(at + Vector3(0, 2.6, 0) + suunta * 20.0))
	for k: Array in [["paiva", 13.0, false], ["ilta", 20.0, false], ["myohainen", 22.5, true], ["yo", 1.5, true], ["aamu", 6.0, false]]:
		_kello(k[1])
		for i in 30:
			await get_tree().process_frame
		var palaa: Array = v._valot.filter(func(s: SpotLight3D) -> bool: return s.is_visible_in_tree() and s.light_energy > 0.1)
		print("KATUVALOT %s %s klo %.1f: aurinko %.1f°, palaa %s, valoja lähellä %d" % [nimi, k[0], k[1], main._sun_elevation(k[1] * 60.0), v.visible, palaa.size()])
		if v.visible != k[2]:
			_vika("%s klo %.1f: valot %s" % [nimi, k[1], "palavat" if v.visible else "ovat sammuksissa"])
		if k[2] and palaa.size() < 3:
			_vika("%s klo %.1f: kameran lähellä vain %d valoa" % [nimi, k[1], palaa.size()])
		await _kuva("katu_%s_%s" % [nimi, k[0]])
	main.valo_ohitus = func() -> void: pass
	_kello(1.5)
	if v.visible:
		_vika("%s: valot palavat yögolfin oman valon aikana" % nimi)
	main.valo_ohitus = Callable()
	_kello(1.5)
	if not v.visible:
		_vika("%s: valot eivät syty yögolfin jälkeen" % nimi)
