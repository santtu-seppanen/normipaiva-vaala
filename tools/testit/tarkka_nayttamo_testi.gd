extends Node3D
## Tarkka näyttämö (scripts/tarkka_nayttamo.gd) ilman koko peliä: näkyykö kohde taustan edessä, ja onko tausta saman värinen kuin
## suoraan kuvattuna? Taustakuvan väärä syvyys OpenGL:ssä peitti koko sidontapöydän (V-889), eikä `scene perho` huomannut sitä.
## Ajo (n. 10 s, aja kummallakin piirrolla): aja.sh tscn tools/testit/tarkka_nayttamo_testi.tscn, kuvat suora.png ja nayttamo.png.

const Nayttamo := preload("res://scripts/tarkka_nayttamo.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const PAIKKA := Vector3(4650, 0, 2500)  # Kajaanin paikka (main.gd KAJAANI_POS)
const VARI_RAJA := 0.05  # taustan värin suurin ero suoraan kuvaan (0–1)
## Kohteen punaiset laatikot: [paikka kamerasta (m), koko]. Pelien kaikki etäisyydet: käsi kasvojen edessä … pöydän takareuna.
const LAATIKOT := [[Vector3(-0.09, 0.03, -0.25), 0.04], [Vector3(0.0, 0.06, -0.6), 0.1], [Vector3(0.35, 0.16, -2.0), 0.3], [Vector3(-2.0, 1.0, -8.0), 1.2]]

var _vikoja := 0


func _ready() -> void:
	var ymparisto := WorldEnvironment.new()
	var y := Environment.new()
	y.background_mode = Environment.BG_COLOR
	y.background_color = Color(0.45, 0.65, 0.9)
	y.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	y.ambient_light_color = Color(0.7, 0.75, 0.8)
	y.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ymparisto.environment = y
	add_child(ymparisto)
	var valo := DirectionalLight3D.new()
	valo.rotation_degrees = Vector3(-40, 30, 0)
	add_child(valo)
	var paikka := Node3D.new()
	add_child(paikka)
	paikka.position = PAIKKA
	_laatikko(paikka, Vector3(3.0, -1.0, -14.0), 4.0, Color(0.2, 0.55, 0.25))  # taustalla: vihreä talo
	var kohde := Node3D.new()
	paikka.add_child(kohde)
	for l: Array in LAATIKOT:
		_laatikko(kohde, l[0], l[1], Color(0.85, 0.08, 0.05))
	var kamera := Camera3D.new()
	paikka.add_child(kamera)
	kamera.near = 0.05
	kamera.current = true
	var suora := await _kuva("suora")
	var n: Node = Nayttamo.new()
	add_child(n)
	n.avaa(kohde)
	var pelin := Camera3D.new()
	pelin.near = kamera.near
	n.lava.add_child(pelin)
	pelin.current = true
	var nayttamo := await _kuva("nayttamo")
	for l: Array in LAATIKOT:
		var p := kamera.unproject_position(kamera.to_global(l[0]))
		var c := nayttamo.get_pixelv(p)
		_ok(c.r > 0.3 and c.r > 2.5 * c.g and c.r > 2.5 * c.b, "laatikko %.2f m kamerasta näkyy taustan edessä: %s (suoraan %s)" % [-(l[0] as Vector3).z, c.to_html(false), suora.get_pixelv(p).to_html(false)])
	for q: Array in [["taivas", Vector2(1100, 60)], ["talo", kamera.unproject_position(kamera.to_global(Vector3(3.0, -1.0, -12.0)))]]:
		var a := suora.get_pixelv(q[1])
		var b := nayttamo.get_pixelv(q[1])
		var ero := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
		_ok(ero <= VARI_RAJA, "tausta, %s: %s, suoraan %s, ero %.3f" % [q[0], b.to_html(false), a.to_html(false), ero])
	n.sulje()
	await get_tree().process_frame
	_ok(kohde.get_parent() == paikka and not get_tree().root.disable_3d, "sulje: kohde palasi paikalleen ja pääikkunan 3D on päällä")
	print("TN valmis, vikoja ", _vikoja)
	get_tree().quit(mini(_vikoja, 1))


func _laatikko(vanhempi: Node3D, paikka: Vector3, koko: float, vari: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * koko
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	mi.material_override = m
	vanhempi.add_child(mi)
	mi.position = paikka


func _kuva(nimi: String) -> Image:
	for i in 4:
		await get_tree().process_frame
	await Ruutu.piirra(self)
	var im := get_viewport().get_texture().get_image()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):  # tulostekansio
			im.save_png("%s/%s.png" % [a, nimi])
	return im


func _ok(hyva: bool, teksti: String) -> void:
	print("TN OK " if hyva else "TESTI VIKA TN ", teksti)
	_vikoja += int(not hyva)
