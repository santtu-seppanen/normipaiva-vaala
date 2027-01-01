extends RefCounted
## Vaalan hautausmaan siunauskappeli rallireitin varrella (Kajaanintie, OSM 178199668; ralli_maailma.gd). Ulkonäkö Commons-kuvasta
## Vaala_cemetery_chapel.JPG (2011, CC0): tumma hirsiseinä, jyrkkä ruskea peltikatto valkoisin otsalaudoin, metrin matalampi kuisti
## valkoisine säleikköineen, lasiovi ja kolme ristin muotoista ikkunaa. Mitat laserista 2022 (R4334G1): harja 7,98 m, kaltevuus
## 52,2°, kuistin harja 6,98 m, pohjoispään siipi 3,5 m. Hautarivit, hiekkapiha ja parkkipaikka ilmakuvasta 2010. Siiven julkisivu
## on arvio (ei näy kuvassa). Akselit: +Z kuistin suuntaan (tielle), +X itään, x = 0 harjan alla, y = 0 maassa.

const B := preload("res://scripts/build.gd")
const PAIKKA := Vector2(11069.87, -6761.99)  # harjan alla, kartan kehys
const ETU := Vector2(-0.191, 0.982)
const HARJA := 7.98
const KUISTI_HARJA := 6.98
const TAN := 1.289
const SEINA_X := 3.65
const TAKA := -6.9
const EDESSA := 4.9
const KUISTI_Z := 7.55
const LATTIA := 0.25
const VALK := Color(0.93, 0.93, 0.9)
const KATTO := Color(0.45, 0.335, 0.27)
const HIRSI := Color(0.2, 0.115, 0.07)
const SAUMA := Color(0.075, 0.045, 0.03)
const LASI := Color(0.1, 0.12, 0.15)
const RIVIT := [[11010.2, -6766.5, 11049.3, -6758.2], [11044.0, -6752.7, 11053.5, -6750.7], [11080.0, -6744.4, 11114.0, -6737.3],
	[11082.7, -6759.8, 11093.5, -6757.0], [11016.0, -6796.5, 11042.0, -6790.7], [11041.0, -6805.7, 11057.7, -6802.7],
	[11018.5, -6821.0, 11032.0, -6817.0], [11049.0, -6814.4, 11058.5, -6812.0], [11031.0, -6826.5, 11057.7, -6820.7],
	[11026.0, -6835.0, 11052.7, -6829.4], [11096.0, -6820.0, 11141.0, -6810.7], [11096.0, -6812.8, 11132.7, -6805.0],
	[11105.0, -6792.0, 11114.0, -6790.7]]  # hautakivirivit (x0, z0, x1, z1)
const HIEKKA := [[[11056, -6741], [11054.5, -6757], [11060, -6783], [11072, -6786], [11085, -6780], [11081, -6763], [11078, -6741]],
	[[11054, -6708], [11060, -6709], [11071.4, -6741], [11062, -6741]],
	[[11045, -6708], [11058, -6711], [11091, -6705], [11117, -6697], [11119, -6688], [11090, -6692], [11059, -6694], [11059, -6682], [11051, -6681], [11050, -6697]]]


static func kohdalla(p: Vector2) -> bool:
	return p.distance_to(PAIKKA) < 14.0


