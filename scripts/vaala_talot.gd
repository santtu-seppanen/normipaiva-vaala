extends RefCounted
## Vaalan keskustan julkiset rakennukset 90-luvun asussa kuvien, OSM:n ja laserkeilauksen (MML 2022, R4334E3) mukaan.
## Kehykset OSM-pohjan pisimmän sivun mukaan (scratchpadin laser_talo.py): O = pohjan nurkka, u = pisin sivu (ax), v = ay;
## juuren X = ax, Z = ay (Y × Z = X), joten talon paikallinen (u, y, v) = juuren (x, y, z).
## - Kirkko, Järvikyläntie 3 (OSM 178199719; Dag Englund 1961, laajennus kellotorneineen Matti Leiber 1988; seurakunnan
##   sivu ja Commons Vaala_church.JPG): valkoiset matalat osat vaaleine peltikattoineen, kirkkosalin kattoikkunanauha,
##   seurakuntasalin päädyssä kaari-ikkunat, edessä valkoinen pergola, tien varressa erillinen valkoinen kellotorni
##   jyrkkine peltihuippuineen (laser n. 20 m).
## - Terveyskeskus, Kolehmaisentie 5 (OSM 508411673; käyttäjän kuva): valkoinen tiili, tumma räystäsnauha, tasakatto,
##   VAALAN TERVEYSKESKUS -kirjaimet ja vaakuna, poliklinikan katos; yksityiskohdat kaavaselostuksen kuvasta 2020.
## - Ala-aste Alatalo, Koulutie (OSM 534430539; käyttäjän kuva, Yle 19.7.2012): keltatiilinen kaksikerroksinen kellarillinen
##   koulu punaisine peltikattoineen, ikkunoiden alla punatiilipaneelit, keskellä lasitettu porraskäytävä ja katos.
##   Laser: päärakennus räystäs 10 / harja 13 m, länsisiipi 8–10 m.
## - Yläaste (purettu 2012, Yle): keltainen kaksikerroksinen tasakattoinen koulu, korkeampi lasitettu porrashuone kelloineen,
##   katos ja punatiilinen kukkapenkki (käyttäjän kuva). Pohja MML:n maastokartasta 1996 (ristinmuotoinen talo "K"-merkinnän
##   kohdalla urheilukentän itäpuolella). Vuoden 2012 koulu (472392144) ei ole pelissä.
## - Vesitorni veturitallin länsipäässä (OSM 692940281:n neliöosa; Commons Vaala_engine_shed_20210421_04.jpg): punatiilinen
##   neliötorni, räystäslista, kaari-ikkunat ja aumakatto; laser 17–18 m.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const KT := preload("res://scripts/vaala_kunnantalo.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")

const TERVEYSKESKUS_ID := 508411673
const ALATALO_ID := 534430539
const KOULU_2012_ID := 472392144
const IDS := [TERVEYSKESKUS_ID, ALATALO_ID, KOULU_2012_ID]  # vaala.gd _build_buildings ohittaa nämä

const SCHOOL_YEL := Color(0.88, 0.75, 0.38)
const RED_ROOF := Color(0.58, 0.14, 0.14)
const BRICK := Color(0.6, 0.27, 0.2)
const FRAME := Color(0.95, 0.95, 0.93)


static func build(v: Node3D) -> Array:
	var polys: Array = []
	polys.append_array(_terveyskeskus(v))
	polys.append_array(_alatalo(v))
	polys.append_array(_ylaaste(v))
	polys.append_array(_vesitorni(v))
	return polys


## Talon juuri: O ja ax maailmassa, juuri alimman nurkan maahan. Palauttaa juuren.
static func _root(v: Node3D, name: String, o: Vector2, ax: Vector2, corners: Array) -> StaticBody3D:
	var ay := Vector2(-ax.y, ax.x)
	var base := INF
	for c: Vector2 in corners:
		var w := o + ax * c.x + ay * c.y
		base = minf(base, v.h(w.x, w.y))
	var root := StaticBody3D.new()
	root.name = name
	root.transform = Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(ay.x, 0, ay.y)), Vector3(o.x, base - 0.1, o.y))
	v.add_child(root)
	return root


static func _world_rect(o: Vector2, ax: Vector2, u0: float, u1: float, v0: float, v1: float) -> PackedVector2Array:
	var ay := Vector2(-ax.y, ax.x)
	var p := PackedVector2Array()
	for c in [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]:
		p.append(o + ax * c.x + ay * c.y)
	return p


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit(root: Node3D, walls: SurfaceTool, roofs: SurfaceTool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = walls.commit()
	mi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	root.add_child(mi)
	var mr := MeshInstance3D.new()
	mr.mesh = roofs.commit()
	mr.material_override = B.shader_mat("res://shaders/roof.gdshader")
	root.add_child(mr)


static func _flat(roofs: SurfaceTool, u0: float, u1: float, v0: float, v1: float, y: float, col: Color, kind := 0.0) -> void:
	KT._quad(roofs, Vector3(u0, y, v0), Vector3(u0, y, v1), Vector3(u1, y, v1), Vector3(u1, y, v0), Vector3.UP, col, kind)


static func _box_col(root: Node3D, u0: float, u1: float, v0: float, v1: float, h: float) -> void:
	root.add_child(B.box_shape(Vector3(u1 - u0, h, v1 - v0), Vector3((u0 + u1) / 2.0, h / 2.0, (v0 + v1) / 2.0)))


static func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.14, 0.19, 0.25)
	g.metallic = 0.6
	g.roughness = 0.08
	return g


static func _clear(v: Node3D, poly: PackedVector2Array, grow: float) -> void:
	var g := Geometry2D.offset_polygon(poly, grow)
	if not g.is_empty():
		v.call("clear_trees_poly", g[0])


# --- Kirkko -------------------------------------------------------------------------------------------------------

const KIRKKO_O := Vector2(8243.7, -6283.4)
const KIRKKO_AX := Vector2(0.2259, 0.9741)  # u pohjoiseen; v < 0 = Järvikyläntien puoli (itä)


const KIRKKO_SEINA := Color(0.77, 0.745, 0.705)  # luonnonvalkoiseksi maalattu tiili; puhtaampi valkoinen palaa auringossa tasaiseksi
const KIRKKO_PUU := Color(0.79, 0.785, 0.765)
const KIRKKO_PELTI := Color(0.55, 0.59, 0.61)


