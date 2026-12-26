extends Node
## Uintikilpailun tasapaino ilman ruutua (scripts/uinti_malli.gd). Ajo: tools/testit/aja.sh tscn tools/testit/uinti_tasapaino.tscn
## Tasainen tahti ja ajoissa hengittäminen voittavat useimmiten, hosuminen ja hengityksen unohtaminen eivät.

const Malli := preload("res://scripts/uinti_malli.gd")


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var n := 60
	var r := {}
	for a: Array in [["tarkka", 0.03, 0.0, 1.0, 0.0], ["tavallinen", 0.13, -0.03, 0.8, 0.0], ["hidas", 0.09, 0.22, 1.0, 0.0], ["hosuja", 0.05, -0.32, 0.8, 0.0],
			["ei hengitä", 0.05, 0.0, 0.0, 0.0], ["humalassa", 0.12, 0.0, 0.6, 0.8]]:
		var s: Dictionary = Malli.simuloi(n, 500, a[1], a[2], a[3], a[4])
		r[a[0]] = s
		print("UT %-11s sijat %s, aika %.1f s (%.1f-%.1f), kakomisia %.1f, mahalaskuja %d" % [a[0], s.sijat, s.aika, s.paras, s.huonoin, s.kako / float(n), s.maha])
	_vaadi(r["tarkka"].sijat[0] >= n * 0.8, "tarkka voittaa useimmiten")
	_vaadi(r["tavallinen"].sijat[0] >= n * 0.25 and r["tavallinen"].sijat[0] <= n * 0.8, "tavallinen voittaa osan")
	_vaadi(r["hosuja"].sijat[0] <= n * 0.05, "näppäinten hakkaaminen ei voita")
	_vaadi(r["ei hengitä"].sijat[0] <= n * 0.1, "hengittämättä ei voita")
	_vaadi(r["tarkka"].paras > 21.0 and r["tarkka"].aika < 32.0, "ajat uskottavia (yli maailmanennätyksen)")
	print("UT simulointi %d ms" % (Time.get_ticks_msec() - t0))
	get_tree().quit()


func _vaadi(ok: bool, t: String) -> void:
	print(("UT OK " if ok else "TESTI VIKA uinti: ei toteudu: ") + t)
