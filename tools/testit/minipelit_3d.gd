extends Node3D
## 2D-peleistä 3D-lavastuksiksi muutetut minipelit (minilavastus.gd) ilman koko peliä: kuva jokaisesta vaiheesta ja tarkistus,
## että pelin kulku toimii (leima tarttuu).
## Hiidenportin kiipeily: main.gd:n kohtaus hiidenportti. Uintikilpailu: kohtaus uintikisa. Vessa ja huussi: vessa.tscn, pajatso: pajatso_kuvat.tscn, karhunkuvaus: karhukatko_kuvat.tscn, hedelmäpeli: hedelma_kuvat.tscn. Tiski: puhdas astia välähtää ja siirtyy kaappiin.
## Ajo: tools/testit/aja.sh tscn tools/testit/minipelit_3d.tscn [--peli=rakaleima,tiski]

const Pelit := {
	"rakaleima": preload("res://scripts/rakaleima_game.gd"),
	"tiski": preload("res://scripts/tiski_game.gd"),
}

var out := "user://minipelit_3d"
var vikoja := 0
var g: Node


func _ready() -> void:
	var pelit := Pelit.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			pelit = Array(a.trim_prefix("--peli=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	for p: String in pelit:
		g = Pelit[p].new()
		add_child(g)
		await _wait(0.5)
		await call("_" + p)
		if is_instance_valid(g):
			g.queue_free()
		await _wait(0.2)
	print("MINIPELIT3D %d vikaa" % vikoja)
	get_tree().quit()


func _rakaleima() -> void:
	g._raw = Vector2(960, 520)
	g._gaze = "away"
	g._gaze_t = 9.0
	await _wait(0.8)
	await _kuva("rakaleima_0_alku")
	g._gaze = "look"
	await _wait(0.6)
	await _kuva("rakaleima_1_katsoo")
	g._gaze = "away"
	g._gaze_t = 9.0
	g._raw = g._stamp_c()
	g.kostuta()
	await _wait(0.3)
	await _kuva("rakaleima_2_ylla")
	g._lmb = true
	await _wait(1.4)
	await _kuva("rakaleima_3_painaa")
	g._lmb = false
	g._release()
	_ok(g._phase == "peili", "rakaleima: kopio ei tarttunut (q %.2f)" % g._q)
	await _wait(0.6)
	await _kuva("rakaleima_4_peili")
	g._flip_marker = 0.5
	g.flip()
	await _wait(0.5)
	await _kuva("rakaleima_5_kaantaa")
	await _wait(1.0)
	await _kuva("rakaleima_6_oikein")


func _tiski() -> void:
	g.drunk = 0.0
	var n: int = g.dishes_left
	_ok(n > 0, "tiski: ei astioita")
	await _kuva("tiski_0_likainen")
	var suunta := 1
	for i in 60:
		if g._dirt <= 0.0:
			break
		g._scrub(suunta)
		suunta = -suunta
	await _wait(0.14)
	_ok(g._kiilsi, "tiski: puhdas astia ei välähtänyt")
	await _kuva("tiski_1_kiilto")
	await _wait(0.5)
	seed(3)
	g._lift()
	await _wait(0.2)
	await _kuva("tiski_2_nousee")
	await _wait(0.45)
	await _kuva("tiski_3_kaapissa")
	await _wait(1.2)
	_ok(g.washed + g.broken == 1 and g.dishes_left == n - 1, "tiski: pesty %d, rikki %d, jäljellä %d / %d" % [g.washed, g.broken, g.dishes_left, n])


func _ok(ehto: bool, selitys: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA %s" % selitys)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
