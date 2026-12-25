extends Node3D
## Ammunnan makuu- ja pystyasento (rk_ammunta_game.gd) ilman pelin kulkua: poskituki (silmä tähtäyslinjalla), läpimenot ja
## lähikuvat päästä ja perästä.
## Ajo: tools/testit/aja.sh tscn tools/testit/ammunta_asento.tscn

const Game := preload("res://scripts/rk_ammunta_game.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var out := "user://ammunta_asento"
var vikoja := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _ok(ehto: bool, teksti: String) -> void:
	print(("AA OK " if ehto else "TESTI VIKA ") + teksti)
	if not ehto:
		vikoja += 1


func _run() -> void:
	var g: CanvasLayer = Game.new()
	g.auto = true
	g.alone = true
	add_child(g)
	g._uniform = true
	g._wear_muffs = true
	g._spawn(g.role)
	for i in 10:
		await get_tree().process_frame
	for asento: String in ["makuu", "pysty"]:
		for r: String in ["a1", "a2", "a3", g.role]:
			if asento == "makuu":
				g._prone(r)
			else:
				g._standing(r)
		for i in 5:
			await get_tree().process_frame
		for r: String in ["a1", "a2", "a3", g.role]:
			var ch: Node3D = g._people[r]
			var gun: Node3D = g._guns[r]
			var ero: Vector3 = gun.to_local(Sotilas.silma(ch)) - gun.to_local(gun.get_meta("silma"))
			_ok(ero.length() < 0.03, "%s %s: silmä %.3f m tähtäyslinjasta, kiväärin suunnassa %s, nivelkorjauksia %d" % [asento, r, ero.length(),
				ero.snapped(Vector3.ONE * 0.001), ch.nivel_korjaukset])
			var n: int = Asento.solids(ch, g._stage, 2.0)
			_ok(n == 0, "%s %s: läpimenoja %d" % [asento, r, n])
		var p: Vector3 = Sotilas.silma(g._people[g.role])
		var i := 0
		for v: Vector3 in [Vector3(0.9, 0.1, 0.1), Vector3(-0.9, 0.15, -0.1), Vector3(0.25, 0.25, -1.0), Vector3(0.05, 1.0, 0.15), Vector3(1.6, 0.7, 1.4)]:
			g._cam_eye = p + v
			g._cam_look = p + Vector3(0, -0.05, 0.05)
			g._cam_fov = 40.0
			g._cam_mode = "testi"
			for k in 4:
				await get_tree().process_frame
			await Ruutu.kuva(self, out.path_join("%s_%d.png" % [asento, i]))
			i += 1
	print("AA valmis, vikoja %d" % vikoja)
	get_tree().quit()