static func rakenna(parent: Node3D, maa: Callable, hiekka: Material, alue := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kappeli"
	parent.add_child(n)
	n.basis = Basis(Vector3(ETU.y, 0, -ETU.x), Vector3.UP, Vector3(ETU.x, 0, ETU.y)).orthonormalized()
	var y := 0.0
	for q: Vector2 in [Vector2(-3.6, -6.9), Vector2(3.6, -6.9), Vector2(-3.6, 7.5), Vector2(3.6, 7.5)]:
		var g := n.basis * Vector3(q.x, 0, q.y)
		y += maa.call(PAIKKA.x + g.x, PAIKKA.y + g.z) / 4.0
	n.position = Vector3(PAIKKA.x, y, PAIKKA.y)
	var bt := B.Batch.new()
	_sali(bt)
	_kuisti(bt)
	_ovi_ja_ristit(bt)
	_siipi(bt)
	_piha(bt)
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	n.add_child(mi)
	if alue:
		_haudat(parent, maa)
		_hiekat(parent, maa, hiekka)
	return n


static func _l(bt: B.Batch, koko: Vector3, p: Vector3, c: Color, kanta := Basis()) -> void:
	bt.add(B.boxm(koko), Transform3D(kanta, p), c)


## Lappeen lappu: leveys x-suunnassa harjalta (x0) räystäälle (x1), keskipinta korkeudella harja - TAN * x, molemmin puolin.
static func _lape(bt: B.Batch, harja: float, x0: float, x1: float, z0: float, z1: float, paksu: float, c: Color, nosto := 0.0) -> void:
	var a := atan(TAN)
	for sg: float in [-1.0, 1.0]:
		var kanta := Basis(Vector3.BACK, -sg * a)
		var x := (x0 + x1) / 2.0
		_l(bt, Vector3((x1 - x0) / cos(a), paksu, z1 - z0), Vector3(sg * x, harja - TAN * x, (z0 + z1) / 2.0) + kanta.y * nosto, c, kanta)


static func _katto(bt: B.Batch, harja: float, reuna: float, z0: float, z1: float) -> void:
	_lape(bt, harja, 0.0, reuna, z0, z1, 0.1, KATTO, -0.05)
	for x: float in [reuna * 0.36, reuna * 0.7]:  # peltien limitykset; tiheät harjat jätetty pois: kuvassa katto on sileä ja kaukaa harjat väreilivät
		_lape(bt, harja, x, x + 0.05, z0 + 0.02, z1 - 0.02, 0.012, KATTO.darkened(0.1), 0.004)
	_l(bt, Vector3(0.3, 0.05, z1 - z0), Vector3(0, harja + 0.02, (z0 + z1) / 2.0), KATTO.darkened(0.15))


static func _sali(bt: B.Batch) -> void:
	_l(bt, Vector3(SEINA_X * 2.0 + 0.06, 1.0, EDESSA - TAKA + 0.06), Vector3(0, -0.25, (TAKA + EDESSA) / 2.0), Color(0.5, 0.49, 0.46))
	# Hirret kerroksittain; päädyn kolmio porrastuu lappeen alla. Nurkissa ristikkäiset hirrenpäät.
	var kork := 0.215
	var y := 0.25
	var i := 0
	while y < HARJA - 0.5:
		var c := HIRSI.lightened([0.0, 0.07, 0.03, 0.1, 0.02][i % 5])
		var ym := y + kork / 2.0
		var hx := minf(SEINA_X, (HARJA - 0.2 - (y + kork)) / TAN)
		if hx < 0.15:
			break
		if y < 3.0:
			# Hirret umpeen ja sauma ohuena tummana listana: avoimen raon hirrenreuna välkkyi valkoisena tikutuksena kaukaa.
			_l(bt, Vector3(hx * 2.0, kork, EDESSA - TAKA), Vector3(0, ym, (TAKA + EDESSA) / 2.0), c)
			_l(bt, Vector3(hx * 2.0 + 0.006, 0.022, EDESSA - TAKA + 0.006), Vector3(0, y, (TAKA + EDESSA) / 2.0), SAUMA)
			for sx: float in [-1.0, 1.0]:
				for z: float in [TAKA + 0.12, EDESSA - 0.12]:
					_l(bt, Vector3(0.17, kork - 0.03, 0.17), Vector3(sx * (SEINA_X + 0.08), ym, z), c.darkened(0.2))
			for z: float in [TAKA, EDESSA]:
				for sx: float in [-1.0, 1.0]:
					_l(bt, Vector3(0.17, kork - 0.03, 0.17), Vector3(sx * (SEINA_X - 0.12), ym, z + signf(z) * 0.07), c.darkened(0.2))
		else:
			for z: float in [TAKA + 0.1, EDESSA - 0.1]:
				_l(bt, Vector3(hx * 2.0, kork, 0.2), Vector3(0, ym, z), c)
				_l(bt, Vector3(hx * 2.0, 0.022, 0.206), Vector3(0, y, z), SAUMA)
		y += kork
		i += 1
	_katto(bt, HARJA, 4.15, TAKA - 0.5, EDESSA + 0.5)
	for z: float in [TAKA - 0.52, EDESSA + 0.52]:
		_lape(bt, HARJA, 0.0, 4.2, z - 0.03, z + 0.03, 0.26, VALK, -0.09)
	# Seitsemän ikkunaa kummallakin sivulla: leveät valkoiset vuorilaudat.
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			var z := EDESSA - 1.18 - k * 1.55
			_l(bt, Vector3(0.08, 1.55, 1.1), Vector3(sx * (SEINA_X + 0.03), 1.72, z), VALK)
			_l(bt, Vector3(0.1, 1.2, 0.74), Vector3(sx * (SEINA_X + 0.03), 1.76, z), LASI)
			_l(bt, Vector3(0.12, 1.2, 0.05), Vector3(sx * (SEINA_X + 0.03), 1.76, z), VALK)


static func _kuisti(bt: B.Batch) -> void:
	var z0 := EDESSA + 0.02
	_l(bt, Vector3(6.0, 1.0, KUISTI_Z - z0 + 0.1), Vector3(0, LATTIA - 0.5, (z0 + KUISTI_Z + 0.1) / 2.0), Color(0.62, 0.61, 0.58))
	_katto(bt, KUISTI_HARJA, 3.3, z0, KUISTI_Z)
	_lape(bt, KUISTI_HARJA, 0.0, 3.35, KUISTI_Z, KUISTI_Z + 0.06, 0.26, VALK, -0.09)
	# Valkoinen paneloitu sisäkatto: lappeen alapinta ja vaakakatto; sen yläpuolella etupäädyssä tummat pystylaudat.
	var vaaka := 4.95
	var xv := (KUISTI_HARJA - 0.22 - vaaka) / TAN
	_lape(bt, KUISTI_HARJA, xv, 3.22, z0, KUISTI_Z - 0.02, 0.03, VALK, -0.14)
	for k in 14:  # panelin saumat
		var x := xv + 0.12 + k * 0.12
		_lape(bt, KUISTI_HARJA, x, x + 0.012, z0, KUISTI_Z - 0.03, 0.034, VALK.darkened(0.22), -0.141)
	_l(bt, Vector3(xv * 2.0, 0.03, KUISTI_Z - z0 - 0.02), Vector3(0, vaaka, (z0 + KUISTI_Z) / 2.0), VALK)
	var kpl := 17
	for k in kpl:
		var x := lerpf(-xv - 0.02, xv + 0.02, float(k) / (kpl - 1))
		var yla := KUISTI_HARJA - 0.12 - TAN * absf(x)
		if yla > vaaka + 0.05:
			_l(bt, Vector3(0.18, yla - vaaka + 0.04, 0.03 + 0.02 * (k % 2)), Vector3(x, (yla + vaaka) / 2.0 - 0.02, KUISTI_Z - 0.06), HIRSI.lightened(0.05 + 0.05 * (k % 2)))
	# Tolpat, palkit ja säleiköt.
	for sx: float in [-1.0, 1.0]:
		for z: float in [z0 + 0.1, KUISTI_Z - 0.2]:
			_l(bt, Vector3(0.14, 2.9, 0.14), Vector3(sx * 2.72, LATTIA + 1.45, z), VALK)
		_l(bt, Vector3(0.12, 0.16, KUISTI_Z - z0 - 0.2), Vector3(sx * 2.72, 3.02, (z0 + KUISTI_Z) / 2.0 - 0.05), VALK)
		_l(bt, Vector3(0.05, 0.1, KUISTI_Z - z0 - 0.3), Vector3(sx * 2.72, LATTIA + 0.12, (z0 + KUISTI_Z) / 2.0 - 0.05), VALK)
		for k in 6:
			_l(bt, Vector3(0.045, 2.7, 0.1), Vector3(sx * 2.72, LATTIA + 1.42, lerpf(z0 + 0.38, KUISTI_Z - 0.48, k / 5.0)), VALK)
		# Räystäskouru ja syöksytorvi.
		var kouru := Vector3(sx * 3.36, KUISTI_HARJA - TAN * 3.3 - 0.1, 0)
		bt.add(B.cyl(0.06, 0.06, KUISTI_Z - z0, 8), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), kouru + Vector3(0, 0, (z0 + KUISTI_Z) / 2.0)), KATTO.darkened(0.45))
		var a := kouru + Vector3(0, -0.04, KUISTI_Z - 0.12)
		var b := Vector3(sx * 2.88, 2.1, KUISTI_Z - 0.2)
		var suunta := (b - a).normalized()
		bt.add(B.cyl(0.045, 0.045, a.distance_to(b) + 0.05, 8), Transform3D(Basis(Quaternion(Vector3.UP, suunta)), (a + b) / 2.0), KATTO.darkened(0.45))
		bt.add(B.cyl(0.045, 0.045, 1.85, 8), Transform3D(Basis(), Vector3(b.x, 1.2, b.z)), KATTO.darkened(0.45))
	_l(bt, Vector3(5.5, 0.2, 0.12), Vector3(0, 3.02, KUISTI_Z - 0.2), VALK)
	_l(bt, Vector3(5.4, 0.12, 0.1), Vector3(0, 2.96, KUISTI_Z - 0.55), VALK.darkened(0.06))
	# Kaksi putkirunkoista penkkiä seinän vieressä.
	for x: float in [-1.75, 1.75]:
		for r: Array in [[0.44, 0.42, 0.0], [0.44, 0.56, 0.0], [0.66, 0.24, 0.35], [0.82, 0.2, 0.35]]:
			_l(bt, Vector3(1.4, 0.03, 0.12), Vector3(x, LATTIA + r[0], z0 + r[1]), HIRSI.darkened(0.25), Basis(Vector3.RIGHT, PI / 2.0 - 0.2) if r[2] > 0.0 else Basis())
		for sx: float in [-0.66, 0.66]:
			_l(bt, Vector3(0.035, 0.44, 0.035), Vector3(x + sx, LATTIA + 0.22, z0 + 0.58), VALK)
			_l(bt, Vector3(0.035, 0.92, 0.035), Vector3(x + sx, LATTIA + 0.46, z0 + 0.22), VALK)
			_l(bt, Vector3(0.035, 0.035, 0.4), Vector3(x + sx, LATTIA + 0.41, z0 + 0.4), VALK)