## Kirkon tiiliseinä ilman kerroslistoja (facade.gdshader 0,56 = maalattu tiili).
static func _kirkkoseina(st: SurfaceTool, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
	KT._wall_box(st, u0, u1, v0, v1, y0, y1, KIRKKO_SEINA, 0.56, Vector2.ZERO)


## Rakentaa kirkon (vaala.gd _build_kirkko). Palauttaa pääoven edustan maailmassa. Esikuva Commons "Vaala church.JPG": tapulin saumattu,
## alareunasta levenevä peltihuippu, räystääseen asti ulottuvat säleiköt ja syvennys, jonka kaaren yllä on valkoinen ristikko.
static func kirkko(v: Node3D) -> Vector3:
	var o := KIRKKO_O
	var ax := KIRKKO_AX
	var root := _root(v, "Kirkko", o, ax, [Vector2(0, 0), Vector2(61.6, 0), Vector2(61.6, 33.9), Vector2(0, 33.9), Vector2(9, -4)])
	var walls := _st()
	var roofs := _st()
	var bt := B.Batch.new()  # listat, ikkunat, pergola ja tapulin osat yhtenä verkkona
	var laita := func(koko: Vector3, p: Vector3, c: Color, kierto := Basis()) -> void: bt.add(B.boxm(koko), Transform3D(kierto, p), c)
	# Länsisiipi (toimisto, nuoriso): u 1,8–26,7, v 2,5–13,9, 3,6 m tasakatto.
	_kirkkoseina(walls, 1.8, 26.7, 2.5, 13.9, 0.0, 3.6)
	_flat(roofs, 1.3, 27.2, 2.0, 14.4, 3.7, KIRKKO_PELTI, 1.0)
	# Kirkkosali: u 26,5–41, v 0,5–33,9; pulpettikatto nousee itään (5 → 7,4 m), korkealla sivulla kattoikkunanauha.
	_kirkkoseina(walls, 26.5, 41.0, 0.5, 33.9, 0.0, 5.0)
	_kirkkoseina(walls, 39.6, 41.0, 0.5, 33.9, 5.0, 7.4)
	KT._quad(roofs, Vector3(26.0, 5.1, 0.0), Vector3(26.0, 5.1, 34.4), Vector3(41.4, 7.5, 34.4), Vector3(41.4, 7.5, 0.0), Vector3(-0.15, 1, 0).normalized(), KIRKKO_PELTI.lightened(0.06), 1.0)
	for vz: float in [0.5, 33.9]:  # päätykolmiot vinon katon alla
		var ulos := Vector3(0, 0, -1 if vz < 1.0 else 1)
		KT._quad(walls, Vector3(26.5, 5.0, vz), Vector3(39.6, 5.0, vz), Vector3(39.6, 7.15, vz), Vector3(26.5, 5.05, vz), ulos, KIRKKO_SEINA, 0.56, Vector2.ZERO)
	# Seurakuntasali itään: u 41–60,4, v 0–17, 5,6 m tasakatto.
	_kirkkoseina(walls, 41.0, 60.4, 0.0, 17.0, 0.0, 5.6)
	_flat(roofs, 40.6, 60.9, -0.5, 17.5, 5.7, KIRKKO_PELTI, 1.0)
	_box_col(root, 1.8, 26.7, 2.5, 13.9, 3.6)
	_box_col(root, 26.5, 41.0, 0.5, 33.9, 7.0)
	_box_col(root, 41.0, 60.4, 0.0, 17.0, 5.6)
	for p: Array in [[1.8, 26.7, 2.5, 13.9, 3.6], [26.5, 41.0, 0.5, 33.9, 5.0], [41.0, 60.4, 0.0, 17.0, 5.6]]:
		var ku: float = (p[0] + p[1]) / 2.0
		var kv: float = (p[2] + p[3]) / 2.0
		laita.call(Vector3(p[1] - p[0] + 0.06, 0.45, p[3] - p[2] + 0.06), Vector3(ku, 0.2, kv), Color(0.47, 0.48, 0.49, B.PINTA_BETONI))  # sokkeli
		if p[4] != 5.0:
			laita.call(Vector3(p[1] - p[0] + 1.0, 0.24, p[3] - p[2] + 1.0), Vector3(ku, p[4] - 0.05, kv), KIRKKO_PUU)  # räystäslista
			laita.call(Vector3(p[1] - p[0] + 1.06, 0.07, p[3] - p[2] + 1.06), Vector3(ku, p[4] + 0.06, kv), KIRKKO_PELTI.darkened(0.1))
	# Salin vinon katon räystäslaudat: alaräystäs, yläräystäs ja päätyjen otsalaudat katon kulmassa.
	var kulma := Basis(Vector3.BACK, atan2(2.4, 15.4))
	laita.call(Vector3(0.05, 0.28, 34.5), Vector3(25.99, 5.0, 17.2), KIRKKO_PUU)
	laita.call(Vector3(0.05, 0.28, 34.5), Vector3(41.42, 7.39, 17.2), KIRKKO_PUU)
	for vz: float in [-0.02, 34.42]:
		laita.call(Vector3(Vector2(15.4, 2.4).length() + 0.05, 0.28, 0.05), Vector3(33.7, 6.18, vz), KIRKKO_PUU, kulma)
	laita.call(Vector3(Vector2(15.4, 2.4).length() - 0.1, 0.03, 34.3), Vector3(33.7, 6.14, 17.2), KIRKKO_PUU, kulma)  # räystään alapinta
	# Kattoikkunanauha kirkkosalin itäpuolen korkealla seinällä ja salin päädyn ikkunat.
	for k in 14:
		laita.call(Vector3(0.06, 1.3, 1.8), Vector3(41.03, 6.45, 2.0 + k * 2.3), Ikkunat.julkilasi(1.8))
	for k in 4:
		KT._win(root, 29.0 + k * 3.2, 2.6, 0.5, 1.0, 3.0, "z-", false)
	# Seurakuntasalin julkisivu: neljä korkeaa kaari-ikkunaa.
	for k in 4:
		var x := 45.0 + k * 3.6
		B.mesh(root, B.cyl(0.7, 0.7, 0.08, 24), Vector3(x, 3.5, -0.06), Ikkunat.julkilasi(1.4), Vector3(90, 0, 0))
		laita.call(Vector3(1.4, 2.6, 0.08), Vector3(x, 2.2, -0.06), Ikkunat.julkilasi(1.4))
		for sx: float in [-0.72, 0.0, 0.72]:
			laita.call(Vector3(0.06, 2.6 if sx != 0.0 else 3.3, 0.1), Vector3(x + sx, 2.2 if sx != 0.0 else 2.55, -0.08), KIRKKO_PUU)
		for y: float in [0.88, 2.2, 3.5]:
			laita.call(Vector3(1.5, 0.06, 0.1), Vector3(x, y, -0.08), KIRKKO_PUU)
		_kaari(bt, Vector3(x, 3.5, -0.08), 0.72, 0.06, 0.1, KIRKKO_PUU)
	# Länsisiiven ikkunat.
	for k in 7:
		KT._win(root, 4.0 + k * 3.2, 1.7, 2.5, 1.6, 1.2, "z-")
	# Pergola länsisiiven ja salin edessä: valkoiset pilarit konsoleineen, kaksoispalkki ja seinää kohti nousevat kapeat orret.
	var nousu := Basis(Vector3.RIGHT, -0.09)
	for k in 9:
		var x := 3.0 + k * 3.3
		laita.call(Vector3(0.22, 2.62, 0.22), Vector3(x, 1.31, -1.2), KIRKKO_PUU)
		laita.call(Vector3(0.7, 0.16, 0.16), Vector3(x, 2.45, -1.2), KIRKKO_PUU)
		laita.call(Vector3(0.34, 0.1, 0.34), Vector3(x, 0.05, -1.2), Color(0.5, 0.5, 0.5, B.PINTA_BETONI))
	for vz: float in [-1.29, -1.11]:
		laita.call(Vector3(27.0, 0.2, 0.06), Vector3(16.2, 2.66, vz), KIRKKO_PUU)
	for k in 25:
		laita.call(Vector3(0.07, 0.2, 4.2), Vector3(3.0 + k * 1.1, 2.97, 0.45), KIRKKO_PUU, nousu)
	B.kamerakatto(root, Vector3(27.0, 0.36, 3.9), Vector3(16.2, 2.83, 0.6))  # pergolan palkit
	# Pääovi kirkkosalin ja siiven kulmassa.
	laita.call(Vector3(2.0, 2.4, 0.1), Vector3(27.8, 1.2, 0.42), Color(0.45, 0.32, 0.2, B.PINTA_PYSTY))
	for e: Array in [[Vector3(0.1, 2.5, 0.16), -1.05, 1.25], [Vector3(0.1, 2.5, 0.16), 1.05, 1.25], [Vector3(2.2, 0.1, 0.16), 0.0, 2.45], [Vector3(0.03, 2.3, 0.13), 0.0, 1.2]]:
		laita.call(e[0], Vector3(27.8 + e[1], e[2], 0.42), KIRKKO_PUU)
	laita.call(Vector3(0.04, 0.5, 0.05), Vector3(27.9, 1.15, 0.33), Color(0.62, 0.62, 0.6))
	_tapuli(root, walls, roofs, bt, Vector2(9.0, -2.2))
	_commit(root, walls, roofs)
	var osat := MeshInstance3D.new()
	osat.mesh = bt.commit()
	osat.material_override = B.talo_mat()
	root.add_child(osat)
	_clear(v, _world_rect(o, ax, 0.0, 62.0, -5.0, 34.0), 2.0)
	var dw: Vector3 = root.transform * Vector3(27.8, 0.0, -2.5)
	return dw


## Kellotapuli 3,6 x 3,6 m: seinä 12,6 m, huippu n. 20,5 m (laser). Syvennys v-puolella (tielle).
static func _tapuli(root: StaticBody3D, walls: SurfaceTool, roofs: SurfaceTool, bt: B.Batch, c: Vector2) -> void:
	const R := 1.8      # puolileveys
	const H := 12.6
	const AW := 1.1     # aukon puolikas
	const AH := 4.0
	const SYV := 0.9
	var z0 := c.y - R
	_kirkkoseina(walls, c.x - R, c.x + R, z0 + SYV, c.y + R, 0.0, H)
	_kirkkoseina(walls, c.x - R, c.x - AW, z0, z0 + SYV, 0.0, H)
	_kirkkoseina(walls, c.x + AW, c.x + R, z0, z0 + SYV, 0.0, H)
	_kirkkoseina(walls, c.x - AW, c.x + AW, z0, z0 + SYV, AH, H)
	for q: Array in [[c.x - R, c.x + R, z0 + SYV, c.y + R], [c.x - R, c.x - AW, z0, z0 + SYV], [c.x + AW, c.x + R, z0, z0 + SYV]]:
		root.add_child(B.box_shape(Vector3(q[1] - q[0], H, q[3] - q[2]), Vector3((q[0] + q[1]) / 2.0, H / 2.0, (q[2] + q[3]) / 2.0)))
		bt.add(B.boxm(Vector3(q[1] - q[0] + 0.05, 0.4, q[3] - q[2] + 0.05)), Transform3D(Basis(), Vector3((q[0] + q[1]) / 2.0, 0.18, (q[2] + q[3]) / 2.0)), Color(0.47, 0.48, 0.49, B.PINTA_BETONI))
	bt.add(B.boxm(Vector3(AW * 2.0, 0.04, SYV)), Transform3D(Basis(), Vector3(c.x, AH - 0.02, z0 + SYV / 2.0)), KIRKKO_PUU.darkened(0.1))
	bt.add(B.boxm(Vector3(AW * 2.0, 0.12, SYV + 0.3)), Transform3D(Basis(), Vector3(c.x, 0.06, z0 + SYV / 2.0 - 0.15)), Color(0.52, 0.52, 0.51, B.PINTA_BETONI))
	# Ovi syvennyksen perällä.
	var zo := z0 + SYV - 0.03
	bt.add(B.boxm(Vector3(1.7, 2.15, 0.05)), Transform3D(Basis(), Vector3(c.x, 1.19, zo)), Color(0.70, 0.69, 0.66, B.PINTA_PYSTY))
	for e: Array in [[Vector3(0.09, 2.24, 0.1), -0.87, 1.24], [Vector3(0.09, 2.24, 0.1), 0.87, 1.24], [Vector3(1.83, 0.09, 0.1), 0.0, 2.31], [Vector3(0.02, 2.15, 0.07), 0.0, 1.19]]:
		bt.add(B.boxm(e[0]), Transform3D(Basis(), Vector3(c.x + e[1], e[2], zo)), KIRKKO_PUU if e[0].x > 0.03 else Color(0.3, 0.3, 0.3))
	bt.add(B.boxm(Vector3(0.03, 0.16, 0.06)), Transform3D(Basis(), Vector3(c.x + 0.1, 1.15, zo - 0.05)), Color(0.5, 0.5, 0.5))
	# Kaari ja sen yläpuolinen ristikko.
	var zr := z0 + 0.1
	const JALKA := 2.45
	_kaari(bt, Vector3(c.x, JALKA, zr), AW - 0.03, 0.07, 0.08, KIRKKO_PUU)
	for k in 7:
		var x := -AW + 0.03 + k * (AW * 2.0 - 0.06) / 6.0
		var y := JALKA + sqrt(maxf(0.0, (AW - 0.03) * (AW - 0.03) - x * x))
		bt.add(B.boxm(Vector3(0.055, AH - y, 0.06)), Transform3D(Basis(), Vector3(c.x + x, (AH + y) / 2.0, zr)), KIRKKO_PUU)
	for y: float in [2.9, 3.27, 3.63, AH - 0.03]:
		var sis := sqrt(maxf(0.0, (AW - 0.03) * (AW - 0.03) - (y - JALKA) * (y - JALKA))) if y < JALKA + AW - 0.03 else 0.0
		for s: float in [-1.0, 1.0]:
			bt.add(B.boxm(Vector3(AW - sis, 0.055, 0.06)), Transform3D(Basis(), Vector3(c.x + s * (AW + sis) / 2.0, y, zr)), KIRKKO_PUU)
	# Säleiköt räystääseen asti jokaisella sivulla.
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2.0)
		var p := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(b, Vector3(c.x, y, c.y) + b * Vector3(x, 0, -R - z))
		bt.add(B.boxm(Vector3(1.0, 2.9, 0.04)), p.call(0.0, 10.95, 0.0), Color(0.10, 0.10, 0.10))
		for i in 17:
			var xf: Transform3D = p.call(0.0, 9.64 + i * 0.165, 0.035)
			xf.basis = xf.basis * Basis(Vector3.RIGHT, 0.5)
			bt.add(B.boxm(Vector3(0.94, 0.11, 0.014)), xf, Color(0.60, 0.60, 0.58))
		for s: float in [-0.5, 0.5]:
			bt.add(B.boxm(Vector3(0.06, 2.96, 0.09)), p.call(s, 10.95, 0.03), KIRKKO_PUU)
		bt.add(B.boxm(Vector3(1.06, 0.06, 0.11)), p.call(0.0, 9.5, 0.04), KIRKKO_PUU)
	# Huippu: räystäskotelo, levenevä helma ja pyramidi. Pystysaumat tekee kattovarjostin (roof.gdshader 1,0): rimoina ne hajosivat kaukaa pisteiksi.
	bt.add(B.boxm(Vector3(R * 2.0 + 0.7, 0.1, R * 2.0 + 0.7)), Transform3D(Basis(), Vector3(c.x, H + 0.02, c.y)), KIRKKO_PUU.darkened(0.06))
	var keski := Vector3(c.x, 0, c.y)
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2.0)
		for e: Array in [[R + 0.42, H + 0.06, R + 0.1, H + 0.85], [R + 0.1, H + 0.85, 0.03, H + 7.9]]:
			var n := (b * Vector3(0, e[0] - e[2], -(e[3] - e[1]))).normalized()
			KT._quad(roofs, keski + b * Vector3(e[0], e[1], -e[0]), keski + b * Vector3(-e[0], e[1], -e[0]), keski + b * Vector3(-e[2], e[3], -e[2]),
				keski + b * Vector3(e[2], e[3], -e[2]), n, KIRKKO_PELTI.lightened(0.12), 1.0)
		# Taitteen pelti nurkassa.
		var n0 := keski + b * Vector3(R + 0.1, H + 0.85, -R - 0.1)
		var n1 := keski + b * Vector3(0.03, H + 7.9, -0.03)
		var yv := (n1 - n0).normalized()
		var xv := yv.cross(Vector3.UP).normalized()
		bt.add(B.boxm(Vector3(0.07, n0.distance_to(n1), 0.07)), Transform3D(Basis(xv, yv, xv.cross(yv)), (n0 + n1) / 2.0), KIRKKO_PELTI)
	# Puuristi.
	var puu := Color(0.27, 0.17, 0.11)
	bt.add(B.boxm(Vector3(0.14, 1.75, 0.14)), Transform3D(Basis(), Vector3(c.x, H + 8.6, c.y)), puu)
	bt.add(B.boxm(Vector3(1.05, 0.14, 0.12)), Transform3D(Basis(), Vector3(c.x, H + 8.95, c.y)), puu)
	bt.add(B.boxm(Vector3(0.24, 0.16, 0.24)), Transform3D(Basis(), Vector3(c.x, H + 7.82, c.y)), KIRKKO_PELTI)


