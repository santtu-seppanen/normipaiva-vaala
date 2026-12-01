extends RefCounted
## Vaalan kylänraitti (Vaalantie kunnantalon kohdalla) kuvien mukaan: Commons File:Vaala_municipality.JPG (SeppVei
## 29.6.2008, PD; kamera matkustajakodin vierestä länteen) ja Laskumiehen kuvat (Wikipedia 2022, hannuasikainen.fi).
## - Matkustajakoti, Vaalantie 16 (OSM way 508285462; puuttui 1:1-datasta): punainen kaksikerroksinen puutalo,
##   tumma harjakatto tien suuntaan, tienpuoleisella pitkällä sivulla kaksi kärrynpyörää, markiisit ja hyllylista
##   (käyttäjän talvikuvat), etelään siipi jonka länsisivulla viisi markiisi-ikkunaa, länsipäädyssä parveke (2022).
##   Laser 2022: harja 9–10 m. Purettiin 2024 uuden viraston tieltä.
## - Pohjoispuolella lännestä itään: Osuuspankin talo (Vaalantie 19, 225699564; ruskea tasakattoinen pankkiosa,
##   katolla OSUUSPANKKI, markiisit, lipputangot, itäpäässä korkeampi beige tiiliosa postin merkillä; Commons
##   Vaalantie_19_Vaala_0971-2.jpg 2019 näyttää saman talon apteekkina) ja punatiilinen liiketalo, jossa tumma
##   yläkerta, markiisit ja i-kyltti (225699582).
## Nämä OSM-talot jätetään yleiseltä rakentajalta pois (vaala.gd _build_buildings, IDS).

const B := preload("res://scripts/build.gd")
const KT := preload("res://scripts/vaala_kunnantalo.gd")

const OSUUSPANKKI_ID := 225699564  # Vaalantie 19: Osuuspankki ja itäpään beige tiiliosa (posti 2008, apteekki 2019)
const INFO_ID := 225699582         # punatiilinen liiketalo, tumma yläkerta (Lahjapuoti, Oulujärvi-info 2008)
const VAALANTIE3_ID := 225699579   # Vaalantie 3: tiilitorninen toimistotalo (Commons Vaalantie_3_Vaala_0975-1.jpg 2019)
const IDS := [OSUUSPANKKI_ID, INFO_ID, VAALANTIE3_ID]
const T := preload("res://scripts/vaala_talot.gd")

## Vaalantien keskiviiva (OSM 5108927) kunnantalon kohdalla: talojen julkisivut sitä kohti.
const ROAD := [Vector2(8110.0, -5909.0), Vector2(8140.0, -5932.0), Vector2(8192.0, -5968.0), Vector2(8262.0, -6018.0), Vector2(8308.0, -6052.0)]

const WOOD_RED := Color(0.56, 0.15, 0.12)
const ROOF_DARK := Color(0.2, 0.2, 0.22)
const FRAME := Color(0.95, 0.95, 0.93)


static func build(v: Node3D) -> Array:
	var polys: Array = []
	polys.append(_matkustajakoti(v))
	polys.append_array(_vaalantie3(v))
	polys.append_array(_krauta(v))
	for bd in v.data.buildings:
		if not int(bd.id) in IDS:
			continue
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		polys.append(pts)
		var fr := _frame(v, pts)
		match int(bd.id):
			OSUUSPANKKI_ID:
				_osuuspankki(v, fr)
			INFO_ID:
				_info(v, fr)
	return polys


## Suorakaiteen kehys: root (StaticBody3D) keskellä maan alimmassa kohdassa, x pitkä sivu, -z = julkisivu tielle.
static func _frame(v: Node3D, pts: PackedVector2Array) -> Dictionary:
	var ob: Dictionary = v.call("_obb", pts)
	var c: Vector2 = ob.center
	var ax: Vector2 = ob.ax
	var ay: Vector2 = ob.ay
	var size: Vector2 = ob.size
	var near := _road_near(c)
	var n := ay if ay.dot(near - c) > 0.0 else -ay  # julkisivun normaali tielle
	var zw := -n
	var xw := Vector2(zw.y, -zw.x)  # Y × Z
	var base := INF
	for p in pts:
		base = minf(base, v.h(p.x, p.y))
	var root := StaticBody3D.new()
	root.transform = Transform3D(Basis(Vector3(xw.x, 0, xw.y), Vector3.UP, Vector3(zw.x, 0, zw.y)), Vector3(c.x, base - 0.1, c.y))
	v.add_child(root)
	var L := size.x if absf(ax.dot(xw)) > 0.7 else size.y
	var D := size.y if absf(ax.dot(xw)) > 0.7 else size.x
	return {"root": root, "L": L, "D": D}


static func _road_near(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in ROAD.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, ROAD[i], ROAD[i + 1])
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


