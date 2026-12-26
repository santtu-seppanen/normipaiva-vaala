extends Node
## Piirtää ATK-luokan mikron (scripts/mikro386.gd) painokuvat: näppäinten merkit saman näppäintaulukon mukaan ja tarrat (merkkikilvet,
## levykkeen etiketti, turbopaneelin tekstit). Ajo: godot --path . tools/atk_taide.tscn; sitten godot --headless --path . --import

const M := preload("res://scripts/mikro386.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ruutu := preload("res://scripts/atk_ruutu.gd")
const PX := 96.0  # kuvapistettä näppäinväliä kohden
const VAALEA := Color(0.845, 0.820, 0.735)
const TUMMA := Color(0.640, 0.612, 0.535)
const MUSTE := Color(0.11, 0.11, 0.12)

var _c: Control
var _f: Font


func _ready() -> void:
	RenderingServer.render_loop_enabled = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/atk"))
	_f = Kyltit.fontti()
	await _tee("res://assets/atk/nappaimet.png", M.NAPPIS_U * PX, _nappaimet, false)
	await _tee("res://assets/atk/tarrat.png", Vector2(1024, 512), _tarrat, true)
	# Naapurien kuvaruudut: Eino kirjoittaa, kirje ja luvaton pasianssi
	for q: Array in [["eino", "eeeiinnoo", false], ["kirje", "Hei Helena!", false], ["pasianssi", "", true]]:
		var n := Ruutu.nakyma(self)
		var r: Control = n.ruutu
		r.tila = "tyopoyta"
		r.auki = not q[2]
		r.pasianssi = q[2]
		r.teksti = q[1]
		r.ikkuna.position = Vector2(170, 120)
		r.osoitin = Vector2(420, 300)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var k: Image = n.vp.get_texture().get_image()
		k.convert(Image.FORMAT_RGB8)
		k.resize(640, 480, Image.INTERPOLATE_LANCZOS)
		print("atk_taide: ruutu ", q[0], " ", error_string(k.save_png("res://assets/atk/ruutu_%s.png" % q[0])))
		n.vp.queue_free()
	get_tree().quit()


func _tee(polku: String, koko: Vector2, piirto: Callable, lapikuultava: bool) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(koko * 2.0)
	vp.transparent_bg = lapikuultava
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_2d = Viewport.MSAA_4X
	add_child(vp)
	_c = Control.new()
	_c.size = koko * 2.0
	_c.draw.connect(piirto)
	vp.add_child(_c)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var k := vp.get_texture().get_image()
	k.convert(Image.FORMAT_RGBA8 if lapikuultava else Image.FORMAT_RGB8)
	k.resize(int(koko.x), int(koko.y), Image.INTERPOLATE_LANCZOS)
	print("atk_taide: ", polku, " ", k.get_size(), " ", error_string(k.save_png(polku)))
	vp.queue_free()


## Teksti, jonka isojen kirjainten vasen yläkulma on p (kahdennetussa kuvassa).
func _teksti(p: Vector2, t: String, koko: float, vari: Color, tasaus := HORIZONTAL_ALIGNMENT_LEFT, lev := -1.0) -> void:
	var s := int(koko * 2.0)
	_c.draw_string(_f, p * 2.0 + Vector2(0, s * 0.74), t, tasaus, lev * 2.0 if lev > 0.0 else -1.0, s, vari)


func _nappaimet() -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, _c.size), VAALEA)
	for q: Array in M.nappaimet():
		var r := Rect2(q[1] * PX, q[2] * PX, q[3] * PX, q[4] * PX)
		var pohja := TUMMA if q[7] == 1 else VAALEA
		_c.draw_rect(Rect2(r.position * 2.0, r.size * 2.0), pohja)
		var teksti: String = q[5]
		var yla: String = q[6]
		var p := r.position + Vector2(20, 18)
		if q[0] == "ENTER" and teksti == "":
			continue
		if teksti in ["↑", "↓", "←", "→"]:
			var c := (r.position + Vector2(38, 40)) * 2.0
			var d: Vector2 = {"↑": Vector2.UP, "↓": Vector2.DOWN, "←": Vector2.LEFT, "→": Vector2.RIGHT}[teksti]
			var s := d.orthogonal()
			_c.draw_line(c - d * 26.0, c + d * 16.0, MUSTE, 6.0)
			_c.draw_colored_polygon(PackedVector2Array([c + d * 32.0, c + d * 6.0 + s * 15.0, c + d * 6.0 - s * 15.0]), MUSTE)
		elif q[0] == "BACK":
			var c := (r.position + Vector2(24, 34)) * 2.0
			_c.draw_line(c + Vector2(16, 0), c + Vector2(110, 0), MUSTE, 6.0)
			_c.draw_colored_polygon(PackedVector2Array([c, c + Vector2(26, 15), c + Vector2(26, -15)]), MUSTE)
		elif yla != "":
			_teksti(p, yla, 25, MUSTE)
			_teksti(p + Vector2(0, 32), teksti, 27, MUSTE)
			if q[0] in ["2", "3", "4", "7", "8", "9", "0", "+"]:  # AltGr-merkit oikeassa alakulmassa
				_teksti(p + Vector2(34, 32), {"2": "@", "3": "£", "4": "$", "7": "{", "8": "[", "9": "]", "0": "}", "+": "\\"}[q[0]], 23, Color(0.12, 0.16, 0.42))
		elif teksti.length() == 1 and q[7] == 0 or q[0] in ["N/", "N*", "N-", "N+"]:
			_teksti(p, teksti, 36, MUSTE)
		else:
			var i := 0
			for rivi in teksti.split("\n"):
				_teksti(p + Vector2(-3, 2 + i * 21), rivi, 18.5, MUSTE)
				i += 1