## Puoliympyrän kaari pystytasossa (XY), keskipiste c, säde r: suorat palat.
static func _kaari(bt: B.Batch, c: Vector3, r: float, lev: float, syv: float, vari: Color) -> void:
	const N := 14
	for i in N:
		var a := (i + 0.5) * PI / N
		bt.add(B.boxm(Vector3(lev, r * PI / N + lev * 0.25, syv)), Transform3D(Basis(Vector3.BACK, a), c + Vector3(cos(a), sin(a), 0) * r), vari)


# --- Terveyskeskus -------------------------------------------------------------------------------------------------

## Nykyinen OSM-pohja (way 508411673, solmut 2018) pelin kehyksessä: pelin aineiston versiosta puuttuu 53 m pohjoissiipi, joka on
## jo maastokartalla 1996. Järjestys: pohjoissiiven koilliskulma, luode, länsisivu etelään, etelä- ja itäsiipi, itäsivu takaisin.
const TERVEYS_POHJA := [Vector2(7799.7, -6050.4), Vector2(7785.2, -6050.5), Vector2(7785.0, -5997.5), Vector2(7780.1, -5991.1), Vector2(7789.8, -5972.5),
	Vector2(7774.3, -5964.4), Vector2(7779.8, -5953.8), Vector2(7794.1, -5961.2), Vector2(7801.3, -5947.5), Vector2(7858.2, -5947.5), Vector2(7858.2, -5960.1),
	Vector2(7822.5, -5960.1), Vector2(7799.5, -6001.8)]
const TERVEYS_ITA_X := 7836.0  # itäsiiven itäpää tästä alkaen TERVEYS_ITA_NOSTO ylempänä (rinne; arvio)
const TERVEYS_ITA_NOSTO := 0.9
const TERVEYS_TIILI := Color(0.9, 0.89, 0.85)
const TERVEYS_MUSTA := Color(0.085, 0.085, 0.09)
const TERVEYS_LEVY := Color(0.86, 0.87, 0.88)


## Esikuva: kaavaselostuksen valokuva Kolehmaisentieltä (Vaalan kunta / Sweco 21.10.2020): kalkkihiekkatiili tummin saumoin, matala
## tumma sokkeli, kapeiden ikkunoiden nauha, tumma räystäs, katolla ruskea lautaverhottu konehuone, kattokuvut ja tiilipiippu;
## pihan puolella syvennetty ovi katoksineen, kohotettu tiiliosa, jossa vaakuna ja VAALAN TERVEYSKESKUS, sen vieressä
## poliklinikan ovi mustan katoksen alla ja pohjoissiivessä valkoiset levyt ikkunanauhan yllä. Mitat pohjasta ja kuvasta, laser 3–5 m.
static func _terveyskeskus(v: Node3D) -> Array:
	var pts := PackedVector2Array(TERVEYS_POHJA)
	var h := 3.75       # tiiliosat
	var hp := 4.75      # pohjoissiipi ja kylttiosa
	# Lattia pihan tasossa kahden oven edessä. Maa laskee lounaaseen 2,8 m (kellarikerros näkyviin) ja nousee itäsiiven päässä metrin
	# (siiven itäpää ITA_X:stä on ITA_NOSTO ylempänä).
	var base := -INF
	for o: Array in [[pts[11], pts[12], 35.2], [pts[12], pts[0], 1.9]]:
		var d := ((o[1] as Vector2) - (o[0] as Vector2)).normalized()
		for z: float in [0.5, 1.5]:
			var q := (o[0] as Vector2) + d * float(o[2]) - d.orthogonal() * z
			base = maxf(base, v.h(q.x, q.y))
	base += 0.1
	var root := StaticBody3D.new()
	root.name = "Terveyskeskus"
	root.position = Vector3(0, base - 0.1, 0)
	v.add_child(root)
	var walls := _st()
	var roofs := _st()
	var bt := B.Batch.new()     # karmit, räystäät, sokkeli, syöksytorvet
	var lasit := B.Batch.new()
	var maa := func(x: float, z: float) -> float: return v.h(x, z) - root.position.y
	for i in pts.size():
		var siipi := i in [0, 1, 12]  # pohjoissiiven seinät
		var osat: Array = [[pts[i], pts[(i + 1) % pts.size()], 0.0]]  # [alku, loppu, nosto]
		if i in [8, 9, 10]:
			osat[0][2] = TERVEYS_ITA_NOSTO
			var kohta := Vector2(TERVEYS_ITA_X, pts[i].y)
			if i == 8:
				osat = [[pts[8], kohta, 0.0], [kohta, pts[9], TERVEYS_ITA_NOSTO]]
			elif i == 10:
				osat = [[pts[10], kohta, TERVEYS_ITA_NOSTO], [kohta, pts[11], 0.0]]
		for o: Array in osat:
			var a: Vector2 = o[0]
			var b: Vector2 = o[1]
			var nosto: float = o[2]
			_tk_seina(walls, bt, a, b, hp if siipi else h, i == 12, maa, nosto, -4.0, 37.4 if i == 11 else INF)
			if i != 12 and i != 11:
				_tk_ikkunat(bt, lasit, a, b, 0.9, a.distance_to(b) - 0.9, siipi, i * 31, maa, nosto)
			# Törmäys: seinäkohtaiset ohuet laatikot.
			var kork := (hp if siipi else h) + 3.0
			var cs := B.box_shape(Vector3(a.distance_to(b), kork, 0.6), Vector3.ZERO)
			cs.transform = Transform3D(Basis(Vector3.UP, -atan2(b.y - a.y, b.x - a.x)), Vector3((a.x + b.x) / 2.0, kork / 2.0 - 3.0 + nosto, (a.y + b.y) / 2.0))
			root.add_child(cs)
	# Katot: matala osa koko pohjalle ja korkea pohjoissiiven päälle, välissä porrasseinä.
	var tri := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tri.size(), 3):
		for j in 3:
			var p := pts[tri[k + j]]
			_tk_piste(roofs, Vector3(p.x, h + 0.02, p.y), Vector3.UP, Color(0.17, 0.17, 0.18), 0.0)
	var luode := pts[1]
	var kaakko := pts[12]
	KT._quad(roofs, Vector3(luode.x, hp + 0.02, luode.y), Vector3(luode.x, hp + 0.02, kaakko.y), Vector3(kaakko.x, hp + 0.02, kaakko.y), Vector3(kaakko.x, hp + 0.02, luode.y), Vector3.UP, Color(0.17, 0.17, 0.18), 0.0)
	_tk_seina(walls, bt, Vector2(luode.x, kaakko.y), kaakko, hp, false, maa, 0.0, h - 0.1)
	# Itäsiiven ylempi pää: oma katto ja porrasseinä länteen.
	var yla := h + TERVEYS_ITA_NOSTO
	KT._quad(roofs, Vector3(TERVEYS_ITA_X, yla + 0.02, pts[10].y), Vector3(TERVEYS_ITA_X, yla + 0.02, pts[9].y), Vector3(pts[9].x, yla + 0.02, pts[9].y), Vector3(pts[10].x, yla + 0.02, pts[10].y),
		Vector3.UP, Color(0.17, 0.17, 0.18), 0.0)
	_tk_seina(walls, bt, Vector2(TERVEYS_ITA_X, pts[10].y), Vector2(TERVEYS_ITA_X, pts[9].y), yla, false, maa, 0.0, h - 0.1)
	# Pihasivu (tiilisivu etelästä pohjoiseen) ja pohjoissiiven itäsivu omissa kehyksissään: x pohjoiseen, z ulos.
	var piha := _tk_kehys(root, pts[11], pts[12])
	var siipi_i := _tk_kehys(root, pts[12], pts[0])
	_tk_ikkunat(bt, lasit, pts[11], pts[12], 0.7, 32.6, false, 7, maa)
	_tk_ikkunat(bt, lasit, pts[11], pts[12], 38.6, 44.6, false, 91, maa)
	_tk_ikkunat(bt, lasit, pts[12], pts[0], 4.2, 8.6, false, 55, maa)
	_tk_ikkunat(bt, lasit, pts[12], pts[0], 9.4, 48.2, true, 23, maa)
	# Kohotettu kylttiosa: 37,4–47,6 m, 9 m syvä.
	var kx0 := 37.4
	var kx1 := pts[11].distance_to(pts[12])
	for sivu: Array in [[Vector2(kx0, 0.04), Vector2(kx1, 0.04)], [Vector2(kx1, 0.04), Vector2(kx1, -9.0)], [Vector2(kx1, -9.0), Vector2(kx0, -9.0)], [Vector2(kx0, -9.0), Vector2(kx0, 0.04)]]:
		var a2: Vector3 = piha.transform * Vector3(sivu[0].x, 0, sivu[0].y)
		var b2: Vector3 = piha.transform * Vector3(sivu[1].x, 0, sivu[1].y)
		_tk_seina(walls, bt, Vector2(a2.x, a2.z), Vector2(b2.x, b2.z), hp - 0.1, false, maa, 0.0, h - 0.5)
	var kk: Array[Vector3] = []
	for q: Vector2 in [Vector2(kx0, 0.04), Vector2(kx0, -9.0), Vector2(kx1, -9.0), Vector2(kx1, 0.04)]:
		kk.append(piha.transform * Vector3(q.x, hp - 0.08, q.y))
	KT._quad(roofs, kk[3], kk[2], kk[1], kk[0], Vector3.UP, Color(0.17, 0.17, 0.18), 0.0)
	_tk_katolla(walls, bt, lasit, piha.transform, h, hp)
	# Syöksytorvet.
	for x: float in [0.35, 11.6, 23.4, 33.0]:
		_tk_laatikko(bt, piha.transform, Vector3(x, (h - 0.1) / 2.0 + 0.1, 0.09), Vector3(0.1, h - 0.3, 0.1), TERVEYS_MUSTA)
	_commit(root, walls, roofs)
	var mi := MeshInstance3D.new()
	mi.name = "Karmit"
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	root.add_child(mi)
	var ml := MeshInstance3D.new()
	ml.name = "Lasit"
	ml.mesh = lasit.commit()
	var lm := _glass()
	lm.vertex_color_use_as_albedo = true
	lm.vertex_color_is_srgb = true
	lm.albedo_color = Color.WHITE
	lm.metallic = 0.25
	ml.material_override = lm
	ml.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ml)
	_tk_ovet(piha, siipi_i)
	var ovi: Vector3 = piha.transform * Vector3(35.2, 0, 0)
	var ulos: Vector3 = piha.transform.basis.z
	v.set("terveys_door", Vector3(ovi.x, base, ovi.z))
	v.set("terveys_out", Vector2(ulos.x, ulos.z))
	_tk_piha(v, root, piha.transform)
	_clear(v, pts, 3.0)
	return [pts]


## Seinän kehys: origo a:ssa, x seinää pitkin b:hen ja z ulos (a -> b, kun ulkopuoli jää kulkusuunnan oikealle).
static func _tk_kehys(root: Node3D, a: Vector2, b: Vector2) -> Node3D:
	var n := Node3D.new()
	n.transform = _tk_tr(a, b)
	root.add_child(n)
	return n


static func _tk_tr(a: Vector2, b: Vector2, y := 0.0) -> Transform3D:
	var d := (b - a).normalized()
	return Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(a.x, y, a.y))


## Ylin maa seinän edessä kohdassa x (puoli = puolileveys) seinän kehyksessä.
static func _tk_maa(maa: Callable, t: Transform3D, x: float, puoli: float) -> float:
	var y := -INF
	for u: float in [-1.0, 0.0, 1.0]:
		for z: float in [0.1, 0.6]:
			var q := t * Vector3(x + u * puoli, 0, z)
			y = maxf(y, float(maa.call(q.x, q.z)))
	return y - t.origin.y


static func _tk_piste(st: SurfaceTool, p: Vector3, n: Vector3, c: Color, laji: float) -> void:
	st.set_color(Color(c.r, c.g, c.b, laji))
	st.set_normal(n)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(p)


static func _tk_laatikko(bt: B.Batch, t: Transform3D, p: Vector3, koko: Vector3, c: Color) -> void:
	bt.add(B.boxm(koko), t * Transform3D(Basis.IDENTITY, p), c)


## Tiiliseinä a -> b (ulkopuoli kulkusuunnan oikealla) korkeudelle h, sokkeli ja räystäs. levy = ikkunoiden yläpuoli valkoista levyä.
## nosto = seinän lattian korkeus talon lattiasta, y0 = seinän alareuna (yli 0: porrasseinä ilman sokkelia), rx = räystään loppu.
static func _tk_seina(walls: SurfaceTool, bt: B.Batch, a: Vector2, b: Vector2, h: float, levy: bool, maa: Callable, nosto := 0.0, y0 := -4.0, rx := INF) -> void:
	var t := _tk_tr(a, b, nosto)
	var l := a.distance_to(b)
	var n := t.basis.z
	for q: Vector3 in [Vector3(0, y0, 0), Vector3(l, h, 0), Vector3(l, y0, 0), Vector3(0, y0, 0), Vector3(0, h, 0), Vector3(l, h, 0)]:
		_tk_piste(walls, t * q, n, TERVEYS_TIILI, 0.42)
	var rl := minf(l + 0.2, rx)
	_tk_laatikko(bt, t, Vector3((rl - 0.2) / 2.0, h - 0.1, 0.1), Vector3(rl + 0.2, 0.34, 0.24), TERVEYS_MUSTA)  # räystäs
	_tk_laatikko(bt, t, Vector3((rl - 0.22) / 2.0, h + 0.09, 0.12), Vector3(rl + 0.22, 0.05, 0.3), Color(0.2, 0.2, 0.21))  # räystäspelti
	if y0 < 0.0:  # sokkeli 0,45 m, alarinteessä 40 cm maasta (kellarikerros on tiiltä)
		var n_s := maxi(1, roundi(l / 3.0))
		for k in n_s:
			var yla := 0.45
			var g := _tk_maa(maa, t, (k + 0.5) * l / n_s, l / n_s / 2.0)
			if g < -1.2:
				yla = snappedf(g + 0.4, 0.15)
			_tk_laatikko(bt, t, Vector3((k + 0.5) * l / n_s, (yla + y0) / 2.0, 0.0), Vector3(l / n_s + 0.02, yla - y0, 0.05), Color(0.15, 0.145, 0.14))
	if levy:
		var x := 9.4
		while x < l - 0.6:
			_tk_laatikko(bt, t, Vector3(x + 0.54, 3.42, 0.03), Vector3(1.06, 2.3, 0.05), TERVEYS_LEVY.darkened(0.03 * float(int(x * 7.0) % 3)))
			_tk_laatikko(bt, t, Vector3(x, 3.42, 0.06), Vector3(0.05, 2.3, 0.05), Color(0.32, 0.33, 0.34))
			x += 1.08


## Kapeiden ikkunoiden nauha seinällä a -> b välillä x0..x1: tumma karmi, lasi tai kaihdin, välissä tiilipilari; joka seitsemäs on
## tummanruskea umpilevy, jossa on kaksi pyöreää venttiiliä (kuvassa). levy = levyseinän 1,08 m jako.
static func _tk_ikkunat(bt: B.Batch, lasit: B.Batch, a: Vector2, b: Vector2, x0: float, x1: float, levy: bool, siemen: int, maa: Callable, nosto := 0.0) -> void:
	var t := _tk_tr(a, b, nosto)
	var jako := 1.08
	var n := int((x1 - x0) / jako)
	if n < 1:
		return
	var vara := 0.0 if levy else (x1 - x0 - n * jako) / 2.0
	for k in n:
		var x := x0 + vara + (k + 0.5) * jako
		if not levy and (k + siemen) % 9 == 8:
			continue  # leveämpi tiilipilari ryhmien välissä
		var laji := (k * 5 + siemen) % 7
		var c := Vector3(x, 1.52, 0)
		var g := _tk_maa(maa, t, x, 0.44)
		if g < -1.75 and k % 2 == 0:  # kellarikerroksen matala ikkuna
			_tk_laatikko(bt, t, Vector3(x, -0.72, 0.015), Vector3(0.88, 0.66, 0.05), Color(0.1, 0.085, 0.08))
			_tk_laatikko(lasit, t, Vector3(x, -0.72, 0.032), Vector3(0.76, 0.54, 0.03), Color(0.09, 0.12, 0.15))
			_tk_laatikko(bt, t, Vector3(x, -1.07, 0.06), Vector3(0.92, 0.03, 0.12), TERVEYS_MUSTA)
		if g > c.y - 0.73 - 0.1:
			print("TERVEYSKESKUS TESTI VIKA: ikkuna maan alla %.2f m kohdassa %s" % [g - c.y + 0.73, t * c])
		_tk_laatikko(bt, t, c + Vector3(0, 0, 0.015), Vector3(0.88, 1.46, 0.05), Color(0.1, 0.085, 0.08))
		if laji == 6:
			_tk_laatikko(bt, t, c + Vector3(0, 0, 0.035), Vector3(0.78, 1.36, 0.03), Color(0.2, 0.13, 0.12))
			for s: float in [-0.14, 0.14]:
				bt.add(B.cyl(0.065, 0.065, 0.03, 16), t * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c + Vector3(s, 0.5, 0.055)), Color(0.88, 0.88, 0.86))
			continue
		var kaihdin := laji in [0, 2, 3, 5]
		_tk_laatikko(lasit, t, c + Vector3(0, 0, 0.032), Vector3(0.76, 1.34, 0.03), Color(0.6, 0.65, 0.68) if kaihdin else Color(0.09, 0.12, 0.15))
		if kaihdin and laji != 3:
			for r in 11:
				_tk_laatikko(bt, t, c + Vector3(0, -0.6 + r * 0.12, 0.049), Vector3(0.74, 0.012, 0.004), Color(0.42, 0.46, 0.49))
		_tk_laatikko(bt, t, c + Vector3(0, -0.76, 0.06), Vector3(0.92, 0.03, 0.12), TERVEYS_MUSTA)  # vesipelti


## Katolla: ruskea konehuone nauhaikkunoineen, hormi ja antenni, neljä kattokupua ja valkotiilinen piippu. t = pihasivun kehys.
static func _tk_katolla(walls: SurfaceTool, bt: B.Batch, lasit: B.Batch, t: Transform3D, h: float, hp: float) -> void:
	var x0 := 12.2
	var x1 := 24.4
	var z0 := -3.2
	var z1 := -8.4
	var y1 := h + 2.5
	var ruskea := Color(0.4, 0.34, 0.2)
	for q: Array in [[Vector3(x0, 0, z0), Vector3(x1, 0, z0)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)], [Vector3(x1, 0, z1), Vector3(x0, 0, z1)], [Vector3(x0, 0, z1), Vector3(x0, 0, z0)]]:
		var a: Vector3 = t * (q[0] as Vector3)
		var b: Vector3 = t * (q[1] as Vector3)
		var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
		for r: Vector3 in [Vector3(a.x, h, a.z), Vector3(b.x, y1, b.z), Vector3(b.x, h, b.z), Vector3(a.x, h, a.z), Vector3(a.x, y1, a.z), Vector3(b.x, y1, b.z)]:
			_tk_piste(walls, r, n, ruskea, 0.75)
	_tk_laatikko(bt, t, Vector3((x0 + x1) / 2.0, y1 + 0.05, (z0 + z1) / 2.0), Vector3(x1 - x0 + 0.4, 0.18, z0 - z1 + 0.4), ruskea.darkened(0.35))
	for i: Array in [[12.7, 2.0], [15.4, 2.1], [17.6, 2.1], [19.8, 2.1]]:
		_tk_laatikko(bt, t, Vector3(float(i[0]) + float(i[1]) / 2.0, h + 1.45, z0 + 0.02), Vector3(i[1], 0.85, 0.06), TERVEYS_MUSTA)
		_tk_laatikko(lasit, t, Vector3(float(i[0]) + float(i[1]) / 2.0, h + 1.45, z0 + 0.045), Vector3(float(i[1]) - 0.16, 0.7, 0.03), Color(0.09, 0.12, 0.15))
	_tk_laatikko(bt, t, Vector3(21.6, y1 + 0.75, -5.6), Vector3(1.7, 1.3, 1.5), Color(0.72, 0.74, 0.76))
	_tk_laatikko(bt, t, Vector3(25.0, h + 0.9, -4.6), Vector3(0.9, 1.3, 0.9), Color(0.6, 0.62, 0.64))
	bt.add(B.cyl(0.025, 0.03, 6.0, 8), t * Transform3D(Basis.IDENTITY, Vector3(24.9, h + 3.0, -3.4)), Color(0.5, 0.52, 0.54))
	for r: Array in [[5.6, 1.5], [5.0, 1.1], [4.4, 0.8]]:
		_tk_laatikko(bt, t, Vector3(24.9, h + float(r[0]), -3.4), Vector3(r[1], 0.02, 0.02), Color(0.5, 0.52, 0.54))
	for x: float in [27.4, 29.6, 31.8]:
		bt.add(B.cyl(0.72, 0.78, 0.34, 24), t * Transform3D(Basis.IDENTITY, Vector3(x, h + 0.18, -4.0)), TERVEYS_MUSTA)
		bt.add(B.sphere(0.68, 20), t * Transform3D(Basis.from_scale(Vector3(1, 0.42, 1)), Vector3(x, h + 0.34, -4.0)), Color(0.86, 0.89, 0.9))
	# Piippu: valkotiiltä kuten seinät.
	for q: Array in [[Vector3(39.4, 0, -6.0), Vector3(40.6, 0, -6.0)], [Vector3(40.6, 0, -6.0), Vector3(40.6, 0, -7.2)], [Vector3(40.6, 0, -7.2), Vector3(39.4, 0, -7.2)], [Vector3(39.4, 0, -7.2), Vector3(39.4, 0, -6.0)]]:
		var a: Vector3 = t * (q[0] as Vector3)
		var b: Vector3 = t * (q[1] as Vector3)
		var n := Vector3(-(b - a).z, 0, (b - a).x).normalized()
		for r: Vector3 in [Vector3(a.x, h, a.z), Vector3(b.x, hp + 2.3, b.z), Vector3(b.x, h, b.z), Vector3(a.x, h, a.z), Vector3(a.x, hp + 2.3, a.z), Vector3(b.x, hp + 2.3, b.z)]:
			_tk_piste(walls, r, n, TERVEYS_TIILI, 0.42)
	_tk_laatikko(bt, t, Vector3(40.0, hp + 2.34, -6.6), Vector3(1.36, 0.1, 1.36), TERVEYS_MUSTA)


