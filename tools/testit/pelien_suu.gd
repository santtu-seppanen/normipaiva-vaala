extends Node3D
## Minipelien omat puhekuplat (V-558): puhujan suu liikkuu, kun kupla näkyy (Ilmeet.repliikki). Jokainen peli avataan
## yksin ilman kaupunkia, ja ensimmäisen repliikin ajalta mitataan suun suurin avaus. Kuva: puhujan kasvot, kun suu on auki.
## Ajo: tools/testit/aja.sh tscn tools/testit/pelien_suu.tscn [kansio] [--peli=tuppi|sotku|helikopteri|pitsa]

const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const RAJA := 0.15  # suun avauksen pienin huippu repliikin aikana

var _out := "user://pelien_suu"
var _vikoja := 0


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			vain = a.trim_prefix("--peli=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	if vain in ["", "tuppi"]:
		var anchor := Node3D.new()
		add_child(anchor)
		var g = load("res://scripts/tuppi_game.gd").new()
		g.anchor = anchor
		g.sun = sun
		g.lines = {"alku": ["No niin, istukaa pöytään. Nyt jaetaan korttia."]}
		var rasva = load("res://scripts/rasvanappi_game.gd")
		g.seats = [{"id": "pelaaja", "name": "Sinä", "look": Looks.player()}, {"id": "tero", "name": "Tero", "look": rasva.real_look("tero")},
			{"id": "katja", "name": "Katja", "look": rasva.real_look("katja")}, {"id": "timo", "name": "Timo", "look": rasva.real_look("timo")}]
		add_child(g)
		await _tutki("tuppi", func() -> Node3D: return g._chars[1])
		g.queue_free()
	if vain in ["", "sotku"]:
		var g = load("res://scripts/sotku_game.gd").new()
		add_child(g)
		await _ruutuja(5)
		g._sisar_t = 0.0
		g._sisar_line("Hyvin menee! Seuraava, olkaa hyvä.")
		await _tutki("sotku", func() -> Node3D: return g._sisar)
		g.queue_free()
	if vain in ["", "helikopteri"]:
		var g = load("res://scripts/helikopteri_game.gd").new()
		g.santtu_look = Mokki.SANTTU_LOOK
		add_child(g)
		await _tutki("helikopteri", func() -> Node3D: return g._sa.ch)
		g.queue_free()
	if vain in ["", "pitsa"]:
		var si = load("res://scripts/siitari_interior.gd").new()
		add_child(si)
		si.ensure_built()
		si.walker.visible = false
		await _ruutuja(5)
		var g = load("res://scripts/pitsa_game.gd").new()
		g.room = si
		si.add_child(g)
		await _tutki("pitsa", func() -> Node3D: return g._cook)
		si.queue_free()
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


func _tutki(nimi: String, puhuja: Callable) -> void:
	var c: Node3D = puhuja.call()
	var ilm: Node = c.get("ilmeet") if c != null else null
	if ilm == null:
		_vika("%s: puhujalla ei ole kasvoja" % nimi)
		return
	var suurin := 0.0
	var puhui := false
	var cam := Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	for i in 150:
		await get_tree().process_frame
		puhui = puhui or ilm.puhe_t > 0.0
		var a: float = ilm.arvo("suu_auki")
		if a > suurin + 0.05 and a > RAJA:
			suurin = a
			var p := c.to_global(c.bone_position("Head")) + Vector3(0, 0.05, 0)
			var pelin := get_viewport().get_camera_3d()
			await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, nimi])
			cam.current = true
			cam.look_at_from_position(p + c.global_basis * Vector3(0.25, 0.02, -1.0), p)
			await Ruutu.kuva(self, "%s/%s_kasvot.png" % [_out, nimi])
			if pelin != null:
				pelin.current = true
		suurin = maxf(suurin, a)
	cam.queue_free()
	print("SUU %s: puhe alkoi %s, suu aukesi enintään %.2f" % [nimi, puhui, suurin])
	if not puhui or suurin < RAJA:
		_vika("%s: suu ei liiku repliikin aikana (avaus %.2f)" % [nimi, suurin])


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame
