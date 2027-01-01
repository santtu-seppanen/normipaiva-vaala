extends RefCounted
## Liikennetötsä (oranssi muovikartio): neliön jalkalevy kumipohjineen, taitettu tyvi, kaksi valkoista heijastinraitaa ja avoin
## musta kärki. Sama malli kaikissa tempuissa (rikos/temput.gd, temppu_*.gd). Origo maassa levyn keskellä.

const B := preload("res://scripts/build.gd")
const ORANSSI := Color(1.0, 0.42, 0.05)
const RAIDAT := [[0.34, 0.5], [0.62, 0.74]]  # kartion korkeuden osuuksina
const LEVY := 0.025


## h = korkeus, r0 ja r1 = kartion säde tyvessä ja kärjessä, puoli = jalkalevyn puolikas.
static func luo(parent: Node3D, h := 0.48, r0 := 0.15, r1 := 0.032, puoli := 0.18) -> Node3D:
	var n := Node3D.new()
	n.name = "Totsa"
	parent.add_child(n)
	B.mesh(n, B.boxm(Vector3(puoli * 2.0, LEVY, puoli * 2.0)), Vector3(0, LEVY / 2.0, 0), ORANSSI.darkened(0.12))
	B.mesh(n, B.boxm(Vector3(puoli * 2.0 - 0.02, 0.004, puoli * 2.0 - 0.02)), Vector3(0, -0.001, 0), Color(0.07, 0.06, 0.06))
	var hk := h - LEVY
	B.mesh(n, B.cyl(r1, r0, hk, 32), Vector3(0, LEVY + hk / 2.0, 0), ORANSSI)
	B.mesh(n, B.cyl(r0 + 0.002, minf(r0 + 0.014, puoli - 0.004), 0.012, 32), Vector3(0, LEVY + 0.006, 0), ORANSSI.darkened(0.06))  # taite levyyn
	for band: Array in RAIDAT:
		var ra := lerpf(r0, r1, float(band[0])) + 0.003
		var rb := lerpf(r0, r1, float(band[1])) + 0.003
		B.mesh(n, B.cyl(rb, ra, (float(band[1]) - float(band[0])) * hk, 32), Vector3(0, LEVY + (float(band[0]) + float(band[1])) / 2.0 * hk, 0),
			Color(0.96, 0.96, 0.93))
	B.mesh(n, B.cyl(r1 + 0.004, r1 + 0.005, 0.02, 20), Vector3(0, h - 0.008, 0), Color(0.1, 0.09, 0.09))
	return n