## Ovet, katokset, kyltti ja vaakuna. piha = tiilisivun kehys, siipi = pohjoissiiven itäsivun kehys (x pohjoiseen, z ulos).
static func _tk_ovet(piha: Node3D, siipi: Node3D) -> void:
	for o: Array in [[piha, 35.2, 4.0, 2.4], [siipi, 1.9, 3.6, 2.7]]:
		var e := Node3D.new()
		(o[0] as Node3D).add_child(e)
		e.position = Vector3(o[1], 0, 0)
		var lev: float = o[2]
		var yl: float = o[3]
		B.mesh(e, B.boxm(Vector3(lev, yl, 0.08)), Vector3(0, yl / 2.0, 0.03), TERVEYS_MUSTA)
		for k in 2:  # pariovi: lasit, välipuite ja vedin
			var x := -0.52 + k * 1.04
			B.mesh(e, B.boxm(Vector3(0.86, 1.95, 0.03)), Vector3(x, 1.12, 0.075), Ikkunat.julkilasi(0.86))
			B.tube(e, Vector3(x + (0.34 if k == 0 else -0.34), 0.85, 0.13), Vector3(x + (0.34 if k == 0 else -0.34), 1.35, 0.13), 0.014, Color(0.75, 0.76, 0.78))
		B.mesh(e, B.boxm(Vector3(0.6, 1.95, 0.03)), Vector3(1.42, 1.12, 0.075), Ikkunat.julkilasi(0.6))
		B.mesh(e, B.boxm(Vector3(lev + 0.5, 0.26, 2.3)), Vector3(0, yl + 0.18, 1.15), TERVEYS_MUSTA)  # katos
		B.mesh(e, B.boxm(Vector3(lev + 0.3, 0.02, 2.1)), Vector3(0, yl + 0.045, 1.12), Color(0.62, 0.6, 0.56))
		for sx: float in [-1.0, 1.0]:
			B.tube(e, Vector3(sx * (lev / 2.0 + 0.08), -0.3, 2.12), Vector3(sx * (lev / 2.0 + 0.08), yl + 0.06, 2.12), 0.045, TERVEYS_MUSTA)
		B.mesh(e, B.boxm(Vector3(lev + 0.2, 0.5, 2.0)), Vector3(0, -0.14, 1.04), Color(0.5, 0.49, 0.47))  # laatoitettu kynnys
	var pl := B.sign_plate(siipi, "POLIKLINIKKA", Color(0.15, 0.3, 0.55), Color.WHITE, 0.2, 30, Color.WHITE, "virallinen", {"laji": Kyltit.EMALI})
	pl.position = Vector3(1.9, 2.88, 2.32)  # katoksen otsalla
	# Kylttiosa: vaakuna (punainen kilpi, valkoinen T-kuvio) ja irtokirjaimet tiilellä.
	var kyltti := B.sign_plate(piha, "VAALAN\nTERVEYSKESKUS", TERVEYS_TIILI, Color(0.12, 0.1, 0.1), 0.42, 64, TERVEYS_TIILI, "funkis", {"ruuvit": 0.0, "yksi": true})
	kyltti.position = Vector3(43.2, 3.55, 0.09)
	var vx: float = 43.2 - (kyltti.get_meta("width") as float) / 2.0 - 0.75
	piha.add_child(_tk_vaakuna(Vector3(vx, 3.55, 0.1)))


## Vaalan vaakunan kilpi seinällä: punainen kilpi, jossa valkoinen haarautuva T (kuvassa).
static func _tk_vaakuna(p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Vaakuna"
	n.position = p
	var kilpi := func(k: float, z: float, c: Color) -> void:
		var pts := PackedVector2Array([Vector2(-0.42, 0.55), Vector2(0.42, 0.55), Vector2(0.42, -0.12)])
		for i in 9:
			var a := lerpf(0.0, PI, i / 8.0)
			pts.append(Vector2(0.42 * cos(a), -0.12 - 0.46 * pow(sin(a), 0.8)))
		var st := _st()
		for i in range(1, pts.size() - 1):
			for q: Vector2 in [pts[0], pts[i], pts[i + 1]]:
				_tk_piste(st, Vector3(q.x * k, q.y * k, z), Vector3.BACK, c, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		n.add_child(mi)
	kilpi.call(1.0, 0.0, Color(0.95, 0.95, 0.94))
	kilpi.call(0.92, 0.012, Color(0.78, 0.09, 0.1))
	B.mesh(n, B.boxm(Vector3(0.2, 0.74, 0.02)), Vector3(0, -0.1, 0.018), Color(0.95, 0.95, 0.94))
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(0.3, 0.17, 0.02)), Vector3(s * 0.17, 0.3, 0.018), Color(0.95, 0.95, 0.94), Vector3(0, 0, s * 28.0))
		B.mesh(n, B.boxm(Vector3(0.32, 0.14, 0.02)), Vector3(s * 0.15, -0.36, 0.018), Color(0.95, 0.95, 0.94), Vector3(0, 0, s * 34.0))
	return n


## Pihan puoli: asfalttikenttä rakennuksen edessä, postilaatikko, punainen pyöräteline ja valaisin (kuvassa).
static func _tk_piha(v: Node3D, root: Node3D, t: Transform3D) -> void:
	var alue := Node3D.new()
	alue.name = "Terveyskeskuksen piha"
	alue.transform = Transform3D(t.basis, Vector3(t.origin.x, 0, t.origin.z))
	root.add_child(alue)
	var gy := func(x: float, z: float) -> float:
		var q := alue.transform * Vector3(x, 0, z)
		return v.h(q.x, q.z) - root.position.y
	KT._asfaltti(v, alue, Rect2(3.0, 0.6, 43.0, 15.0), gy)
	var maa := func(x: float, z: float) -> Vector3: return Vector3(x, gy.call(x, z), z)
	var posti: Vector3 = maa.call(41.3, 1.5)
	B.tube(alue, posti - Vector3(0, 0.3, 0), posti + Vector3(0, 1.0, 0), 0.03, Color(0.4, 0.41, 0.42))
	B.mesh(alue, B.boxm(Vector3(0.36, 0.46, 0.28)), posti + Vector3(0, 1.12, 0.0), Color(0.93, 0.5, 0.08))
	B.mesh(alue, B.boxm(Vector3(0.24, 0.02, 0.01)), posti + Vector3(0, 1.24, 0.145), Color(0.1, 0.1, 0.1))
	var puna := Color(0.75, 0.12, 0.08)
	var teline: Vector3 = maa.call(45.0, 2.2)
	for k in 7:
		var x := -1.2 + k * 0.4
		var y0: float = (maa.call(45.0 + x, 2.2) as Vector3).y - teline.y
		B.tube(alue, teline + Vector3(x, y0 - 0.2, 0.25), teline + Vector3(x, 0.72, 0.25), 0.017, puna)
		B.tube(alue, teline + Vector3(x, 0.72, 0.25), teline + Vector3(x, 0.72, -0.25), 0.017, puna)
		B.tube(alue, teline + Vector3(x, 0.72, -0.25), teline + Vector3(x, y0 - 0.2, -0.25), 0.017, puna)
	for z: float in [-0.25, 0.25]:
		B.tube(alue, teline + Vector3(-1.3, 0.72, z), teline + Vector3(1.3, 0.72, z), 0.022, puna)
	var valo: Vector3 = maa.call(24.0, 16.4)
	B.tube(alue, valo - Vector3(0, 0.4, 0), valo + Vector3(0, 5.2, 0), 0.055, Color(0.62, 0.64, 0.65))
	var kupu := B.mesh(alue, B.sphere(0.3, 16), valo + Vector3(0, 5.25, 0), Color(0.88, 0.88, 0.84))
	kupu.scale = Vector3(1.0, 0.45, 1.0)


