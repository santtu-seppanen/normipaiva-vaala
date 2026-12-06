extends Node
## Alkuvideo (scripts/alkuvideo.gd): kuvat jokaisesta ruudusta (alku ja loppu) kiinteällä ajalla, latauksen tila
## (palkki, nimiruutu odottaa latausta) ja ohitus. --video: koko video kulkee omalla ajallaan ja lataus "valmistuu"
## 6 s kohdalla (aja.sh --video tscn tekee .avi:n).
## Ajo: tools/testit/aja.sh tscn tools/testit/alkuvideo_kuvat.tscn   (video: aja.sh --video tscn ...)

const Alkuvideo := preload("res://scripts/alkuvideo.gd")

var out := "user://alkuvideo"
var _vikoja := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	if "--video" in args or Engine.get_write_movie_path() != "":
		_video.call_deferred()
	else:
		_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("ALKUVIDEO kuva " + out + "/" + name + ".png")


func _vika(s: String) -> void:
	_vikoja += 1
	print("ALKUVIDEO VIKA: " + s)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var v: Node = Alkuvideo.new()
	add_child(v)
	v.progress("Puut", 0.45)
	var i := 0
	for sh in Alkuvideo.SHOTS:
		var s0: float = Alkuvideo.shot_start(sh.id)
		for frac in [0.25, 0.75]:
			v.fixed_t = s0 + sh.dur * frac
			await _frames(3)
			await _shot("%02d_%s_%d" % [i, sh.id, int(frac * 100)])
		i += 1
	# Rappukäytävän ovi paukahtaa (3,9 s), koppi ennen Santun vastausta (1,5 s), piha Santun kupla (5 s).
	for e in [["rappu", 4.0], ["koppi", 1.5], ["piha", 5.0], ["vaimo", 2.5]]:
		v.fixed_t = Alkuvideo.shot_start(e[0]) + e[1]
		await _frames(3)
		await _shot("hetki_%s_%s" % [e[0], str(e[1]).replace(".", "_")])
	# Lataus kesken: nimiruutu odottaa.
	v.fixed_t = -1.0
	v.t = Alkuvideo.total() - 0.5
	await _frames(40)
	if v.is_done() or not is_instance_valid(v):
		_vika("video päättyi ennen latausta")
	await _shot("odottaa_latausta")
	if v.t > Alkuvideo.total():
		_vika("aika kulki nimiruudun yli ennen latausta: %.2f" % v.t)
	var fin := [false]
	v.finished.connect(func() -> void: fin[0] = true)
	v.set_loaded()
	await _frames(5)
	await _shot("ladattu_ohita")
	var t0 := Time.get_ticks_msec()
	while not fin[0] and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	if not fin[0]:
		_vika("finished ei tullut latauksen jälkeen")
	# Ohitus ennen latausta hyppää nimiruutuun, latauksen jälkeen päättää.
	var v2: Node = Alkuvideo.new()
	add_child(v2)
	await _frames(3)
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(3)
	if v2.t < Alkuvideo.shot_start("nimi"):
		_vika("ohitus ennen latausta ei hypännyt nimiruutuun (t %.2f)" % v2.t)
	var fin2 := [false]
	v2.finished.connect(func() -> void: fin2[0] = true)
	v2.set_loaded()
	t0 = Time.get_ticks_msec()
	while not fin2[0] and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	if not fin2[0]:
		_vika("ohitettu video ei päättynyt latauksen valmistuttua")
	print("ALKUVIDEO valmis, vikoja %d" % _vikoja)
	get_tree().quit()


func _video() -> void:
	var v: Node = Alkuvideo.new()
	add_child(v)
	var steps := [["Pelaaja", 0.05], ["Maasto", 0.2], ["Puut", 0.45], ["Tiet", 0.7], ["Mökki", 0.9]]
	var t0 := 0.0
	var fin := [false]
	v.finished.connect(func() -> void: fin[0] = true)
	while not fin[0]:
		await get_tree().process_frame
		t0 += get_process_delta_time()
		for s in steps:
			if t0 > s[1] * 6.0:
				v.progress(s[0], s[1])
		if t0 > 6.0 and not v.loaded:
			v.set_loaded()
		if t0 > 120.0:
			break
	get_tree().quit()