func _ruutu(r: Rect2, vari: Color) -> void:
	_c.draw_rect(Rect2(r.position * 2.0, r.size * 2.0), vari)


func _tarrat() -> void:
	# Näytön merkki: harjattu alumiinikilpi, jossa tekstit
	var n: Rect2 = M.TARRAT.naytto
	_ruutu(n, Color(0.60, 0.61, 0.62))
	_ruutu(n.grow(-4), Color(0.80, 0.81, 0.82))
	_teksti(n.position + Vector2(18, 12), "KAINUU-DATA", 36, Color(0.10, 0.14, 0.34))
	_teksti(n.position + Vector2(320, 20), "SVGA 14", 24, Color(0.25, 0.25, 0.28))
	var t: Rect2 = M.TARRAT.torni
	_ruutu(t, Color(0.60, 0.61, 0.62))
	_ruutu(t.grow(-4), Color(0.80, 0.81, 0.82))
	_teksti(t.position + Vector2(16, 18), "KAINUU-DATA", 36, Color(0.10, 0.14, 0.34))
	_ruutu(Rect2(t.position + Vector2(306, 12), Vector2(144, 52)), Color(0.72, 0.10, 0.08))
	_teksti(t.position + Vector2(318, 21), "386 DX", 34, Color(0.97, 0.96, 0.92))
	var u: Rect2 = M.TARRAT.turbo
	_teksti(u.position + Vector2(4, 14), "TURBO", 26, MUSTE)
	_teksti(u.position + Vector2(112, 14), "RESET", 26, MUSTE)
	# Levykkeen etiketti: sininen otsikkopalkki, viivat ja käsiala
	var l: Rect2 = M.TARRAT.levyke
	_ruutu(l, Color(0.95, 0.945, 0.92))
	_ruutu(Rect2(l.position, Vector2(l.size.x, 62)), Color(0.16, 0.30, 0.62))
	_teksti(l.position + Vector2(18, 16), "KIRJASTON ATK-KURSSI", 27, Color(0.97, 0.97, 0.95))
	for i in 5:
		_ruutu(Rect2(l.position + Vector2(18, 122 + i * 46), Vector2(l.size.x - 36, 2)), Color(0.55, 0.66, 0.84))
	var kasi := Kyltit.fontti("kasin")
	var s := Color(0.10, 0.12, 0.40)
	_c.draw_string(kasi, (l.position + Vector2(26, 114)) * 2.0, "Harjoituslevyke 3", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, s)
	_c.draw_string(kasi, (l.position + Vector2(26, 160)) * 2.0, "Älä vie kotiin!", HORIZONTAL_ALIGNMENT_LEFT, -1, 72, s)
	_c.draw_string(kasi, (l.position + Vector2(26, 252)) * 2.0, "T: Raija", HORIZONTAL_ALIGNMENT_LEFT, -1, 72, s)
	_teksti(l.position + Vector2(286, 268), "HD 1.44 Mt", 23, Color(0.25, 0.25, 0.3))