static func _poly_of(v: Node3D, id: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for bd in v.data.buildings:
		if int(bd.id) == id:
			for q in bd.pts:
				pts.append(Vector2(q[0], q[1]))
	return pts


# --- Ala-aste Alatalo ---------------------------------------------------------------------------------------------

const ALATALO_O := Vector2(8183.7, -6138.4)
const ALATALO_AX := Vector2(-0.079, 0.9969)  # v kasvaa länteen: julkisivu v = 35,8 Koulutielle (+z)


static func _alatalo(v: Node3D) -> Array:
	var o := ALATALO_O
	var ax := ALATALO_AX
	var root := _root(v, "Alatalo", o, ax, [Vector2(21.2, 17.2), Vector2(58.5, 17.2), Vector2(58.5, 35.8), Vector2(0, 38.6)])
	var walls := _st()
	var roofs := _st()
	# Päärakennus u 21,2–58,5, v 17,2–35,8: kellari (harmaa pelti) + kaksi kerrosta, räystäs 9,6, harja 13.
	KT._wall_box(walls, 21.2, 58.5, 17.2, 35.8, 0.0, 1.4, Color(0.62, 0.63, 0.63), 0.0)
	KT._wall_box(walls, 21.2, 58.5, 17.2, 35.8, 1.4, 9.6, SCHOOL_YEL, 0.5)
	KT._gable_roof_x(roofs, walls, 21.2, 58.5, 17.2, 35.8, 9.6, 13.0, 0.6, SCHOOL_YEL, RED_ROOF, 1.0, 0.5)
	# Länsisiipi u 0–22,2, v 26,9–38,6: kaksi kerrosta, harja u-suunnassa.
	KT._wall_box(walls, 0.0, 22.2, 26.9, 38.6, 0.0, 7.2, SCHOOL_YEL, 0.5)
	KT._gable_roof_x(roofs, walls, 0.0, 22.2, 26.9, 38.6, 7.2, 9.6, 0.5, SCHOOL_YEL, RED_ROOF, 1.0, 0.5)
	# Matala yhdyskäytävä u 16,1–21,2, v 0–17,2.
	KT._wall_box(walls, 16.1, 21.2, 0.0, 17.2, 0.0, 3.4, SCHOOL_YEL, 0.5)
	_flat(roofs, 15.9, 21.4, -0.2, 17.4, 3.5, Color(0.3, 0.3, 0.32))
	_commit(root, walls, roofs)
	_box_col(root, 21.2, 58.5, 17.2, 35.8, 9.6)
	_box_col(root, 0.0, 22.2, 26.9, 38.6, 7.2)
	_box_col(root, 16.1, 21.2, 0.0, 17.2, 3.4)
	# Julkisivu (v = 35,8, katsoo +z): isot ikkunat kahdessa kerroksessa, alla punatiilipaneelit, kellari-ikkunat;
	# keskellä lasitettu porraskäytävä ja punakattoinen katos.
	var fz := 35.8
	var mid := 40.0
	for k in 11:
		var x := 23.4 + k * 3.25
		if absf(x - mid) < 1.8:
			continue
		for fl in 2:
			var y := 3.4 + fl * 3.4
			KT._win(root, x, y, fz, 2.3, 1.9, "z+")
			B.mesh(root, B.boxm(Vector3(2.4, 0.9, 0.06)), Vector3(x, y - 1.55, fz + 0.04), BRICK)
		KT._win(root, x, 0.8, fz, 1.6, 0.7, "z+", false)
	B.mesh(root, B.boxm(Vector3(2.4, 6.8, 0.08)), Vector3(mid, 5.2, fz + 0.05), Ikkunat.julkilasi(2.4))
	for y in [2.2, 4.0, 5.6, 7.6]:
		B.mesh(root, B.boxm(Vector3(2.5, 0.08, 0.1)), Vector3(mid, y, fz + 0.1), FRAME)
	B.mesh(root, B.boxm(Vector3(2.5, 0.7, 0.08)), Vector3(mid, 8.5, fz + 0.05), SCHOOL_YEL.darkened(0.05))
	var cpm := PrismMesh.new()
	cpm.size = Vector3(4.6, 0.9, 3.4)
	var canopy := B.mesh(root, cpm, Vector3(mid, 3.6, fz + 1.7), RED_ROOF)
	canopy.rotation.y = 0.0
	B.mesh(root, B.boxm(Vector3(4.6, 0.7, 0.05)), Vector3(mid, 3.2, fz + 3.4), Color(0.7, 0.71, 0.72))
	for s in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.12, 3.1, 0.12)), Vector3(mid + s * 2.1, 1.55, fz + 3.2), RED_ROOF)
	B.mesh(root, B.boxm(Vector3(2.2, 2.4, 0.08)), Vector3(mid, 1.2, fz + 0.06), Color(0.3, 0.2, 0.15))
	for x in [23.0, 31.0, 49.0, 57.0]:
		B.mesh(root, B.boxm(Vector3(0.14, 9.0, 0.14)), Vector3(x, 4.6, fz + 0.12), RED_ROOF)  # syöksytorvet
	# Takasivu (v = 17,2) ja päädyt.
	for k in 11:
		var x := 23.4 + k * 3.25
		for fl in 2:
			KT._win(root, x, 3.4 + fl * 3.4, 17.2, 1.4, 1.6, "z-")
	for vz in [22.0, 27.0, 31.0]:
		for fl in 2:
			KT._win(root, vz, 3.4 + fl * 3.4, 58.5, 1.4, 1.6, "x+")
	# Siiven julkisivu (v = 38,6) ja katos.
	for k in 6:
		for fl in 2:
			KT._win(root, 2.0 + k * 3.2, 2.0 + fl * 3.0, 38.6, 1.6, 1.5, "z+")
	B.mesh(root, B.boxm(Vector3(4.0, 0.3, 2.6)), Vector3(19.5, 3.0, 39.9), RED_ROOF)
	# Kenttä ja piha (asfaltti) julkisivun edessä.
	var yard := B.mesh(root, B.boxm(Vector3(40.0, 0.05, 12.0)), Vector3(38.0, 0.12, 42.0), Color(0.34, 0.34, 0.35))
	yard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var main := _world_rect(o, ax, 21.2, 58.5, 17.2, 35.8)
	_clear(v, _world_rect(o, ax, -2.0, 60.0, -2.0, 50.0), 0.0)
	return [main, _world_rect(o, ax, 0.0, 22.2, 26.9, 38.6), _world_rect(o, ax, 16.1, 21.2, 0.0, 17.2)]


# --- Yläaste (purettu 2012) ---------------------------------------------------------------------------------------

