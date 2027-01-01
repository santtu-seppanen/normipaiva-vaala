extends Node
## Laskee ilman maailmaa, kuinka suuri osa talon pohjasta jää harja- ja aumakaton osien (raystaat.gd siivet) ulkopuolelle. Loput saavat
## tasakaton (raystaat.gd katot), joten aukkoa ei jää, mutta iso tasainen osa keskellä harjakattoa on merkki huonosta jaosta.
## Aineistot: Vaala, Neittävä ja Kajaani (laserista harjakattoiset talot). Ajo: godot --headless --path . tools/testit/kattopohjat.tscn

const Raystaat := preload("res://scripts/raystaat.gd")
const AINEISTOT := ["res://assets/vaala/yksi/tie.json", "res://assets/vaala/neittava/tie.json", "res://assets/kajaani/kartta.json"]
const RAJA := 0.12  # osuus pohjan alasta


func _ready() -> void:
	var viat := 0
	for polku: String in AINEISTOT:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(polku))
		var n := 0
		var osina := 0
		var pala := 0.0
		for bd: Dictionary in data.buildings:
			if not str(bd.get("lroof", "")) in ["gable", "hip"]:
				continue
			var pts := PackedVector2Array()
			for q: Array in bd.pts:
				pts.append(Vector2(q[0], q[1]))
			var obb := Raystaat.suunnattu(pts)
			if bd.get("lrd") != null and absf(Vector2(bd.lrd[0], bd.lrd[1]).dot(obb.ax)) < 0.7:  # kuten vaala.gd: harja lyhyen sivun suuntaan
				obb = {"center": obb.center, "size": Vector2(obb.size.y, obb.size.x), "angle": float(obb.angle) + PI / 2.0, "ax": obb.ay, "ay": -(obb.ax as Vector2)}
			n += 1
			for auma: bool in [false, true]:
				var osat: Array = Raystaat.siivet(pts, obb, auma)
				if osat.is_empty():
					continue
				osina += 1 if osat.size() > 1 and not auma else 0
				var ala := 0.0
				for p: PackedVector2Array in Raystaat.avoimet(pts, osat):
					ala += absf(Raystaat.pinta_ala(p))
				pala += ala
				if ala > RAJA * absf(Raystaat.pinta_ala(pts)):
					viat += 1
					print("TESTI VIKA %s talo %s%s: %.1f m2 tasakattoa harjakaton keskellä, osia %d, pohja %d pistettä" % [polku.get_slice("/", 4), bd.id, " (auma)" if auma else "", ala, osat.size(), pts.size()])
		print("KATTOPOHJAT %s: %d harjakattoista, %d osista koottua, tasakatolla paikattu %.0f m2" % [polku, n, osina, pala / 2.0])
	print("TESTI valmis, vikoja %d" % viat)
	get_tree().quit(1 if viat > 0 else 0)