static func _commit(root: Node3D, walls: SurfaceTool, roofs: SurfaceTool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = walls.commit()
	mi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	root.add_child(mi)
	var mr := MeshInstance3D.new()
	mr.mesh = roofs.commit()
	mr.material_override = B.shader_mat("res://shaders/roof.gdshader")
	root.add_child(mr)


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Markiisi: kalteva kangas ja etuhelma, raidat vuorovärein (col2 = Color.TRANSPARENT: yksivärinen).
static func _awning(root: Node3D, x: float, y: float, z: float, w: float, col: Color, col2 := Color.TRANSPARENT) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	root.add_child(n)
	var stripes := 1 if col2 == Color.TRANSPARENT else int(w / 0.3)
	for k in stripes:
		var cc := col if k % 2 == 0 else col2
		var sw := w / stripes
		var sx := -w / 2.0 + sw * (k + 0.5)
		var top := B.mesh(n, B.boxm(Vector3(sw, 0.03, 1.0)), Vector3(sx, -0.25, -0.45), cc)
		top.rotation.x = deg_to_rad(-28.0)
		B.mesh(n, B.boxm(Vector3(sw, 0.22, 0.03)), Vector3(sx, -0.6, -0.9), cc)


static func _shop_window(root: Node3D, x: float, z: float, w: float, hh: float, y := 1.4) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.2, 0.27, 0.33)
	glass.metallic = 0.6
	glass.roughness = 0.08
	B.mesh(root, B.boxm(Vector3(w + 0.16, hh + 0.16, 0.08)), Vector3(x, y, z - 0.03), FRAME)
	var g := B.mesh(root, B.boxm(Vector3(w, hh, 0.08)), Vector3(x, y, z - 0.06), Color.BLACK)
	g.material_override = glass


# --- Matkustajakoti ------------------------------------------------------------------------------------------------

