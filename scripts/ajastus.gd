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


## Pitkät ruudut lokiin: piirto erikseen (varjostimien käännös ja pinnat) ja koko ruutu.
static func seuraa_ruutuja() -> void:
	if not paalla:
		return
	var a := [0, 0]
	RenderingServer.frame_pre_draw.connect(func() -> void:
		a[0] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		var nyt := Time.get_ticks_usec()
		if nyt - a[0] > 250000:
			print("AJASTUS ruutu: piirto %.0f ms, edellisestä piirrosta %.0f ms" % [(nyt - a[0]) / 1000.0, (a[0] - a[1]) / 1000.0])
		a[1] = nyt)
