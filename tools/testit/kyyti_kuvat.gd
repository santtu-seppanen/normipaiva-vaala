extends Node3D
## Keisarin kyydin maisema, esteet ja hevonen (keisarin_maisema.gd, hevonen.gd) ilman pelimaailmaa. Kuvat: hevonen joka
## suunnasta ja ravin vaiheissa, tie pelin kameralla kohdittain, esteet läheltä, silta, kura, niitty ja ranta. Kaato: aisat
## seuraavat kallistuvia kiesejä, ja kaatuessa ylös nouseva aisa putoaa maahan.
## Ajo: tools/testit/aja.sh tscn tools/testit/kyyti_kuvat.tscn [-- --osa=hevonen|tie|esteet|kaato]

const Game := preload("res://scripts/keisarin_kyyti_game.gd")

var _out := "user://kyyti"
var g: CanvasLayer


func _ready() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var t0 := Time.get_ticks_msec()
	g = Game.new()
	g.auto = true
	add_child(g)
	print("KYYTI rakennus %d ms" % (Time.get_ticks_msec() - t0))
	for i in 40:
		await get_tree().process_frame
	g.set_hud(false)
	var hz: float = Game.HORSE_Z
	if osa in ["", "hevonen"]:
		for s: Array in [["sivu", Vector3(4.6, 1.5, -hz), Vector3(0, 1.15, -hz)], ["vasen", Vector3(-4.4, 1.6, -hz - 0.3), Vector3(0, 1.15, -hz - 0.3)], ["etu", Vector3(-1.9, 1.7, -hz - 4.0), Vector3(0, 1.3, -hz - 0.4)],
				["taka", Vector3(1.6, 2.0, -hz + 3.4), Vector3(0, 1.2, -hz)], ["paa", Vector3(-1.3, 2.0, -hz - 2.4), Vector3(0, 1.75, -hz - 1.25)], ["ylha", Vector3(0.6, 4.4, -hz + 1.6), Vector3(0, 1.3, -hz - 0.2)]]:
			await _kuva("hevonen_" + str(s[0]), s[1], s[2], 40.0)
	g.start_drive()
	g.auto = false
	if osa in ["", "hevonen"]:
		for k in 4:
			g.set_drive(12.0, 0.0, 4.4)
			g._trot = TAU * k / 8.0
			g.tick(0.0)
			await _kuva("ravi_%d" % k, Vector3(4.4, 1.2, -hz + 0.2), Vector3(0, 1.0, -hz), 40.0)
	if osa in ["", "tie"]:
		for s: Array in [["lahto", 4.0], ["metsa", 40.0], ["kura", 64.0], ["silta", 131.0], ["metsa2", 180.0], ["niitty", 236.0], ["ranta", 392.0], ["perilla", 411.0]]:
			g.set_drive(s[1], 0.0, 4.4)
			g.free_cam()
			g.tick(0.0)
			for i in 6:
				await get_tree().process_frame
			await _ota("tie_" + str(s[0]))
		for s: Array in [["silta_sivu", 134.0, Vector3(7.0, 2.6, -2.0), Vector3(0, 0, -7.5)], ["puro", 134.0, Vector3(0.5, 2.2, -7.2), Vector3(10.0, 0.0, -9.0)], ["kura_lahelta", 68.0, Vector3(1.6, 1.4, -1.0), Vector3(0, 0, -5.0)],
				["metsa_sivu", 40.0, Vector3(1.9, 1.8, -1.2), Vector3(9.0, 0.6, -6.0)], ["niitty_sivu", 246.0, Vector3(1.5, 2.2, 1.0), Vector3(-9.0, 0.9, -6.0)], ["laituri", 411.0, Vector3(-5.6, 2.4, -3.0), Vector3(1.2, 0.2, -13.0)],
				["ilmasta", 230.0, Vector3(0, 32.0, 26.0), Vector3(-3.0, 0, -22.0)]]:
			g.set_drive(s[1], 0.0, 4.4)
			g.tick(0.0)
			await _kuva(str(s[0]), s[2], s[3], 50.0)
	if osa in ["", "esteet"]:
		var nahty := {}
		for o: Dictionary in g.obstacles():
			var n := int(nahty.get(o.kind, 0))
			if n > 1:
				continue
			nahty[o.kind] = n + 1
			g.set_drive(float(o.z) - 9.0, 0.0, 4.4)
			g.tick(0.0)
			var p := Vector3(o.x, 0, -float(o.z))
			var alku: Vector3 = g.rig().position
			await _kuva("este_%s_%d" % [o.kind, n], p - alku + Vector3(0.5, 1.15, 1.7), p - alku + Vector3(0, 0.12, 0), 40.0)
	if osa in ["", "kaato"]:
		g.set_process(false)  # tick laskisi kallistuksen uudestaan vauhdista
		for s: Array in [["suora", "ajo", 0.0, 0.0], ["kallis_o", "ajo", 0.45, 0.0], ["raja_o", "ajo", 1.0, 0.0], ["raja_v", "ajo", -1.0, 0.0], ["kaatuu_o", "kaatui", 1.0, 0.14], ["kaatui_o", "kaatui", 1.0, 1.0], ["kaatui_v", "kaatui", -1.0, 1.0]]:
			g.set_drive(30.0, 0.0, 1.0)
			g._phase = s[1]
			g._tilt = s[2]
			g._pt = s[3]
			g._sync(0.0)
			for k: Array in [["taka", Vector3(-1.6, 2.7, 3.0), Vector3(0.1, 0.9, -1.8)], ["ylta", Vector3(0.0, 6.4, -1.2), Vector3(0, 0.6, -1.9)], ["sivu", Vector3(-4.6, 1.3, -1.8), Vector3(0, 0.9, -1.8)]]:
				await _kuva("kaato_%s_%s" % [s[0], k[0]], k[1], k[2], 45.0)
	print("TESTI valmis")
	get_tree().quit()


## Kuva kärryn suhteen annetusta paikasta.
func _kuva(nimi: String, paikka: Vector3, kohde: Vector3, fov: float) -> void:
	var o: Vector3 = g.rig().position
	g.set_cam(o + paikka, o + kohde)
	(g.cam() as Camera3D).fov = fov
	for i in 5:
		await get_tree().process_frame
	await _ota(nimi)
	(g.cam() as Camera3D).fov = 50.0


func _ota(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("kyyti_%s.png" % nimi))