static func _ovi_ja_ristit(bt: B.Batch) -> void:
	var z := EDESSA + 0.04
	_l(bt, Vector3(1.75, 2.3, 0.1), Vector3(0, LATTIA + 1.15, z), VALK)
	for sx: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.72, 2.1, 0.12), Vector3(sx * 0.38, LATTIA + 1.06, z + 0.01), VALK.darkened(0.05))
		for y: float in [1.72, 1.1]:
			_l(bt, Vector3(0.52, 0.52, 0.13), Vector3(sx * 0.38, LATTIA + y, z + 0.012), LASI)
		for k in 7:  # pystyura alapeilissä
			_l(bt, Vector3(0.02, 0.62, 0.13), Vector3(sx * 0.38 + (k - 3) * 0.085, LATTIA + 0.44, z + 0.013), VALK.darkened(0.2))
	_l(bt, Vector3(0.03, 0.14, 0.05), Vector3(0.06, LATTIA + 0.95, z + 0.1), Color(0.3, 0.3, 0.32))
	# Ristin muotoiset ikkunat: viisi ruutua ja leveä valkoinen kehys.
	for x: float in [-1.3, 0.0, 1.3]:
		var c := Vector3(x, 3.92, z)
		for o: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var p := c + Vector3(o.x, o.y, 0) * 0.29
			_l(bt, Vector3(0.52, 0.52, 0.08), p, VALK)
		for o: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_l(bt, Vector3(0.24, 0.24, 0.1), c + Vector3(o.x, o.y, 0) * 0.28, LASI)


