extends RefCounted
## Latausajan mittaus (`-- --ajastus`): vaiheen osien kestot lokiin, isot vaiheet tulostaa main.gd _ajastus. Selaimessa
## tools/testit/selainkaynnistys.py antaa lipun ja kerää rivit.

static var paalla := "--ajastus" in OS.get_cmdline_user_args()
static var _t := 0


static func alku() -> void:
	_t = Time.get_ticks_usec()


## Tulostaa edellisestä merkistä (tai alusta) kuluneen ajan.
static func osa(nimi: String) -> void:
	if not paalla:
		return
	var nyt := Time.get_ticks_usec()
	print("AJASTUS osa: %-34s %6.0f ms" % [nimi, (nyt - _t) / 1000.0])
	_t = nyt


static var _seurataan := false


## Pitkät ruudut lokiin: piirto erikseen (varjostimien käännös ja pinnat) ja koko ruutu.
static func seuraa_ruutuja() -> void:
	if not paalla or _seurataan:  # kentän uudelleenlataus ei kytke toista kertaa
		return
	_seurataan = true
	var a := [0, 0]
	var ennen := func() -> void:
		a[0] = Time.get_ticks_usec()
	var jalkeen := func() -> void:
		var nyt := Time.get_ticks_usec()
		if nyt - a[0] > 250000:
			print("AJASTUS ruutu: piirto %.0f ms, edellisestä piirrosta %.0f ms" % [(nyt - a[0]) / 1000.0, (a[0] - a[1]) / 1000.0])
		a[1] = nyt
	RenderingServer.frame_pre_draw.connect(ennen)
	RenderingServer.frame_post_draw.connect(jalkeen)
	(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(func() -> void:  # piirtopalvelimeen jäänyt skripti kaatoi moottorin sulkeutuessa
		RenderingServer.frame_pre_draw.disconnect(ennen)
		RenderingServer.frame_post_draw.disconnect(jalkeen))
