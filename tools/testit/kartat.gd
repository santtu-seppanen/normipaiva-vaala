extends Node
## Paperikartat avattaessa (V-624) ja Kajaanin pysäköidyt autot (V-623). Ajo: aja.sh scene kartat
## Tarkistaa: Kaisuan tila Neittävän kartalla, Kajaanin tarinan paikat näkyvissä heti avattaessa, autot eivät ajoradalla.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("KARTAT OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _piirrot(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _kuva(nimi: String) -> void:
	await _piirrot(4)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_%s.png" % nimi))


func _nakyvat() -> Array:
	var p = main._paper
	var r := Rect2(Vector2.ZERO, p._view.size)
	return p._vpois.filter(func(q: Array) -> bool: return r.has_point(p._vpx(q[1]))).map(func(q: Array) -> String: return q[0])


func run() -> void:
	main._note.visible = false
	main.mokki.ensure_built()
	main.walker_out.global_position = main.mokki.porch_pos(1.5)
	for i in 5:
		await get_tree().process_frame
	main.terva_merkitty = true
	main._paper.toggle()
	await _kuva("neittava")
	_ok("Kaisuan tila" in _nakyvat(), "Kaisuan tila Neittävän kartalla")
	main._paper.toggle()
	main._ensure_kajaani()
	main._enter_kajaani()
	for i in 20:
		await get_tree().process_frame
	main._paper.toggle()
	await _kuva("kajaani")
	var n := _nakyvat()
	print("KARTAT Kajaanissa näkyy %s" % [n])
	var paikat: Array = main._paper._vpois.filter(func(q: Array) -> bool: return q[3])
	var puuttuu: Array = paikat.map(func(q: Array) -> String: return q[0]).filter(func(t: String) -> bool: return not t in n)
	_ok(puuttuu.size() <= paikat.size() / 5, "tärkeät paikat näkyvissä avattaessa (puuttuu %s / %d)" % [puuttuu, paikat.size()])
	main._paper.toggle()
	var k: Node3D = main.kajaani
	_ok(k._ajoradalla(Vector2(-391, -569)) and k._ajoradalla(Vector2(-397, -573)), "Pohjolankadun autot ovat ajoradalla ja jäävät pois")
	print("KARTAT %s" % ("%d vikaa" % vikoja if vikoja > 0 else "kaikki kunnossa"))
