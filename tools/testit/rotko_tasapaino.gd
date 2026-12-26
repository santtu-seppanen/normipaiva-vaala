extends Node3D
## Hiidenportin kiipeilyn tasapaino ja reitit ilman ruutua (scripts/rotko_game.gd, hiidenportti_seina.gd).
## Ajo: tools/testit/aja.sh tscn tools/testit/rotko_tasapaino.tscn
## Tarkistaa, että jokaisesta jaksosta pääsee ylös ilman irtokiviä myös kesken jäävistä asennoista, ja simuloi nousuja
## eri taidoilla: tarkka pelaaja pääsee ylös lähes putoamatta, hutiloiva putoilee, mutta kukaan ei jää jumiin.

const Peli := preload("res://scripts/rotko_game.gd")
const Seina := preload("res://scripts/hiidenportti_seina.gd")


func _ready() -> void:
	var seina: Node3D = Seina.new()
	add_child(seina)
	_reitit(seina)
	var t0 := Time.get_ticks_msec()
	var n := 20
	for a: Array in [["tarkka", 0.95, 0.0], ["tavallinen", 0.7, 0.0], ["hutiloiva", 0.3, 0.0], ["humalassa", 0.7, 0.8]]:
		var r: Dictionary = Peli.simuloi(seina, n, 11, a[1], a[2])
		print("RK %-10s ylös %d/%d, ehjänä %d, putoamisia %.1f, aika %.0f s, siirtoja %.0f, lipsuja %.1f, ravistelua %.1f s" % [a[0], r.ylos, n, r.ehjana,
			r.putoamisia / float(n), r.aika / n, r.siirrot / float(n), r.lipsut / float(n), r.ravistus / n])
		if r.ylos < n:
			print("TESTI VIKA rotko: %s: %d nousua jäi kesken" % [a[0], n - r.ylos])
		if a[0] == "tarkka" and r.ehjana < n * 0.8:
			print("TESTI VIKA rotko: tarkka pelaaja putoaa liian usein (%d/%d ehjänä)" % [r.ehjana, n])
		if a[0] == "hutiloiva" and r.putoamisia < n * 0.5:
			print("TESTI VIKA rotko: hutiloiva ei putoa juuri koskaan (%.1f)" % (r.putoamisia / float(n)))
	print("RK simulointi %d ms" % (Time.get_ticks_msec() - t0))
	get_tree().quit()


## Kaikki käsiparit, joihin jaksossa voi päätyä, ja niistä reitti reunalle.
func _reitit(seina: Node3D) -> void:
	var g: Node3D = Peli.new()
	g.nopea = true
	seina.add_child(g)
	for k in Seina.JAKSOJA:
		g._hylly = k
		g._x = 0.0
		g._kadet = {"_l": -1, "_r": -1}
		g._vaihe = "hylly"
		var jono := [[-1, -1]]
		var nahty := {str([-1, -1]): true}
		var umpi := []
		var vahin := 999
		for i in g._otteet.size():
			pass
		while not jono.is_empty():
			var s: Array = jono.pop_front()
			g._kadet = {"_l": s[0], "_r": s[1]}
			g._vaihe = "seina" if s[0] >= 0 and s[1] >= 0 else "hylly"
			if g.reitti() < 0:
				umpi.append(s)
			var ul: Array = g.ulottuvat()
			vahin = mini(vahin, ul.size())
			for i: int in ul:
				if g._otteet[i].laji == Seina.REUNA:
					continue
				var u := s.duplicate()
				u[0 if g.kasi(i) == "_l" else 1] = i
				if not nahty.has(str(u)):
					nahty[str(u)] = true
					jono.append(u)
		print("RK jakso %d: %d asentoa, umpikujia %d, vähintään %d otetta ulottuvilla" % [k, nahty.size(), umpi.size(), vahin])
		# Umpikuja on vika vain, jos siihen joutuu ilman irtokiveä ja siitä ei pääse edes irtokiven kautta.
		for s: Array in umpi:
			g._kadet = {"_l": s[0], "_r": s[1]}
			g._vaihe = "seina" if s[0] >= 0 and s[1] >= 0 else "hylly"
			if g.reitti(false) < 0:
				print("TESTI VIKA rotko: jakso %d: ei reittiä asennosta %s, %s" % [k, _nimi(g, s[0]), _nimi(g, s[1])])
	g.free()


func _nimi(g: Node3D, i: int) -> String:
	if i < 0:
		return "-"
	var p: Vector3 = g._otteet[i].p
	return "(%.2f, %.2f)" % [p.x, p.y - g._hylly * Seina.JAKSO]
