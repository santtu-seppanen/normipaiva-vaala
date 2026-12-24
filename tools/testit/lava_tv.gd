extends Node
## Juhannusvalssin TV-kuva (lava_game.gd _capture_tv, V-630): kuva otetaan kesken rytmipelin, joten peli ei saa jähmettyä.
## Ajo: aja.sh scene lava_tv. Mittaa ruutujen välit kuvan ympärillä ja tallentaa TV-kuvan.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const RAJA_MS := 250  # tahti on noin 500 ms: tätä pidempi jumi vie iskun

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("LT OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func run() -> void:
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
	while main._weekday() != main.JUHANNUS_WD:
		main.day += 1
	main.clock_min = 22.0 * 60.0
	main._note.visible = false
	main._start_mopo()
	for i in 30:
		await get_tree().process_frame
	# Vaalan kartta aktiiviseksi: lava on sen lapsi, ja toinen kartta on pois prosessista (tanssi ei etenisi).
	var mt = main.mopo_trip
	mt.mopo.velocity = Vector3.ZERO
	mt.mopo.position = mt.vaala.lava_door + Vector3(0, 0.6, 0)
	mt.set_world("vaala")
	await get_tree().create_timer(2.0).timeout
	main._lava_start()
	var g = main._lava_game
	_ok(g.tv, "juhannuksena TV kuvaa")
	await get_tree().create_timer(4.0).timeout  # salin omat varjostimet ja hahmot valmiiksi
	g._start_dance("humppa")
	await get_tree().create_timer(3.0).timeout
	g._t = g.SONG * 0.5 - 1.5
	var pisin := {"ennen": 0, "kuva": 0}
	var t0 := Time.get_ticks_msec()
	var prev := t0
	var kuva_t := -1
	while Time.get_ticks_msec() - t0 < 12000 and (kuva_t < 0 or Time.get_ticks_msec() - kuva_t < 2500):
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		var k: String = "kuva" if g._tv_taken else "ennen"
		pisin[k] = maxi(pisin[k], now - prev)
		if g._tv_taken and kuva_t < 0:
			kuva_t = now
		prev = now
	print("LT pisin ruutu ennen kuvaa %d ms, kuvan aikana ja jälkeen %d ms" % [pisin.ennen, pisin.kuva])
	_ok(kuva_t > 0 and main._tv_shot != null, "TV-kuva otettiin")
	_ok(pisin.kuva < RAJA_MS, "tanssi ei jähmety kuvan ajaksi (%d ms)" % pisin.kuva)
	if shot != "":
		if main._tv_shot != null:
			(main._tv_shot as Texture2D).get_image().save_png(shot.replace(".png", "_tv.png"))
		await Ruutu.kuva(self, shot.replace(".png", "_peli.png"))
	print("LT valmis, vikoja %d" % vikoja)
