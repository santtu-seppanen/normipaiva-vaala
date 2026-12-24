extends Node
## Juhannusvalssin TV-kuva (lava_game.gd _capture_tv, V-630): kuva syntyy, eikä peli jähmety sen aikana.
## Ajo: aja.sh scene juhannusvalssi

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main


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
	lg._start_dance("humppa")
	for i in 90:
		await get_tree().process_frame
	lg._t = lg.SONG * 0.5 - 0.3
	var pisin := 0
	var ed := Time.get_ticks_msec()
	var kuvattu := false
	for i in 240:
		await get_tree().process_frame
		var nyt := Time.get_ticks_msec()
		pisin = maxi(pisin, nyt - ed)
		ed = nyt
		if lg._tv_taken and not kuvattu:
			kuvattu = true
			await get_tree().process_frame
			await get_tree().process_frame
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot="):
					await Ruutu.kuva(self, a.substr(7).replace(".png", "_leikkaus.png"))
			ed = Time.get_ticks_msec()
	print("VALSSI pisin ruutu %d ms" % pisin)
	print(("VALSSI OK " if main._tv_shot != null else "TESTI VIKA ") + "TV-kuva otettu")
	print(("VALSSI OK " if pisin < 1200 else "TESTI VIKA ") + "ei jähmettymistä")
	print(("VALSSI OK " if get_viewport().get_camera_3d() == lg._cam and lg._layer.visible else "TESTI VIKA ") + "oma kamera takaisin")
	if main._tv_shot != null:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot="):
				main._tv_shot.get_image().save_png(a.substr(7).replace(".png", "_tv.png"))