## Pohja MML:n maastokartasta 1996 (lehti 342310 Vaala, "K"-merkintä; Paitulin georeferoitu kartta, 1,7 m/px):
## ristinmuotoinen koulu urheilukentän itäpuolella (keskipiste 8060 / −6183; tänään leikkipaikka OSM 1009304912).
## Kehys maailman suuntainen: u = x − 8025 (itään), v = z + 6223 (etelään). Päärakennus u 36,5–53,5, v 5–59,
## poikkisiipi länteen u 8–53,5, v 33,5–44,5 (ortokuva 2010: ei itäsiipeä, vaan itäpuolella kaksi katosta). Korkeudet
## käyttäjän kuvasta (kaksi kerrosta, tasakatto, kello). Commons "A new school building in Vaala 1961" (JOKAKAL3B-9135,
## Museovirasto CC BY 4.0: Vaalan kunnallisen keskikoulun uusi rakennus; käyttäjä: kuvattu ala-asteelta päin eli idästä):
## pystylaudoitus ikkunanauhojen välissä, sisäänkäyntikatos, korkea porrashuoneen lasiseinä, katettu käytävä, lipputanko.
static func _ylaaste(v: Node3D) -> Array:
	var o := Vector2(8025.0, -6223.0)  # 1996 kartan siirto +5/-8 m (laservertailu 2026-12) huomioitu
	var ax := Vector2(1.0, 0.0)
	# Ortokuva 2010 (MML, rakennus vielä pystyssä): päärakennus u 36,5–53,5, poikkisiipi länteen u 8–53,5; idän puolella
	# ei siipeä vaan kaksi matalaa katosta: katettu käytävä u 53,5–66,5, v 20–24,5 ja sisäänkäyntikatos u 53,5–64,
	# v 38–48. Pääsisäänkäynti itään (Alatalon ja paikoituksen puolelle), samoin kukkapenkki itäpihalla.
	var parts := [[36.5, 53.5, 5.0, 59.0], [8.0, 53.5, 33.5, 44.5]]
	var corners: Array = []
	for p: Array in parts:
		corners.append(Vector2(p[0], p[2]))
		corners.append(Vector2(p[1], p[3]))
	var root := _root(v, "Ylaaste", o, ax, corners)
	var walls := _st()
	var roofs := _st()
	var yel := Color(0.9, 0.76, 0.42)
	var dark := Color(0.3, 0.3, 0.3)
	var polys: Array = []
	for p: Array in parts:
		KT._wall_box(walls, p[0], p[1], p[2], p[3], 0.0, 7.4, yel, 0.75)  # pystylaudoitus (1961 kuva)
		_flat(roofs, p[0] - 0.3, p[1] + 0.3, p[2] - 0.3, p[3] + 0.3, 7.6, Color(0.32, 0.32, 0.33))
		B.mesh(root, B.boxm(Vector3(p[1] - p[0] + 0.6, 0.35, p[3] - p[2] + 0.6)), Vector3((p[0] + p[1]) / 2.0, 7.55, (p[2] + p[3]) / 2.0), FRAME)
		_box_col(root, p[0], p[1], p[2], p[3], 7.4)
		polys.append(_world_rect(o, ax, p[0], p[1], p[2], p[3]))
	_commit(root, walls, roofs)
	var ex := 53.5  # itäjulkisivu
	# Porrashuoneen korkea lasiseinä sisäänkäyntikatoksen eteläpään (kuvassa vasen pää) yläpuolella ja takana: ylempi osa
	# katoksen yllä, alaosa katoksen alla ovien ympärillä (1961 kuva).
	B.mesh(root, B.boxm(Vector3(0.08, 6.4, 5.0)), Vector3(ex + 0.05, 3.7, 45.5), Ikkunat.julkilasi(5.0))
	for k in 6:
		B.mesh(root, B.boxm(Vector3(0.1, 6.4, 0.08)), Vector3(ex + 0.1, 3.7, 43.0 + k * 1.0), FRAME)
	for y in [2.4, 4.4, 6.0]:
		B.mesh(root, B.boxm(Vector3(0.1, 0.08, 5.0)), Vector3(ex + 0.1, y, 45.5), FRAME)
	# Sisäänkäyntikatos: tasakatto, valkoinen otsalauta, ohuet pilarit; pariovet ja kello katoksen yllä.
	B.mesh(root, B.boxm(Vector3(10.5, 0.16, 10.0)), Vector3(ex + 5.25, 2.9, 43.0), Color(0.5, 0.5, 0.5))
	B.mesh(root, B.boxm(Vector3(10.6, 0.32, 10.1)), Vector3(ex + 5.25, 2.85, 43.0), FRAME)
	for pu in [ex + 4.0, ex + 7.0, ex + 10.2]:
		for pv in [38.3, 47.7]:
			B.mesh(root, B.boxm(Vector3(0.12, 2.8, 0.12)), Vector3(pu, 1.4, pv), dark)
	for dv in [44.5, 46.5]:
		B.mesh(root, B.boxm(Vector3(0.08, 2.3, 2.0)), Vector3(ex + 0.05, 1.15, dv), Color(0.3, 0.22, 0.15))
		B.mesh(root, B.boxm(Vector3(0.09, 1.2, 0.7)), Vector3(ex + 0.08, 1.5, dv), Ikkunat.julkilasi(0.7))
	var clock := B.mesh(root, B.cyl(0.55, 0.55, 0.1, 20), Vector3(ex + 0.1, 4.2, 39.5), FRAME, Vector3(0, 0, 90))  # katoksen pohjoispään yllä
	B.mesh(clock, B.boxm(Vector3(0.12, 0.4, 0.05)), Vector3(0.06, 0.12, 0.0), Color(0.1, 0.1, 0.1))
	B.mesh(clock, B.boxm(Vector3(0.12, 0.05, 0.3)), Vector3(0.06, 0.0, 0.12), Color(0.1, 0.1, 0.1))
	# Katettu käytävä itään (kapea tasakatto pilarien varassa).
	B.mesh(root, B.boxm(Vector3(13.0, 0.24, 4.5)), Vector3(ex + 6.5, 2.7, 22.25), FRAME)
	for k in 4:
		for pv in [20.2, 24.3]:
			B.mesh(root, B.boxm(Vector3(0.1, 2.6, 0.1)), Vector3(ex + 3.5 + k * 3.0, 1.3, pv), dark)
	# Lipputanko itäpihalla ja kaksi piippua katolla.
	B.mesh(root, B.cyl(0.06, 0.08, 11.0, 8), Vector3(ex + 13.0, 5.5, 50.0), FRAME)
	for pv in [12.0, 50.0]:
		B.mesh(root, B.boxm(Vector3(0.8, 1.2, 0.8)), Vector3(45.0, 8.2, pv), Color(0.55, 0.53, 0.5))
	# Ikkunanauhat (1961 kuva: isot, valkoiset puitteet): itäjulkisivu koko pituudelta paitsi lasiseinän ja ovien kohdalla,
	# länsijulkisivu paitsi poikkisiiven kohdalla, poikkisiiven pitkät sivut.
	for fl in 2:
		var y := 2.2 + fl * 3.3
		for k in 17:
			var vz := 6.6 + k * 3.1
			if vz > 41.5 and vz < 49.5:
				continue  # lasiseinä ja ovet
			if fl == 0 and vz > 37.5 and vz < 41.5:
				continue  # kello ja katoksen pohjoispää
			KT._win(root, vz, y, ex, 2.6, 1.8, "x+")
			if vz < 32.5 or vz > 45.5:
				KT._win(root, vz, y, 36.5, 2.6, 1.8, "x-")
		for k in 9:
			var ux := 9.6 + k * 3.1
			KT._win(root, ux, y, 33.5, 2.6, 1.8, "z-")
			KT._win(root, ux, y, 44.5, 2.6, 1.8, "z+")
	# Kukkapenkki ja pyörätelineet itäpihalla (ortokuva 2010), asfalttipiha sisäänkäynnin edessä.
	B.mesh(root, B.boxm(Vector3(11.0, 0.6, 9.0)), Vector3(82.0, 0.3, 39.5), BRICK)
	B.mesh(root, B.boxm(Vector3(10.6, 0.1, 8.6)), Vector3(82.0, 0.62, 39.5), Color(0.3, 0.42, 0.2))
	for k in 6:
		B.mesh(root, B.boxm(Vector3(0.6, 0.6, 0.05)), Vector3(ex + 2.0, 0.3, 26.5 + k * 0.8), Color(0.6, 0.6, 0.62))
	# Asfalttikenttä (ortokuva 2010): itäjulkisivulta tielle ja etelään paikoitukseen, maanpinnan mukaan.
	var lot := PackedVector2Array()
	for q: Vector2 in [Vector2(53.5, 17.5), Vector2(76.5, 17.5), Vector2(98.0, 41.0), Vector2(98.0, 69.0), Vector2(90.0, 90.5),
			Vector2(53.0, 90.5), Vector2(35.0, 62.5), Vector2(53.5, 62.5)]:
		lot.append(o + q)  # kehys maailman suuntainen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	v._poly_surface(st, lot, 0.045)  # vaala.gd LIFT_ASPHALT
	var lm := MeshInstance3D.new()
	lm.mesh = st.commit()
	lm.material_override = v._surf_mat("asphalt")
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(lm)
	_clear(v, _world_rect(o, ax, 2.0, 70.0, 1.0, 63.0), 0.0)
	_clear(v, lot, 1.0)  # puut pois asfaltilta, pihan puusaarekkeet jäävät
	return polys


# --- Vesitorni ----------------------------------------------------------------------------------------------------

## Punatiilinen neliötorni veturitallin länsipäässä (laser: keskipiste 8062,5 / −5808, 7 × 7 m, 17–18 m).
static func _vesitorni(v: Node3D) -> Array:
	var c := Vector2(8062.5, -5808.5)
	var ax := Vector2(0.993, 0.1178)
	var ay := Vector2(-ax.y, ax.x)
	var w := 7.0
	var o := c - ax * w / 2.0 - ay * w / 2.0
	var root := _root(v, "Vesitorni", o, ax, [Vector2(0, 0), Vector2(w, 0), Vector2(w, w), Vector2(0, w)])
	var walls := _st()
	var roofs := _st()
	var brick := Color(0.62, 0.3, 0.22)
	KT._wall_box(walls, 0.0, w, 0.0, w, 0.0, 15.5, brick, 0.5)
	KT._hip_roof(roofs, 0.0, w, 0.0, w, 15.5, 17.6, 0.5)
	_commit(root, walls, roofs)
	_box_col(root, 0.0, w, 0.0, w, 15.5)
	B.mesh(root, B.boxm(Vector3(w + 0.3, 0.35, w + 0.3)), Vector3(w / 2.0, 9.9, w / 2.0), brick.darkened(0.15))  # räystäslista
	B.mesh(root, B.boxm(Vector3(w + 0.2, 0.25, w + 0.2)), Vector3(w / 2.0, 10.3, w / 2.0), brick.darkened(0.1))
	B.mesh(root, B.boxm(Vector3(w + 0.4, 0.6, w + 0.4)), Vector3(w / 2.0, 0.3, w / 2.0), Color(0.4, 0.39, 0.37))
	for side in 4:
		var s := Node3D.new()
		s.position = Vector3(w / 2.0, 0, w / 2.0)
		s.rotation.y = side * PI / 2.0
		root.add_child(s)
		for x in [-1.6, 0.0, 1.6]:
			B.mesh(s, B.boxm(Vector3(0.5, 6.0, 0.08)), Vector3(x, 5.5, -w / 2.0 - 0.03), brick.darkened(0.25))  # lisenat
		for x in [-1.6, 1.6]:
			B.mesh(s, B.boxm(Vector3(0.7, 1.6, 0.08)), Vector3(x, 7.4, -w / 2.0 - 0.04), Ikkunat.julkilasi(0.7))
			B.mesh(s, B.cyl(0.35, 0.35, 0.08, 12), Vector3(x, 8.2, -w / 2.0 - 0.04), Ikkunat.julkilasi(0.6), Vector3(90, 0, 0))
		B.mesh(s, B.boxm(Vector3(0.6, 1.3, 0.08)), Vector3(0, 13.4, -w / 2.0 - 0.04), Ikkunat.julkilasi(0.6))
		B.mesh(s, B.cyl(0.3, 0.3, 0.08, 12), Vector3(0, 14.05, -w / 2.0 - 0.04), Ikkunat.julkilasi(0.6), Vector3(90, 0, 0))
	_clear(v, _world_rect(o, ax, -6.0, w + 6.0, -6.0, w + 6.0), 0.0)
	return [_world_rect(o, ax, 0.0, w, 0.0, w)]