## Kehys: X = itään (Vaalantien suuntaan), Z = etelään tieltä pois; origo siiven luoteiskulmassa (kunnantalon kehyksessä
## 74,6 / −15,1; OSM-pohja käännetty: a = 0,992 AX + 0,127 AZ). Talvikuvat (käyttäjä) ja Commons 2008: tien puolella pitkä
## sivu, harja tien suuntaan ja päädyt sivuilla.
## Pohjoisosa X −6,2–11,3, Z −0,3–7,3: julkisivu tielle; länsipäädyssä parveke (Wikipedia 2022), itäpäädyssä markiisi.
## Siipi X 0–11,3, Z 7,3–22,2 etelään: harja Z-suunnassa, länsisivulla viisi markiisi-ikkunaa (2022), pääty etelään.
static func _matkustajakoti(v: Node3D) -> PackedVector2Array:
	var ka := Vector2(0.992, 0.127)
	var kb := Vector2(-0.127, 0.992)
	var a_w: Vector2 = KT.AX * ka.x + KT.AZ * ka.y
	var b_w: Vector2 = KT.AX * kb.x + KT.AZ * kb.y
	var o: Vector2 = KT.to_world(74.6, -15.1)
	var at := func(x: float, z: float) -> Vector2:
		return o + a_w * x + b_w * z
	var corners := [Vector2(-6.2, -0.3), Vector2(11.3, -0.3), Vector2(11.3, 22.2), Vector2(0.0, 22.2), Vector2(0.0, 7.3), Vector2(-6.2, 7.3)]
	var poly := PackedVector2Array()
	var base := INF
	for c: Vector2 in corners:
		var w: Vector2 = at.call(c.x, c.y)
		poly.append(w)
		base = minf(base, v.h(w.x, w.y))
	var root := StaticBody3D.new()
	root.name = "Matkustajakoti"
	root.transform = Transform3D(Basis(Vector3(a_w.x, 0, a_w.y), Vector3.UP, Vector3(b_w.x, 0, b_w.y)), Vector3(o.x, base - 0.1, o.y))
	v.add_child(root)
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -6.2, 11.3, -0.3, 7.3, 0.0, 6.3, WOOD_RED, 1.0)
	KT._gable_roof_x(roofs, walls, -6.2, 11.3, -0.3, 7.3, 6.3, 9.0, 0.5, WOOD_RED, ROOF_DARK, 1.0, 1.0)
	KT._wall_box(walls, 0.0, 11.3, 7.3, 22.2, 0.0, 6.3, WOOD_RED, 1.0)
	KT._gable_roof_z(roofs, walls, 0.0, 11.3, 7.3, 22.2, 6.3, 9.6, 0.5, WOOD_RED, false, ROOF_DARK, 1.0, 1.0)
	_commit(root, walls, roofs)
	B.mesh(root, B.boxm(Vector3(17.7, 0.5, 7.8)), Vector3(2.55, 0.25, 3.5), Color(0.4, 0.38, 0.36))
	B.mesh(root, B.boxm(Vector3(11.5, 0.5, 15.1)), Vector3(5.65, 0.25, 14.75), Color(0.4, 0.38, 0.36))
	for part: Array in [[Vector3(17.5, 6.3, 7.6), Vector3(2.55, 3.15, 3.5)], [Vector3(11.3, 6.3, 14.9), Vector3(5.65, 3.15, 14.75)]]:
		root.add_child(B.box_shape(part[0], part[1]))
	B.mesh(root, B.boxm(Vector3(0.6, 1.2, 0.6)), Vector3(5.0, 9.3, 3.5), Color(0.5, 0.22, 0.17))  # piippu
	# Valkoiset nurkkalaudat ja syöksytorvet.
	for c: Vector2 in [Vector2(11.3, -0.3), Vector2(-6.2, -0.3), Vector2(11.3, 22.2), Vector2(0.0, 22.2), Vector2(-6.2, 7.3)]:
		B.mesh(root, B.boxm(Vector3(0.2, 6.3, 0.2)), Vector3(c.x, 3.15, c.y), FRAME)
	# Tienpuoleinen julkisivu (Z = -0,3, katsoo -z:aan), idästä länteen kuten kelkkakuvassa.
	var fz := -0.3
	_door(root, 9.3, fz)
	_door(root, 2.0, fz)
	for wx in [10.6, 7.0, 4.6]:
		KT._win(root, wx, 1.9, fz, 1.4, 1.3, "z-")
	_shop_window(root, -0.8, fz, 2.4, 1.7)
	KT._win(root, -4.2, 1.9, fz, 1.4, 1.3, "z-")
	for wx in [6.9, 4.3]:
		KT._win(root, wx, 4.6, fz, 1.5, 1.2, "z-")
		for k in 2:  # ruutujako
			B.mesh(root, B.boxm(Vector3(1.4, 0.04, 0.04)), Vector3(wx, 4.4 + k * 0.4, fz - 0.12), FRAME)
	for wx in [10.4, -0.8, -4.2]:
		KT._win(root, wx, 4.6, fz, 1.2, 1.1, "z-")
		_awning(root, wx, 5.5, fz - 0.05, 1.6, Color(0.55, 0.5, 0.42))
	for wx in [8.6, 2.0]:
		_wheel(root, Vector3(wx, 4.6, fz - 0.15))
	B.mesh(root, B.boxm(Vector3(8.2, 0.12, 0.35)), Vector3(5.6, 3.35, fz - 0.2), WOOD_RED.darkened(0.1))  # hyllylista
	B.mesh(root, B.boxm(Vector3(8.2, 0.05, 0.05)), Vector3(5.6, 3.42, fz - 0.37), FRAME)
	# Itäpääty (X = 11,3): kaksi kerrosta ikkunoita, ullakon ikkuna markiisilla (kelkkakuva).
	for zz in [2.0, 5.3]:
		KT._win(root, zz, 1.9, 11.3, 1.0, 1.3, "x+")
		KT._win(root, zz, 4.6, 11.3, 1.0, 1.3, "x+")
	KT._win(root, 3.5, 7.4, 11.3, 0.7, 0.8, "x+")
	var ea := Node3D.new()
	ea.position = Vector3(11.35, 0, 3.5)
	ea.rotation.y = -PI / 2.0  # markiisin -z (ulos) itään (+X)
	root.add_child(ea)
	_awning(ea, 0.0, 8.15, 0.0, 1.0, Color(0.55, 0.5, 0.42))
	# Länsipääty (X = -6,2) parvekkeineen (valkoinen kaide) ja alakerran ikkunat.
	KT._win(root, 1.5, 1.9, -6.2, 1.2, 1.3, "x-")
	KT._win(root, 5.5, 1.9, -6.2, 1.2, 1.3, "x-")
	B.mesh(root, B.boxm(Vector3(0.08, 2.1, 1.0)), Vector3(-6.25, 4.3, 3.5), FRAME)
	B.mesh(root, B.boxm(Vector3(0.1, 1.9, 0.8)), Vector3(-6.3, 4.3, 3.5), Color(0.4, 0.3, 0.22))
	B.mesh(root, B.boxm(Vector3(1.3, 0.15, 3.4)), Vector3(-6.85, 3.25, 3.5), Color(0.5, 0.45, 0.4))
	for k in 12:
		B.mesh(root, B.boxm(Vector3(0.04, 0.9, 0.04)), Vector3(-7.45, 3.8, 1.9 + k * 0.29), FRAME)
	B.mesh(root, B.boxm(Vector3(0.06, 0.06, 3.4)), Vector3(-7.45, 4.25, 3.5), FRAME)
	for sd in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(1.2, 0.06, 0.06)), Vector3(-6.85, 4.25, 3.5 + sd * 1.7), FRAME)
	KT._win(root, 3.5, 7.2, -6.2, 0.7, 0.7, "x-", false)
	# Siiven länsisivu (X = 0, Z 7,3–22,2): yläkerran viisi ikkunaa raidallisin markiisein, alakerrassa ovi ja ikkunat.
	for k in 5:
		var zz := 9.0 + k * 2.9
		KT._win(root, zz, 4.5, 0.0, 1.1, 1.3, "x-")
		var aw := Node3D.new()
		aw.position = Vector3(-0.05, 0, zz)
		aw.rotation.y = PI / 2.0  # markiisin -z (ulos) länteen (-X)
		root.add_child(aw)
		_awning(aw, 0.0, 5.55, 0.0, 1.4, Color(0.92, 0.88, 0.78), Color(0.75, 0.62, 0.45))
	for zz in [9.5, 12.0, 17.5, 20.0]:
		KT._win(root, zz, 1.9, 0.0, 1.2, 1.3, "x-")
	B.mesh(root, B.boxm(Vector3(0.08, 2.2, 1.1)), Vector3(-0.05, 1.6, 14.8), FRAME)
	B.mesh(root, B.boxm(Vector3(0.08, 2.0, 0.9)), Vector3(-0.08, 1.55, 14.8), Color(0.45, 0.35, 0.25))
	B.mesh(root, B.boxm(Vector3(2.0, 0.08, 1.6)), Vector3(-0.8, 2.9, 14.8), ROOF_DARK)  # oven lippa
	# Siiven itäsivu ja eteläpääty.
	for k in 4:
		KT._win(root, 9.0 + k * 3.4, 1.9, 11.3, 1.2, 1.3, "x+")
		KT._win(root, 9.0 + k * 3.4, 4.6, 11.3, 1.2, 1.3, "x+")
	for wx in [3.0, 8.3]:
		KT._win(root, wx, 1.9, 22.2, 1.2, 1.3, "z+")
		KT._win(root, wx, 4.6, 22.2, 1.2, 1.3, "z+")
	var clear := PackedVector2Array()
	for c: Vector2 in [Vector2(-9.0, -4.0), Vector2(14.0, -4.0), Vector2(14.0, 25.0), Vector2(-9.0, 25.0)]:
		clear.append(at.call(c.x, c.y))
	v.call("clear_trees_poly", clear)
	return poly


