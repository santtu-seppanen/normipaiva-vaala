extends Node
## Juhannusvalssin TV-kuva (lava_game.gd _capture_tv, V-630): kuva syntyy, eikä peli jähmety sen aikana.
## Jähmettyminen = kuvanoton ruutu kestää yli kaksi kertaa tanssin tavallisen ruudun (mediaani) ja JUMI ms päälle. Ohjelmistopiirrolla
## tavallinenkin ruutu vie 0,5–1,1 s, joten kiinteä raja mittaisi koneen piirtoa eikä peliä. Koko tanssissa sallitaan yksittäinen
## hidas ruutu (varjostin kääntyy, kun jokin tulee ensi kerran kuvaan): kolme kertaa tavallinen ja JUMI_TANSSI ms päälle.
## Ajo: aja.sh scene juhannusvalssi [--nopea = lataus ilman piirtoa; tanssi piirretään aina]

const Ruutu := preload("res://tools/testit/ruutu.gd")

const JUMI := 700
const JUMI_TANSSI := 2500

var main
var _ajat: Array[int] = []  # jokaisen ruudun kesto (ms), kun mittaus on päällä
var _ed := 0


func _process(_delta: float) -> void:
	var nyt := Time.get_ticks_msec()
	if _ed > 0:
		_ajat.append(nyt - _ed)
		_ed = nyt


func run() -> void:
	main._note.visible = false
	main.day = 5
	main.clock_min = 21.5 * 60.0
	main._start_mopo()
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.lava_door + Vector3(0, 0.6, 0)
	for i in 30:
		await get_tree().process_frame
	main._enter_lava(true)
	for i in 60:
		await get_tree().process_frame
	var lg = main._lava_game
	print("VALSSI tv %s" % lg.tv)
	lg.tv = true
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	lg._start_dance("humppa")
	for i in 90:
		await get_tree().process_frame
	lg._t = lg.SONG * 0.5 - 0.3
	_ed = Time.get_ticks_msec()
	var otto := -1  # mittauksen ruutu, jossa kuvanotto alkoi
	var leikkaus: Image = null
	for i in 240:
		await get_tree().process_frame
		if lg._tv_taken and otto < 0:
			otto = _ajat.size()
			await get_tree().process_frame
			await get_tree().process_frame
			leikkaus = await Ruutu.otos(self)
	_ed = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and leikkaus != null:
			leikkaus.save_png(a.substr(7).replace(".png", "_leikkaus.png"))
	var jarj := _ajat.duplicate()
	jarj.sort()
	var tavallinen: int = jarj[jarj.size() / 2]
	var oton: Array = _ajat.slice(maxi(0, otto - 2), otto + 14)
	print("VALSSI ruutuja %d, tavallinen %d ms, kuvanotossa pisin %d ms, koko tanssissa pisin %d ms" % [_ajat.size(), tavallinen, oton.max(), jarj[-1]])
	print(("VALSSI OK " if main._tv_shot != null else "TESTI VIKA ") + "TV-kuva otettu")
	print(("VALSSI OK " if otto >= 0 and oton.max() < 2 * tavallinen + JUMI else "TESTI VIKA ") + "ei jähmettymistä kuvanotossa")
	print(("VALSSI OK " if jarj[-1] < 3 * tavallinen + JUMI_TANSSI else "TESTI VIKA ") + "ei jähmettymistä tanssin aikana")
	print(("VALSSI OK " if get_viewport().get_camera_3d() == lg._cam and lg._layer.visible else "TESTI VIKA ") + "oma kamera takaisin")
	if main._tv_shot != null:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot="):
				main._tv_shot.get_image().save_png(a.substr(7).replace(".png", "_tv.png"))
