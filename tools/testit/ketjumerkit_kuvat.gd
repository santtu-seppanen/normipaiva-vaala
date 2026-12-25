extends Node3D
## Oikeiden ketjujen merkit (scripts/ketjumerkit.gd, docs/kyltit.md): merkit.png = kaikki suurina vierekkäin, esineet.png = merkit junien kyljissä,
## muovikassissa ja rollaattorin korissa. Ajo: tools/testit/aja.sh tscn tools/testit/ketjumerkit_kuvat.tscn (kuvat ajokansioon).

const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Juna := preload("res://scripts/train.gd")

const RIVIT := [["s-market"], ["anttila"], ["k-rauta"], ["enso", "tapiola_vaaka"], ["alko", "veikkaus_vaaka"], ["op", "tapiola", "ray", "apila"], ["anttila_a", "veikkaus", "k"], ["vr"]]
const KOKO := Vector2i(1500, 1750)

var _kansio := "user://"
var _cam := Camera3D.new()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			_kansio = arg
	get_window().size = KOKO
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.57, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.75
	add_child(we)
	var au := DirectionalLight3D.new()
	au.rotation_degrees = Vector3(-35, 25, 0)
	au.light_energy = 0.5
	add_child(au)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true
	var y := 0.0
	for rivi: Array in RIVIT:
		var h := 1.3 if rivi.size() > 2 else 0.95
		var x := 0.0
		var osat: Array[Node3D] = []
		for nimi: String in rivi:
			var k := Ketjumerkit.kotelo(self, nimi, h, {"merkki": 0.8 if rivi.size() > 2 else 0.62})
			var w: float = k.get_meta("width")
			k.position = Vector3(x + w / 2.0, y - h / 2.0, 0)
			x += w + 0.25
			osat.append(k)
		for k in osat:
			k.position.x -= (x - 0.25) / 2.0
		y -= h + 0.25
	await _kuva("merkit", Vector3(0, y / 2.0, 6), -y + 0.3)
	_esineet(Vector3(100, 0, 0))
	await _kuva("esineet", Vector3(100, 3.2, 30), 14.5)
	print("KETJUMERKIT OK")
	get_tree().quit()


## Junat kylki kameraan ylhäältä alas ja suurennettuina kassi ja rollaattorin kori.
func _esineet(o: Vector3) -> void:
	var y := 6.0
	for tee: Callable in [Juna.build_loco, Juna.build_diesel, Juna.build_coach]:
		var n := Node3D.new()
		add_child(n)
		tee.call(n)
		n.position = o + Vector3(-2.0, y, 0)
		n.rotation.y = -PI / 2.0
		y -= 4.4
	var kassi: Node3D = load("res://scripts/looks.gd").beer_bag()
	add_child(kassi)
	kassi.scale = Vector3.ONE * 5.0
	kassi.position = o + Vector3(-3.5, 1.2, 8)
	kassi.rotation.y = -PI / 2.0 + 0.5
	var mummot: Node = load("res://scripts/mummot.gd").new()
	var roll: Node3D = mummot._rollator()
	add_child(roll)
	roll.scale = Vector3.ONE * 4.5
	roll.position = o + Vector3(3.0, -4.0, 8)
	roll.rotation.y = 0.25
	mummot.free()


func _kuva(nimi: String, paikka: Vector3, korkeus: float) -> void:
	_cam.position = paikka
	_cam.size = korkeus
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var polku := _kansio.path_join(nimi + ".png")
	get_viewport().get_texture().get_image().save_png(polku)
	print("KUVA ", polku)