## Puuovi valkoisin karmein ja porras (tienpuoleinen julkisivu z = fz).
static func _door(root: Node3D, x: float, fz: float) -> void:
	B.mesh(root, B.boxm(Vector3(1.15, 2.25, 0.08)), Vector3(x, 1.6, fz - 0.04), FRAME)
	B.mesh(root, B.boxm(Vector3(0.9, 2.05, 0.08)), Vector3(x, 1.55, fz - 0.08), Color(0.18, 0.16, 0.14))
	B.mesh(root, B.boxm(Vector3(0.5, 0.7, 0.04)), Vector3(x, 2.0, fz - 0.13), Color(0.3, 0.36, 0.4))
	B.mesh(root, B.boxm(Vector3(1.4, 0.18, 0.6)), Vector3(x, 0.4, fz - 0.35), Color(0.55, 0.54, 0.52))


## Vanha kärrynpyörä seinällä (kehä, puolat, napa).
static func _wheel(root: Node3D, pos: Vector3) -> void:
	var wheel := Node3D.new()
	wheel.position = pos
	root.add_child(wheel)
	for k in 16:
		var a := TAU * k / 16.0
		B.mesh(wheel, B.boxm(Vector3(0.24, 0.09, 0.08)), Vector3(cos(a) * 0.6, sin(a) * 0.6, 0), Color(0.48, 0.36, 0.24), Vector3(0, 0, rad_to_deg(a) + 90.0))
	for k in 6:
		B.mesh(wheel, B.boxm(Vector3(1.15, 0.05, 0.05)), Vector3.ZERO, Color(0.48, 0.36, 0.24), Vector3(0, 0, k * 30.0))
	B.mesh(wheel, B.cyl(0.09, 0.09, 0.12, 10), Vector3.ZERO, Color(0.25, 0.2, 0.15), Vector3(90, 0, 0))


# --- Pohjoispuolen liiketalot ---------------------------------------------------------------------------------------

## Tasakattoinen laatikko räystäslistoineen kehykseen fr ({root, L, D}), julkisivu z = -D/2.
static func _box_house(fr: Dictionary, h: float, col: Color, kind: float) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, 0.0, h, col, kind)
	KT._quad(roofs, Vector3(-L / 2.0, h, -D / 2.0), Vector3(-L / 2.0, h, D / 2.0), Vector3(L / 2.0, h, D / 2.0), Vector3(L / 2.0, h, -D / 2.0), Vector3.UP, Color(0.25, 0.25, 0.26), 0.0)
	_commit(root, walls, roofs)
	B.mesh(root, B.boxm(Vector3(L + 0.3, 0.35, D + 0.3)), Vector3(0, h + 0.1, 0), col.darkened(0.25))  # räystäslista
	root.add_child(B.box_shape(Vector3(L, h, D), Vector3(0, h / 2.0, 0)))