## Matala siipi pohjoispäässä (arkkuhuone ja varasto): loiva harjakatto, tumma pystylauta.
static func _siipi(bt: B.Batch) -> void:
	var c := Vector3(-0.35, 0, -10.2)
	_l(bt, Vector3(4.3, 0.9, 6.7), c + Vector3(0, -0.25, 0), Color(0.5, 0.49, 0.46))
	_l(bt, Vector3(4.2, 2.75, 6.6), c + Vector3(0, 1.55, 0), HIRSI.lightened(0.02))
	for k in 22:
		var z := -3.2 + k * 0.305
		for sx: float in [-1.0, 1.0]:
			_l(bt, Vector3(0.03, 2.7, 0.05), c + Vector3(sx * 2.11, 1.55, z), HIRSI.lightened(0.08))
	for k in 14:
		_l(bt, Vector3(0.05, 2.7, 0.03), c + Vector3(-1.98 + k * 0.305, 1.55, -3.31), HIRSI.lightened(0.08))
	var pr := PrismMesh.new()
	pr.size = Vector3(4.2, 0.42, 6.6)
	bt.add(pr, Transform3D(Basis(), c + Vector3(0, 3.1, 0)), HIRSI)
	var a := atan2(0.42, 2.1)
	for sg: float in [-1.0, 1.0]:
		_l(bt, Vector3(2.7, 0.1, 7.4), c + Vector3(sg * 1.3, 3.42 - tan(a) * 1.3, -0.2), KATTO, Basis(Vector3.BACK, -sg * a))
		_l(bt, Vector3(2.7, 0.2, 0.05), c + Vector3(sg * 1.3, 3.37 - tan(a) * 1.3, -3.92), VALK, Basis(Vector3.BACK, -sg * a))
	_l(bt, Vector3(0.06, 2.1, 1.7), c + Vector3(2.12, 1.25, 1.2), VALK)
	_l(bt, Vector3(0.08, 1.98, 1.5), c + Vector3(2.12, 1.2, 1.2), HIRSI.lightened(0.12))
	_l(bt, Vector3(0.09, 1.98, 0.03), c + Vector3(2.12, 1.2, 1.2), HIRSI.darkened(0.4))
	_l(bt, Vector3(0.06, 0.7, 0.9), c + Vector3(2.12, 1.9, -1.8), VALK)
	_l(bt, Vector3(0.08, 0.5, 0.7), c + Vector3(2.12, 1.9, -1.8), LASI)


