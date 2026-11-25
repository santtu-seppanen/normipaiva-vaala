extends Node3D
## Vertaa Vaalan kehyksen maastoa (vaala.gd h) mökin omaan maastoon (mokki.gd h) mökin ympärillä: näytteet mökin
## paikallisessa kehyksessä, korkeusero (vaala - mökki) ja koodi. Logiikkatesti, ei kuvia.
## Ajo: tools/testit/aja.sh --ei-kuvia tscn tools/testit/maastovertailu.tscn

const Vaala := preload("res://scripts/vaala.gd")
const Mokki := preload("res://scripts/mokki.gd")


func _ready() -> void:
	var v := Vaala.new()
	var c: Vector2 = Mokki.YARD_C
	print("MV vesi vaala %.2f, mökki rel %.2f, base %.2f" % [v.water_level, Mokki.water_y(), Mokki._base()])
	var off: float = v.h(c.x, c.y) - Mokki.h(0.0, -1.0)
	print("MV vaala h mökillä %.2f, mökki rel %.2f, off %.2f" % [v.h(c.x, c.y), Mokki.h(0, -1), off])
	for z in [-200, -120, -60, 0, 40, 80, 120, 200, 300]:
		var row := ""
		for x in [-560, -480, -400, -320, -240, -200, -120, -60, 0, 60, 200]:
			var m: Vector2 = Mokki.to_map2(Vector2(x, z))
			row += " %5.1f/%5.1f" % [v.h(m.x, m.y) - off, Mokki.h(x, z)]
		print("MV z=%4d" % z, row)
	var mp: Vector2 = Mokki.to_map2(Vector2(9, 60))
	print("MV Vaala koodi Likasella %d (vesi=%d), mökin vesi %d" % [v.code_at(mp.x, mp.y), v.WATER, Mokki.water_at(9, 60)])
	get_tree().quit()