## Osuuspankin talo (Vaalantie 19; käyttäjä: Osuuspankki oli siinä, missä apteekki on Commonsin kuvassa 2019). Kolme osaa
## kuvan mukaan, kehyksen +x on länteen (itäpää -x): itäpäässä 9 m korkeampi beige tiiliosa (posti 2008, oranssi merkki),
## keskellä 7 m matala välirakennus, jossa pankin sisäänkäynti (lasiovet, katos, pieni ikkunarivi ja tumma räystäsnauha;
## 2019 apteekin ovi), länsipäässä tummanruskea vaakalaudoitettu kaksikerroksinen pankkiosa (yläkerran ikkunanauha,
## alakerran näyteikkunat markiiseineen, katolla sininen OSUUSPANKKI-kyltti, edessä kolme lipputankoa).
static func _osuuspankki(v: Node3D, fr: Dictionary) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	var z := -D / 2.0
	var bx := -L / 2.0 + 9.0  # beigen osan länsiraja
	var mx := bx + 7.0         # keskiosan länsiraja
	var walls := _st()
	var roofs := _st()
	var brown := Color(0.36, 0.28, 0.22)
	var beige := Color(0.85, 0.74, 0.55)
	var dark := Color(0.2, 0.18, 0.17)
	KT._wall_box(walls, mx, L / 2.0, -D / 2.0, D / 2.0, 0.0, 6.6, brown, 1.0)
	KT._wall_box(walls, bx, mx, -D / 2.0, D / 2.0, 0.0, 4.6, beige, 0.5)
	KT._wall_box(walls, -L / 2.0, bx, -D / 2.0, D / 2.0, 0.0, 7.4, beige, 0.5)
	for seg: Array in [[mx, L / 2.0, 6.6], [bx, mx, 4.6], [-L / 2.0, bx, 7.4]]:
		KT._quad(roofs, Vector3(seg[0], seg[2], -D / 2.0), Vector3(seg[0], seg[2], D / 2.0), Vector3(seg[1], seg[2], D / 2.0), Vector3(seg[1], seg[2], -D / 2.0), Vector3.UP, Color(0.25, 0.25, 0.26), 0.0)
	_commit(root, walls, roofs)
	B.mesh(root, B.boxm(Vector3(L / 2.0 - mx + 0.3, 0.5, D + 0.3)), Vector3((mx + L / 2.0) / 2.0, 6.65, 0), dark)  # räystäsnauha
	B.mesh(root, B.boxm(Vector3(7.2, 0.9, D + 0.3)), Vector3((bx + mx) / 2.0, 4.4, 0), dark)
	B.mesh(root, B.boxm(Vector3(9.3, 0.3, D + 0.3)), Vector3(-L / 2.0 + 4.5, 7.5, 0), beige.darkened(0.2))
	root.add_child(B.box_shape(Vector3(L, 7.0, D), Vector3(0, 3.5, 0)))
	# Pankkiosa: yläkerran ikkunanauha ja alakerran näyteikkunat markiiseineen.
	var w := L / 2.0 - mx
	var n := int(w / 3.0)
	for k in n:
		var x := mx + 1.6 + k * (w - 3.2) / maxf(n - 1, 1)
		KT._win(root, x, 5.0, z, 1.8, 1.0, "z-", false)
		_shop_window(root, x, z, 2.2, 1.8)
	_awning(root, mx + w / 2.0, 3.1, z - 0.05, w - 1.0, Color(0.15, 0.35, 0.7))
	# Keskiosa: pankin sisäänkäynti lasiovin, katos ja pieni ikkunarivi räystään alla.
	var dc := (bx + mx) / 2.0
	var gl := B.mesh(root, B.boxm(Vector3(2.4, 2.4, 0.08)), Vector3(dc, 1.2, z - 0.05), Color.BLACK)
	gl.material_override = T._glass()
	B.mesh(root, B.boxm(Vector3(0.08, 2.4, 0.1)), Vector3(dc, 1.2, z - 0.1), Color(0.75, 0.75, 0.72))
	B.mesh(root, B.boxm(Vector3(3.4, 0.25, 1.6)), Vector3(dc, 2.75, z - 0.8), dark)  # katos
	for k in 6:
		KT._win(root, bx + 0.9 + k * 1.05, 3.55, z, 0.7, 0.45, "z-", false)
	var bs := B.sign_plate(root, "OSUUSPANKKI", Color(0.08, 0.2, 0.55), Color.WHITE, 0.25, 30, Color(0.08, 0.2, 0.55), "Helvetica Neue")
	bs.position = Vector3(dc, 3.05, z - 0.06)
	bs.rotation.y = PI
	var sign := B.sign_plate(root, "OSUUSPANKKI", Color(0.08, 0.2, 0.55), Color.WHITE, 0.6, 64, Color(0.08, 0.2, 0.55), "Helvetica Neue")
	sign.position = Vector3(mx + 5.0, 7.45, z + 0.4)
	sign.rotation.y = PI
	for k in 3:
		B.mesh(root, B.cyl(0.05, 0.07, 9.0, 8), Vector3(L / 2.0 - 3.0 - k * 2.0, 4.5, z - 4.5), Color(0.9, 0.9, 0.9))
	# Beige osa: yksi ikkuna ja ovi, postin oranssi merkki kadulle sojottaen.
	KT._win(root, -L / 2.0 + 2.5, 2.2, z, 1.2, 1.2, "z-")
	B.mesh(root, B.boxm(Vector3(1.6, 2.2, 0.08)), Vector3(-L / 2.0 + 6.5, 1.15, z - 0.05), Color(0.5, 0.35, 0.2))
	var ps := B.sign_plate(root, "POSTI", Color(0.95, 0.5, 0.1), Color.WHITE, 0.35, 40, Color(0.95, 0.5, 0.1), "Helvetica Neue")
	ps.position = Vector3(bx - 0.4, 3.6, z - 0.5)
	ps.rotation.y = PI / 2.0
	var horn := B.mesh(ps, B.cyl(0.2, 0.2, 0.06, 16), Vector3(0, 0.45, 0), Color(0.95, 0.5, 0.1), Vector3(90, 0, 0))
	B.mesh(horn, B.cyl(0.11, 0.11, 0.08, 12), Vector3.ZERO, Color.WHITE)