## Ohut kivilaatta: monikulmio (x, z) suoraan nipun taulukoihin (Batch.add ottaa vain perusmuotoja), etupuoli ylöspäin.
static func _laatta(bt: B.Batch, q: PackedVector2Array, xf: Transform3D, c: Color) -> void:
	var alku := bt.verts.size()
	for p in q:
		bt.verts.append(xf * Vector3(p.x, 0, p.y))
		bt.norms.append(xf.basis.y)
		bt.cols.append(c)
		bt.uvs.append(Vector2.ZERO)
	var ind := Geometry2D.triangulate_polygon(q)
	for t in range(0, ind.size(), 3):
		var kaanna := (q[ind[t + 1]] - q[ind[t]]).cross(q[ind[t + 2]] - q[ind[t]]) < 0.0
		bt.idx.append_array(PackedInt32Array([alku + ind[t], alku + ind[t + 2 if kaanna else t + 1], alku + ind[t + 1 if kaanna else t + 2]]))


## Liuskekiviluiska kuistin edessä, kukkaruukut ja pensaat seinustalla.
static func _piha(bt: B.Batch) -> void:
	var z := KUISTI_Z + 0.1
	var a := atan2(LATTIA, 1.5)
	var kanta := Basis(Vector3.RIGHT, a)
	var kesk := Vector3(0.3, LATTIA / 2.0 - 0.09, z + 0.74)
	_l(bt, Vector3(2.3, 0.2, 1.54), kesk, Color(0.78, 0.76, 0.7), kanta)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Epäsäännölliset laatat: ruudukon kulmat siirretään satunnaisesti ja laatta kutistetaan, jolloin väliin jää laastisauma.
	var kulma := {}
	for i in 6:
		for j in 4:
			var reunalla := i == 0 or i == 5 or j == 0 or j == 3
			var heitto := Vector2.ZERO if reunalla else Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.17, 0.17))
			kulma[Vector2i(i, j)] = Vector2(-1.1 + i * 0.44 + (rng.randf_range(-0.12, 0.12) if j in [0, 3] and i > 0 and i < 5 else 0.0), -0.72 + j * 0.48) + heitto
	for i in 5:
		for j in 3:
			var q := PackedVector2Array([kulma[Vector2i(i, j)], kulma[Vector2i(i + 1, j)], kulma[Vector2i(i + 1, j + 1)], kulma[Vector2i(i, j + 1)]])
			var osat := Geometry2D.offset_polygon(q, -0.03 - rng.randf() * 0.03, Geometry2D.JOIN_ROUND)
			if not osat.is_empty():
				_laatta(bt, osat[0], Transform3D(kanta, kesk + kanta * Vector3(0, 0.104, 0)),
					[Color(0.5, 0.33, 0.2), Color(0.42, 0.38, 0.35), Color(0.56, 0.4, 0.26), Color(0.46, 0.27, 0.16)][rng.randi() % 4])
	for sx: float in [-1.0, 1.0]:
		var r := Vector3(sx * 3.0, 0, z + 0.45)
		bt.add(B.cyl(0.34, 0.22, 0.36, 12), Transform3D(Basis(), r + Vector3(0, 0.18, 0)), Color(0.6, 0.57, 0.5))
		for k in 26:
			var s := Vector3(rng.randf_range(-0.26, 0.26), 0.38 + rng.randf() * 0.14, rng.randf_range(-0.26, 0.26))
			var valk := k % 3 == 0
			_l(bt, Vector3(0.09, 0.03, 0.09) if valk else Vector3(0.13, 0.015, 0.06), r + s, Color(0.95, 0.94, 0.9) if valk else Color(0.2, 0.42, 0.14),
				Basis.from_euler(Vector3(rng.randf_range(-0.7, 0.7), rng.randf() * TAU, rng.randf_range(-0.7, 0.7))))
	# Pensaat länsi- ja itäseinustalla: lehtiä pallon pinnassa, ei umpinaisia palloja.
	for q: Array in [[-4.5, 4.2, 0.8], [-4.6, 2.2, 0.95], [-4.4, 0.4, 0.7], [-4.5, -4.6, 0.8], [4.5, 3.4, 0.75], [4.6, 0.8, 0.8], [4.4, -2.4, 0.7]]:
		var sade: float = q[2]
		for k in 110:
			var s := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized() * sade * rng.randf_range(0.55, 1.0)
			_l(bt, Vector3(0.2, 0.012, 0.11), Vector3(q[0], 0.0, q[1]) + s * Vector3(0.75, 1.0, 1.0), Color(0.16, 0.34, 0.1).lightened(rng.randf() * 0.18),
				Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(-0.9, 0.9))))


