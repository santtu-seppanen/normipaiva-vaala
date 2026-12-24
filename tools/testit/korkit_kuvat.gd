extends Control
## Korkkien kansikuvat (scripts/korkki_kuva.gd): kaikki merkit x tasot ja kultainen MM-korkki isona (korkit_iso.png,
## r 55) ja päiväkirjan koossa (korkit_pieni.png, r 32) paperin päällä.
## aja.sh tscn tools/testit/korkit_kuvat.tscn

const Korkit := preload("res://scripts/korkit.gd")
const KorkkiKuva := preload("res://scripts/korkki_kuva.gd")

var out := "user://korkit_kuvat"
var r := 110.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	size = Vector2(get_viewport().size)
	for pass_r in [55.0, 32.0]:
		r = pass_r
		queue_redraw()
		for i in 3:
			await load("res://tools/testit/ruutu.gd").piirra(self)
		get_viewport().get_texture().get_image().save_png(out.path_join("korkit_%s.png" % ("iso" if r > 50.0 else "pieni")))
	print("KORKIT kuvat %s" % out)
	get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.89, 0.8))
	var keys: Array = []
	for b in Korkit.BRANDS:
		for t in Korkit.TASOT:
			keys.append("%s:%s" % [b, t])
	keys.append("mmkorkki")
	var cols := 9 if r > 50.0 else 14
	var step := r * 2.55
	for i in keys.size():
		var c := Vector2(r * 1.4 + (i % cols) * step, r * 1.4 + (i / cols) * step)
		KorkkiKuva.draw_cap(self, c, r, keys[i])
