extends Control
## Voittokourun kolikkokasa (scripts/kolikkokasa.gd): pudottaa 3, 12 ja 40 kolikkoa ja mittaa, että kaikki asettuvat kouruun,
## kasa kasvaa voiton mukaan, keko on loiva ja kolikoiden otto pienentää kasaa.
## Ajo: tools/testit/aja.sh tscn tools/testit/kolikkokasa.tscn

const Kolikkokasa := preload("res://scripts/kolikkokasa.gd")
const MAARAT := [3, 12, 40]

var _kasat: Array = []


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.13, 0.12))
	for k in _kasat:
		draw_rect(k.kouru.grow(4), Color(0.05, 0.05, 0.06))
		k.piirra(self)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var out := "user://kolikkokasa"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	var viat := 0
	for i in MAARAT.size():
		var k := Kolikkokasa.new()
		k.kouru = Rect2(80 + i * 380, 300, 320, 46)
		_kasat.append(k)
	var pudotettu := [0, 0, 0]
	for f in 60 * 8:
		for i in 3:
			if f % 4 == 0 and pudotettu[i] < MAARAT[i]:
				pudotettu[i] += 1
				_kasat[i].osuma(Vector2(_kasat[i].kouru.get_center().x + randf_range(-60, 60), 340), Vector2(randf_range(-60, 60), 500))
			_kasat[i].askel(1.0 / 60.0)
		if f == 40 or f == 60 * 8 - 1:
			queue_redraw()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/kolikot_%s.png" % [out, "putoaa" if f == 40 else "kasa"])
	var ylin := []
	for i in 3:
		var k = _kasat[i]
		var h: Array = Array(k._korkeus)
		var jyrkin := 0
		for s in h.size() - 1:
			jyrkin = maxi(jyrkin, absi(h[s] - h[s + 1]))
		ylin.append(h.max())
		print("KOLIKOT %d: asettunut %d, ilmassa %d, sarakkeet %s, jyrkin porras %d, korkeus %.0f px / kouru %.0f px" % [MAARAT[i], k._lepo.size(), k._pomput.size(), h, jyrkin,
			h.max() * Kolikkokasa.PAKSUUS + k.sade, k.kouru.size.y])
		if k._lepo.size() != MAARAT[i] or not k._pomput.is_empty() or jyrkin > 2:  # kasa valuu, kun naapuri on kaksi matalampi
			viat += 1
			print("TESTI VIKA kasa %d ei asettunut" % MAARAT[i])
	if not (ylin[0] <= ylin[1] and ylin[1] < ylin[2]):
		viat += 1
		print("TESTI VIKA kasa ei kasva voiton mukaan %s" % [ylin])
	_kasat[2].maara(5)
	if _kasat[2]._lepo.size() != 5 or Array(_kasat[2]._korkeus).reduce(func(a: int, b: int) -> int: return a + b, 0) != 5:
		viat += 1
		print("TESTI VIKA kolikoiden otto")
	print("KOLIKOT %d vikaa" % viat)
	get_tree().quit()