## Hautakivet ilmakuvan riveissä: matala graniittikivi jalustalla ja kukkapenkki edessä. Välissä tyhjiä paikkoja.
static func _haudat(parent: Node3D, maa: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	var bt := B.Batch.new()
	var yaw := atan2(ETU.x, ETU.y)
	for r: Array in RIVIT:
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		var s := rng.randf() * 0.8
		while s < a.distance_to(b):
			if rng.randf() < 0.82:
				var p := a.lerp(b, s / a.distance_to(b))
				var xf := Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.04, 0.04)), Vector3(p.x, maa.call(p.x, p.y), p.y))
				var c: Color = [Color(0.2, 0.2, 0.21), Color(0.38, 0.36, 0.35), Color(0.42, 0.24, 0.2), Color(0.3, 0.31, 0.32), Color(0.52, 0.5, 0.48)][rng.randi() % 5]
				var w := rng.randf_range(0.6, 1.15)
				var hk := rng.randf_range(0.5, 0.85)
				bt.add(B.boxm(Vector3(w + 0.2, 0.3, 0.42)), xf * Transform3D(Basis(), Vector3(0, 0.0, 0)), c.lightened(0.12))
				bt.add(B.boxm(Vector3(w, hk, 0.18)), xf * Transform3D(Basis(), Vector3(0, 0.15 + hk / 2.0, 0)), c)
				if rng.randf() < 0.5:  # pyöristetty yläreuna
					bt.add(B.cyl(w / 2.0, w / 2.0, 0.178, 14), xf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 1, 0.3)), Vector3(0, 0.15 + hk, 0)), c)
				bt.add(B.boxm(Vector3(w * 0.9, 0.1, 0.5)), xf * Transform3D(Basis(), Vector3(0, 0.03, 0.46)), Color(0.24, 0.19, 0.14))
				var kc: Color = [Color(0.86, 0.3, 0.36), Color(0.92, 0.9, 0.86), Color(0.9, 0.62, 0.2), Color(0.55, 0.35, 0.7)][rng.randi() % 4]
				for k in 7:
					var kp := Vector3(rng.randf_range(-0.4, 0.4) * w, 0.14, 0.46 + rng.randf_range(-0.18, 0.18))
					bt.add(B.boxm(Vector3(0.12, 0.04, 0.12)), xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), kp), kc if k % 2 == 0 else Color(0.2, 0.4, 0.14))
			s += rng.randf_range(1.5, 2.4)
	var mi := MeshInstance3D.new()
	mi.name = "Haudat"
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	mi.visibility_range_end = 260.0
	parent.add_child(mi)