## Liiketalo: punatiilinen alakerta liiketiloineen (raidalliset markiisit, nimikyltit), tumma ruskea yläkerta
## kapein tummin ikkunoin, katolla vihreä i-kyltti (matkailuinfo).
static func _info(v: Node3D, fr: Dictionary) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	_box_house(fr, 7.2, Color(0.6, 0.28, 0.2), 0.5)
	var z := -D / 2.0
	B.mesh(root, B.boxm(Vector3(L + 0.1, 3.6, 0.2)), Vector3(0, 5.3, z - 0.1), Color(0.28, 0.2, 0.16))  # yläkerran verhous
	for k in int(L / 1.6):
		var x := -L / 2.0 + 0.9 + k * 1.6
		var g := B.mesh(root, B.boxm(Vector3(0.8, 2.6, 0.06)), Vector3(x, 5.3, z - 0.22), Color.BLACK)
		g.material_override = B.mat(Color(0.12, 0.14, 0.17))
	for k in 3:
		var x := -L / 2.0 + 3.0 + k * (L - 6.0) / 2.0
		_shop_window(root, x, z, 3.6, 2.0)
		_awning(root, x, 3.25, z - 0.05, 4.0, Color(0.95, 0.95, 0.93), Color(0.75, 0.12, 0.12))
	var s1 := B.sign_plate(root, "LAHJAPUOTI", Color(0.95, 0.95, 0.9), Color(0.15, 0.15, 0.3), 0.3, 36, Color(0.3, 0.3, 0.3), "Helvetica Neue")
	s1.position = Vector3(-L / 2.0 + 3.0, 3.45, z - 0.15)
	s1.rotation.y = PI
	var s2 := B.sign_plate(root, "Oulujärvi-info", Color(0.12, 0.28, 0.6), Color.WHITE, 0.3, 36, Color(0.12, 0.28, 0.6), "Helvetica Neue")
	s2.position = Vector3(L / 2.0 - 3.0, 3.45, z - 0.15)
	s2.rotation.y = PI
	var ib := B.sign_plate(root, "i", Color(0.1, 0.55, 0.3), Color.WHITE, 0.9, 140, Color(0.1, 0.55, 0.3), "Georgia")
	ib.position = Vector3(-L / 2.0 + 1.5, 8.2, z + 0.6)
	ib.rotation.y = PI


# --- Vaalantien länsipää: Vaalantie 3 ja K-Rauta (Vaalantie 4) ------------------------------------------------------

