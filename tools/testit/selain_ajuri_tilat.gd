extends Node
## selain_mittaus.py:n ajuri: laiturilla ja pihalla tilat, jotka vaihtavat valon (ilta, yö, tulet, sade) tai asetuksen
## (laatu, näkyvyys). Montako varjostinta kukin tila käännättää kerralla, ja kauanko pisin ruutu kestää?
var m: Node
var mk: Node3D

func _r(nimi: String, n := 4) -> void:
	var osat := []
	var t0 := Time.get_ticks_msec()
	for i in n:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		osat.append(Time.get_ticks_msec() - t)
	print("MITTA %s: %d ms, pisin %d, ruudut %s" % [nimi, Time.get_ticks_msec() - t0, osat.max(), osat])

func _paikka(x: float, z: float, y: float, suunta: float) -> void:
	var w: Node3D = m.walker_out
	w.global_position = mk.to_global(Vector3(x, mk.h(x, z) + y, z))
	w.global_rotation.y = mk.global_rotation.y + suunta
	w.velocity = Vector3.ZERO
	w.activate_camera()

func _kierros(nimi: String) -> void:
	for k in 4:
		m.walker_out.global_rotation.y += TAU / 4.0
		await _r("%s, suunta %d" % [nimi, k], 3)

## Laatu vaihtuu erissä latausruudun takana (main.gd _vaihda_laatu): kesto ja pisin ruutu.
func _laatu(q: int) -> void:
	var t0 := Time.get_ticks_msec()
	var pisin := 0
	var ruutuja := 0
	while ruutuja < 4 or m._laatu_vaihtuu:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		pisin = maxi(pisin, Time.get_ticks_msec() - t)
		ruutuja += 1
	print("MITTA laatu %d: %d ms, pisin %d, ruutuja %d" % [q, Time.get_ticks_msec() - t0, pisin, ruutuja])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		await get_tree().process_frame
		m = get_tree().current_scene
		if m != null and "ladattu" in m and m.ladattu:
			break
	print("MITTA ladattu")
	await _r("alku", 6)
	get_tree().paused = false
	mk = m.mokki
	var d: Vector3 = mk.DOCK_LOCAL
	_paikka(d.x, d.z, 1.6, PI)
	await _kierros("laituri, aamu")
	mk.set_sauna_fire(true)
	await _kierros("saunan tuli")
	mk.set_tub_fire(true)
	await _kierros("paljun tuli")
	mk.nuotio_lisaa()
	await _kierros("nuotio")
	for t: float in [19.0, 22.0, 24.0]:
		m.clock_min = fmod(t, 24.0) * 60.0
		await _kierros("kello %d" % int(t))
	m.clock_min = 12.0 * 60.0
	await _r("takaisin päivään")
	mk.kaisua.rain_force = 1.0
	mk.kaisua.rain_amount = 1.0
	await _kierros("sade")
	mk.kaisua.rain_force = 0.0
	mk.kaisua.rain_amount = 0.0
	await _r("pouta")
	m._journal.open_at("reppu")
	await _r("reppu auki")
	m._journal.toggle()
	await _r("reppu kiinni")
	for q: int in [0, 1, 2, 3, 1]:
		Settings.set_v("quality", q)
		await _laatu(q)
		await _kierros("laadun %d jälkeen" % q)
	for v: int in [3, 0, 1]:
		Settings.set_v("view_distance", v)
		await _r("näkyvyys %d" % v)
	print("MITTA LOPPU")