## Hiekkapiha, ajotie ja tienvarren parkkipaikka: maata seuraava pinta 2 m:n ruuduissa alueiden sisällä.
static func _hiekat(parent: Node3D, maa: Callable, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for alue: Array in HIEKKA:
		var pts := PackedVector2Array()
		for q: Array in alue:
			pts.append(Vector2(q[0], q[1]) - PAIKKA)  # paikalliset luvut: kartan luvuilla (11 000) pienen ruudun ala häviää pyöristykseen
		var lo := pts[0]
		var hi := pts[0]
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		for i in int((hi.x - lo.x) / 2.0) + 1:
			for j in int((hi.y - lo.y) / 2.0) + 1:
				var r := PackedVector2Array([lo + Vector2(i, j) * 2.0, lo + Vector2(i + 1, j) * 2.0, lo + Vector2(i + 1, j + 1) * 2.0, lo + Vector2(i, j + 1) * 2.0])
				for osa: PackedVector2Array in Geometry2D.intersect_polygons(r, pts):
					var ind := Geometry2D.triangulate_polygon(osa)
					for t in range(0, ind.size(), 3):
						var k := [ind[t], ind[t + 1], ind[t + 2]]
						if (osa[k[1]] - osa[k[0]]).cross(osa[k[2]] - osa[k[0]]) < 0.0:  # ylöspäin (myötäpäivään ylhäältä)
							k.reverse()
						for v: int in k:
							st.set_normal(Vector3.UP)
							var q2 := osa[v] + PAIKKA
							st.add_vertex(Vector3(q2.x, maa.call(q2.x, q2.y) + 0.06, q2.y))
	var mi := MeshInstance3D.new()
	mi.name = "Hiekkapiha"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