## Vaalantie 3 (OSM 225699579; Commons 2019: Eltel, seinässä OP:n logo): 36,4 × 12,7 m, valkoinen rappaus ja
## porrastettu punatiilinen alaosa, punainen tiilikatto (laser räystäs 4,6 / harja 7,8 m), keskellä poikittainen
## tiilitorni kahdella pyöreällä ikkunalla ja aumakatolla (laser 8–9 m), lasinen tuulikaappi pyramidikatolla ja
## punainen katos. Julkisivu tielle v = 12,7 (+z). Ei kylttejä: 90-luvun käyttäjä ei ole tiedossa.
static func _vaalantie3(v: Node3D) -> Array:
	var o := Vector2(7830.4, -5774.4)
	var ax := Vector2(0.9066, -0.4219)
	var root := T._root(v, "Vaalantie3", o, ax, [Vector2(0, 0), Vector2(36.4, 0), Vector2(36.4, 12.7), Vector2(0, 12.7)])
	var walls := _st()
	var roofs := _st()
	var white := Color(0.93, 0.92, 0.88)
	var brick := Color(0.62, 0.28, 0.2)
	var tile := Color(0.66, 0.3, 0.2)
	KT._wall_box(walls, 0.0, 36.4, 0.0, 12.7, 0.0, 4.6, white, 0.25)
	KT._gable_roof_x(roofs, walls, 0.0, 36.4, 0.0, 12.7, 4.6, 7.8, 0.5, white, tile, 0.5, 0.25)
	KT._wall_box(walls, 22.6, 27.6, -0.4, 13.4, 0.0, 7.0, brick, 0.5)
	KT._hip_roof(roofs, 22.6, 27.6, -0.4, 13.4, 7.0, 9.0, 0.4)
	_commit(root, walls, roofs)
	root.add_child(B.box_shape(Vector3(36.4, 4.6, 12.7), Vector3(18.2, 2.3, 6.35)))
	root.add_child(B.box_shape(Vector3(5.0, 7.0, 13.8), Vector3(25.1, 3.5, 6.5)))
	# Porrastettu tiilialaosa julkisivussa (kuvassa punatiili nousee portaittain kohti tornia) ja valkoiset vaakanauhat.
	for st: Array in [[16.0, 22.6, 1.4], [27.6, 33.0, 2.2], [18.5, 22.6, 2.6]]:
		B.mesh(root, B.boxm(Vector3(st[1] - st[0], st[2], 0.06)), Vector3((st[0] + st[1]) / 2.0, st[2] / 2.0 + 0.3, 12.74), brick)
	for y in [2.6, 5.4]:
		B.mesh(root, B.boxm(Vector3(5.1, 0.25, 0.08)), Vector3(25.1, y, 13.45), white)
	for y in [3.9, 6.2]:
		var ring := B.mesh(root, B.cyl(0.65, 0.65, 0.08, 20), Vector3(25.1, y, 13.44), white, Vector3(90, 0, 0))
		var g := B.mesh(ring, B.cyl(0.5, 0.5, 0.1, 20), Vector3(0, 0.02, 0), Color.BLACK)
		g.material_override = T._glass()
	B.mesh(root, B.boxm(Vector3(1.6, 2.2, 0.08)), Vector3(25.1, 1.2, 13.45), Color(0.4, 0.3, 0.22))
	B.mesh(root, B.boxm(Vector3(2.6, 0.2, 1.4)), Vector3(25.1, 2.5, 14.1), Color(0.75, 0.25, 0.15))  # punainen katos
	# Lasinen tuulikaappi pyramidikatolla tornin vasemmalla puolella (tieltä katsoen).
	var g2 := B.mesh(root, B.boxm(Vector3(2.4, 2.4, 2.0)), Vector3(19.6, 1.2, 13.7), Color.BLACK)
	g2.material_override = T._glass()
	var pyr := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 1.75
	cone.height = 1.0
	cone.radial_segments = 4
	pyr.mesh = cone
	pyr.material_override = B.mat(Color(0.55, 0.6, 0.62))
	pyr.position = Vector3(19.6, 2.9, 13.7)
	pyr.rotation.y = PI / 4.0
	root.add_child(pyr)
	for k in 8:
		var x := 2.0 + k * 2.5
		if x > 18.0:
			continue
		KT._win(root, x, 2.2, 12.7, 1.2, 1.3, "z+")
	for x in [29.5, 32.0, 34.5]:
		KT._win(root, x, 2.2, 12.7, 1.0, 1.3, "z+")
	for k in 10:
		KT._win(root, 2.0 + k * 3.5, 2.2, 0.0, 1.2, 1.3, "z-")
	var rect := T._world_rect(o, ax, 0.0, 36.4, -0.4, 13.4)
	T._clear(v, T._world_rect(o, ax, -2.0, 38.0, -2.0, 16.0), 0.0)
	return [rect]


