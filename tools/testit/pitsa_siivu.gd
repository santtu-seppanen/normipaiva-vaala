extends Node3D
## Pitsahaasteen siivu kädessä (V-256): siivu nousee vuoalta käteen, kärki käy suulla ja lyhenee haukku kerrallaan.
## Siitarin sali ilman kaupunkia. Kuvat pelin kamerasta ja lähikuvat edestä ja sivulta jokaisesta vaiheesta. Joka ruudussa
## mitataan siivun kärjen matka suuhun haukkaushetkellä, ja kuvien kohdalla käden läpimenot (Asento.solids).
## Ajo: NIVEL_LOKI=1 tools/testit/aja.sh tscn tools/testit/pitsa_siivu.tscn [kansio]

const Ruutu := preload("res://tools/testit/ruutu.gd")
const Asento := preload("res://tools/testit/asento.gd")
const SUU_RAJA := 0.05  # m siivun kärjestä suuhun haukatessa

var _out := "user://pitsa_siivu"
var _vikoja := 0
var _g: Node
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var si = load("res://scripts/siitari_interior.gd").new()
	add_child(si)
	si.ensure_built()
	si.walker.visible = false
	await _ruutuja(5)
	_g = load("res://scripts/pitsa_game.gd").new()
	_g.room = si
	si.add_child(_g)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	add_child(_cam)
	# Ruutu piirretään vain kuvia varten (kuten --nopea): sali on täynnä hahmoja.
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	while _g._phase == "alku":
		await get_tree().process_frame
	await _kuva("0_lepo")
	for i in 4:  # kolme palaa samasta siivusta ja toisen siivun kärki
		_g._mouth = 0.0
		_g._bite()
		var pienin := 9.0
		while _g._suuhun >= 0:
			pienin = minf(pienin, _karki().distance_to(_g._suu()))
			if _g._nosto > 0.9 and _g._nosto < 1.0:
				await _kuva("%d_suulla" % (i + 1))
			await get_tree().process_frame
		print("SIIVU haukku %d: kärki lähimmillään %.3f m suusta" % [i + 1, pienin])
		if pienin > SUU_RAJA:
			_vika("haukku %d: siivu jää %.3f m päähän suusta" % [i + 1, pienin])
		while _g._nosto > 0.0:
			await get_tree().process_frame
		await _ruutuja(3)
		await _kuva("%d_kadessa" % (i + 1))
	# Sankaritaulu voiton jälkeen: viisi polaroidia, viimeisenä pelaaja.
	si.set_pitsa_taulu(71.0, "Santtu", true)
	_cam.look_at_from_position(si.to_global(Vector3(3.0, 1.45, -si.HALF.y + 1.5)), si.to_global(Vector3(3.0, 1.4, -si.HALF.y)))
	_cam.current = true
	_g.visible = false
	await _ruutuja(3)
	await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("taulu.png"))
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


## Siivun ensimmäisen jäljellä olevan palan kärki maailmassa.
func _karki() -> Vector3:
	for k in 3:
		if _g._siivu_palat[k] != null:
			return _g._siivu.to_global(Vector3(0, 0, _g.RINGS[k] - _g.OTE_R))
	return Vector3.INF


func _kuva(nimi: String) -> void:
	_g.set_process(false)
	var me: Node3D = _g._me
	var n := Asento.solids(me, _g.room, 1.2)
	print("SIIVU %s: läpimenoja %d" % [nimi, n])
	if n > 0:
		_vika("%s: %d läpimenoa" % [nimi, n])
	await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, nimi])
	var p := me.to_global(me.bone_position("Head")) - Vector3(0, 0.12, 0)
	var pelin := get_viewport().get_camera_3d()
	_cam.current = true
	for s: Array in [["edesta", Vector3(0.1, 0.1, -1.1)], ["sivulta", Vector3(1.0, 0.1, -0.45)]]:
		_cam.look_at_from_position(p + me.global_basis * (s[1] as Vector3), p + me.global_basis * Vector3(0, 0, -0.1))
		await Ruutu.kuva(self, "%s/%s_%s.png" % [_out, nimi, s[0]])
	pelin.current = true
	_g.set_process(true)


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame
