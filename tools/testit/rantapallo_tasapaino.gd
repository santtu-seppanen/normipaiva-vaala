extends Node
## Rantajalkapallon tasapaino ilman ruutua: sata ottelua, joissa tekoäly pelaa myös pelaajaa.
## Ajo: tools/testit/aja.sh tscn tools/testit/rantapallo_tasapaino.tscn

const Peli := preload("res://scripts/rantapallo_game.gd")


func _ready() -> void:
	var n := 100
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = Peli.simuloi(n, 3)
	print("RP %d ottelua, %d ms: voitot %d, maalit %d-%d, kesto %.0f s, kesken %d" % [n, Time.get_ticks_msec() - t0, r.voitot, r.omat, r.vieraat, r.aika, r.kesken])
	print("RP ottelua kohti: ulos %.1f, tolppa %.1f, potkut %s, puskut %s, lentopotkut %s, riistot %s, torjunnat %s" % [r.ulos / float(n), r.tolppa / float(n), r.potkut, r.puskut, r.lento, r.riistot, r.torjunnat])
	if r.kesken > 0:
		print("TESTI VIKA rantapallo: %d ottelua ei päättynyt" % r.kesken)
	if r.voitot < 40 or r.voitot > 80:
		print("TESTI VIKA rantapallo: tekoäly pelaajan paikalla voittaa %d %%, tavoite 40-80" % r.voitot)
	if r.aika < 30.0 or r.aika > 180.0:
		print("TESTI VIKA rantapallo: ottelu kestää %.0f s, tavoite 30-180" % r.aika)
	get_tree().quit()