## K-Rauta, Vaalantie 4 (ei OSM:ssä; laser 2022 ja Commons Vaalantie_4_Vaala_0973-1.jpg 2019): tien suuntainen keltainen
## aaltopeltihalli, tummanruskea harjakatto (laser räystäs 5,2 / harja 7,2 m), länsiosa varastohallia, itäpäässä matalampi
## beige myymäläosa pienine päätyineen, näyteikkunat ja raidallinen katos, tienvarressa K-RAUTA-pylväs ja lavoja.
## Kehys tien suuntaan: u itään, v etelään tieltä pois (julkisivu v = 24, -z).
static func _krauta(v: Node3D) -> Array:
	var ax := Vector2(0.897, -0.441)
	var o := Vector2(7800.0, -5730.0)
	var root := T._root(v, "KRauta", o, ax, [Vector2(7, 24), Vector2(49, 24), Vector2(49, 48), Vector2(7, 48)])
	var walls := _st()
	var roofs := _st()
	var yel := Color(0.93, 0.8, 0.2)
	var beige := Color(0.86, 0.82, 0.7)
	var roof := Color(0.25, 0.2, 0.17)
	KT._wall_box(walls, 7.0, 37.0, 24.0, 48.0, 0.0, 5.2, yel, 0.75)
	KT._gable_roof_x(roofs, walls, 7.0, 37.0, 24.0, 48.0, 5.2, 7.2, 0.6, yel, roof, 1.0, 0.75)
	KT._wall_box(walls, 37.0, 49.0, 24.0, 48.0, 0.0, 3.8, beige, 0.75)
	KT._gable_roof_x(roofs, walls, 37.0, 49.0, 24.0, 48.0, 3.8, 6.0, 0.6, beige, roof, 1.0, 0.75)
	for gx in [40.0, 45.5]:  # pienet päätykolmiot myymäläosan katolla
		KT._gable_roof_z(roofs, walls, gx - 1.6, gx + 1.6, 23.6, 27.0, 3.8, 5.3, 0.3, beige, false, roof, 1.0, 0.75)
	_commit(root, walls, roofs)
	root.add_child(B.box_shape(Vector3(42.0, 5.2, 24.0), Vector3(28.0, 2.6, 36.0)))
	# Myymälän julkisivu: näyteikkunat ja ovet, aukioloaikakyltti; hallin julkisivussa näyteikkunanauha ja raidallinen katos.
	for x in [39.0, 43.0, 47.0]:
		_shop_window(root, x, 24.0, 2.6, 1.8, 1.3)
	var pal := B.sign_plate(root, "Palvelemme\n8-17  9-14", Color(0.12, 0.2, 0.45), Color.WHITE, 0.25, 30, Color(0.12, 0.2, 0.45), "Helvetica Neue")
	pal.position = Vector3(41.0, 2.8, 23.9)
	pal.rotation.y = PI
	for k in 5:
		_shop_window(root, 22.0 + k * 2.8, 24.0, 2.4, 1.6, 1.3)
	_awning(root, 27.6, 2.8, 23.95, 14.5, Color(0.12, 0.2, 0.5), Color(0.95, 0.95, 0.93))
	B.mesh(root, B.boxm(Vector3(16.0, 0.2, 1.2)), Vector3(27.6, 3.3, 23.4), Color(0.3, 0.25, 0.2))
	for x in [9.5, 11.5]:
		B.mesh(root, B.boxm(Vector3(3.4, 3.6, 0.08)), Vector3(x + 1.0, 1.8, 23.95), Color(0.75, 0.7, 0.45))  # varaston nosto-ovi
	# K-RAUTA-pylväs tien varressa ja lavoja (lannoitesäkit, putket).
	var pp := Vector3(33.0, 0.0, 14.0)
	for sx in [-0.3, 0.3]:
		B.mesh(root, B.boxm(Vector3(0.18, 7.0, 0.18)), pp + Vector3(sx, 3.5, 0), Color(0.15, 0.3, 0.75))
	var ks := B.sign_plate(root, "K RAUTA", Color(0.15, 0.2, 0.55), Color.WHITE, 0.6, 72, Color(0.95, 0.55, 0.1), "Helvetica Neue")
	ks.position = pp + Vector3(0, 5.6, 0)
	ks.rotation.y = PI
	var kk := B.sign_plate(root, "K", Color(0.95, 0.55, 0.1), Color(0.15, 0.2, 0.55), 0.8, 90, Color(0.15, 0.2, 0.55), "Helvetica Neue")
	kk.position = pp + Vector3(0, 7.4, 0)
	kk.rotation.y = PI
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 6:
		var lp := Vector3(14.0 + k * 3.2 + rng.randf() * 0.6, 0.0, 18.5 + rng.randf() * 2.0)
		B.mesh(root, B.boxm(Vector3(1.2, 0.15, 1.0)), lp + Vector3(0, 0.07, 0), Color(0.55, 0.42, 0.28))
		B.mesh(root, B.boxm(Vector3(1.1, 0.9 + rng.randf() * 0.5, 0.9)), lp + Vector3(0, 0.6, 0), Color(0.85, 0.88, 0.85) if k % 2 == 0 else Color(0.2, 0.35, 0.7))
	var asph := B.mesh(root, B.boxm(Vector3(44.0, 0.05, 12.0)), Vector3(28.0, 0.1, 18.0), Color(0.33, 0.33, 0.34))
	asph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rect := T._world_rect(o, ax, 7.0, 49.0, 24.0, 48.0)
	T._clear(v, T._world_rect(o, ax, 4.0, 52.0, 12.0, 51.0), 0.0)
	return [rect]

