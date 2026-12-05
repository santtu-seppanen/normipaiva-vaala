extends RefCounted
## Ahmalan pihapiiri (Jylhämöntie, Vaala) 90-luvun asussa. Lähde: Vaalan kunnan esite "Oulujoen historiaa – Lumman lenkki"
## (vaala.fi): Uleå-yhtiön insinöörien päärakennus vuokrattiin 1926 Suomen Matkailijayhdistykselle Vaalan hotelliksi, ja
## hotelli tuhoutui talvisodan pommituksissa 1940. Jäljellä 1800-luvun asuinrakennus ja suuri makasiini, hotellin kivijalan
## kellarit (1919), 1940-luvun kivitalli ja pihasauna. Muistomerkki (pommin jäänteet) on vaala_patsaat.gd:ssä.
## Esikuva: esitteen ilmakuva Ahmalasta ennen sotia (Velj. Karhumäki Oy, "VAALA N:o 666"): hotelli, asuinrakennus, makasiini.
## Tunnistus (laservertailu 2026-12): asuinrakennus -101705 (9 × 16 m, 1996 kartalla täytettynä), makasiini -101706
## (7 × 27 m) ja kivitalli -101435 (10 × 12 m, 1996 kartalla onttona); korkeudet laserista 2011 (tie.json ez/rz), katon väri
## ortokuvasta 2010 (rc, vaalennettu). Seinien värit, ikkunajako ja kivijalan paikka ovat arvio (docs/avoimet-viat.md V-88).
## Kehys talokohtaisesti: X = pitkä sivu, -Z = julkisivu pihan keskelle (PIHA), y = 0 lattian taso.

const B := preload("res://scripts/build.gd")
const KT := preload("res://scripts/vaala_kunnantalo.gd")

const ASUIN_ID := -101705
const MAKASIINI_ID := -101706
const TALLI_ID := -101435
const IDS := [ASUIN_ID, MAKASIINI_ID, TALLI_ID]
const PIHA := Vector2(7182.0, -5652.0)  # pihan keskipiste (talojen välissä)
## Hotellin kivijalka (24 × 13 m, ilmakuvan hotellin koko) muistomerkin takana joen puolella: muistomerkki 4 m pihan puoleisen
## seinän edessä (arvio: laser ei erota raunioita puiden alta; ilmakuvassa hotelli asuinrakennuksen ja joen välissä).
const KIVIJALKA_C := Vector2(7163.0, -5690.5)

const PALE := Color(0.9, 0.88, 0.82)       # asuinrakennus: valkoiseksi maalattu laudoitus (ilmakuva ennen sotia)
const RED := Color(0.55, 0.16, 0.11)       # punamulta
const WHITE := Color(0.94, 0.93, 0.88)
const STONE := Color(0.56, 0.55, 0.52)


static func build(v: Node3D) -> Array:
	var polys: Array = []
	for bd in v.data.buildings:
		if not int(bd.id) in IDS:
			continue
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		var fr := _frame(v, pts, bd)
		polys.append(pts)
		match int(bd.id):
			ASUIN_ID:
				_asuin(fr)
			MAKASIINI_ID:
				_makasiini(fr)
			TALLI_ID:
				_talli(fr)
	_kivijalka(v)
	# Piha on avoin nurmi: puut pois talojen, kivijalan ja muistomerkin muodostaman alueen sisältä ja 5 m sen ympäriltä.
	var hull_pts := PackedVector2Array()
	for poly: PackedVector2Array in polys:
		hull_pts.append_array(poly)
	hull_pts.append(Vector2(7169.6, -5682.4))
	var kc: Vector3 = v.get_meta("ahmala_kivijalka", Vector3.ZERO)
	for d: Vector2 in [Vector2(-11, -8), Vector2(11, -8), Vector2(11, 8), Vector2(-11, 8)]:
		hull_pts.append(Vector2(kc.x, kc.z) + d)
	var hull := Geometry2D.convex_hull(hull_pts)
	var grown := Geometry2D.offset_polygon(hull, 5.0)
	if not grown.is_empty():
		v.call("clear_trees_poly", grown[0])
	return polys


## Kehys: root keskellä, lattia pohjan reunan ylimmän maan tasolla (90. persentiili), y_lo seinien alareuna.
static func _frame(v: Node3D, pts: PackedVector2Array, bd: Dictionary) -> Dictionary:
	var ob: Dictionary = v.call("_obb", pts)
	var c: Vector2 = ob.center
	var ax: Vector2 = ob.ax
	var sz: Vector2 = ob.size
	if sz.y > sz.x:
		ax = ob.ay
		sz = Vector2(sz.y, sz.x)
	var ay := Vector2(-ax.y, ax.x)
	if ay.dot(PIHA - c) > 0.0:  # -Z pihalle
		ay = -ay
		ax = -ax
	var hs: Array = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := maxi(1, int(a.distance_to(b)))
		for k in n:
			var q := a.lerp(b, float(k) / n)
			hs.append(v.h(q.x, q.y))
	hs.sort()
	var base: float = hs[mini(hs.size() - 1, int(hs.size() * 0.9))]
	var root := StaticBody3D.new()
	root.transform = Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(ay.x, 0, ay.y)), Vector3(c.x, base, c.y))
	v.add_child(root)
	# Räystäs ja harja laserista 2011 (N2000, sama taso kuin pelin maasto), muuten oletus.
	var ez: float = float(bd.get("ez", 0.0)) - base if bd.get("ez") != null else 0.0
	var rz: float = float(bd.get("rz", 0.0)) - base if bd.get("rz") != null else 0.0
	var rc: Color = Color(float(bd.rc[0]), float(bd.rc[1]), float(bd.rc[2])) if bd.get("rc") != null else Color(0.3, 0.3, 0.32)
	return {"root": root, "L": sz.x, "D": sz.y, "y_lo": minf(0.0, hs[0] - base - 0.3), "ez": ez, "rz": rz,
		"roof": _brighten(rc)}


## Ortokuvan katon väri on varjoissa tumma: luminanssi vähintään 0,3, sävy säilyy.
static func _brighten(c: Color) -> Color:
	var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
	return c * (0.3 / lum) if lum < 0.3 and lum > 0.01 else c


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


## Harjakattoinen runko: seinät y_lo..ye, harja yr pitkän sivun suuntaan, räystäs o.
static func _body(fr: Dictionary, ye: float, yr: float, col: Color, kind: float, o: float) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, fr.y_lo, ye, col, kind)
	KT._gable_roof_x(roofs, walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, ye, yr, o, col, fr.roof, 1.0, kind)
	_commit(fr.root, walls, roofs)
	(fr.root as Node3D).add_child(B.box_shape(Vector3(L, ye - fr.y_lo, D), Vector3(0, (ye + fr.y_lo) / 2.0, 0)))
	# Valkoiset nurkkalaudat ja räystäslaudat.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.mesh(fr.root, B.boxm(Vector3(0.16, ye - fr.y_lo, 0.16)), Vector3(sx * (L / 2.0 + 0.02), (ye + fr.y_lo) / 2.0, sz * (D / 2.0 + 0.02)), WHITE)
	for sz: float in [-1.0, 1.0]:
		B.mesh(fr.root, B.boxm(Vector3(L + 2.0 * o, 0.2, 0.05)), Vector3(0, ye - 0.05 - o * (yr - ye) / (D / 2.0), sz * (D / 2.0 + o)), WHITE)


## 1800-luvun asuinrakennus (ilmakuva ennen sotia: hotellin edessä): puolitoistakerroksinen, valkoiseksi maalattu
## vaakalaudoitus, ristipääty julkisivun keskellä, kuisti pihan puolella, kaksi tiilipiippua.
static func _asuin(fr: Dictionary) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var ye: float = clampf(fr.ez, 3.4, 6.0) if fr.ez > 0.0 else 4.6
	var yr: float = maxf(fr.rz, ye + 1.5) if fr.rz > 0.0 else ye + 2.5
	_body(fr, ye, yr, PALE, 1.0, 0.5)
	var z := -D / 2.0
	var nw := int(L / 2.4)
	for k in nw:
		var x := -L / 2.0 + L * (k + 0.5) / nw
		if absf(x) < 1.0:
			continue  # ovi keskellä
		for face: String in ["z-", "z+"]:
			var at := z if face == "z-" else -z
			KT._win(fr.root, x, 1.6, at, 0.9, 1.3, face)
			if ye > 4.0:
				KT._win(fr.root, x, ye - 0.8, at, 0.7, 0.6, face, false)
	for sx: float in [-1.0, 1.0]:
		KT._win(fr.root, -D / 4.0, 1.6, sx * L / 2.0, 0.9, 1.3, "x+" if sx > 0.0 else "x-")
		KT._win(fr.root, D / 4.0, 1.6, sx * L / 2.0, 0.9, 1.3, "x+" if sx > 0.0 else "x-")
		KT._win(fr.root, 0.0, ye + 0.6, sx * L / 2.0, 0.8, 0.9, "x+" if sx > 0.0 else "x-")
	# Ristipääty julkisivun keskellä (ilmakuva): poikittainen harjakatto samaan harjakorkeuteen, päätykolmiossa ikkuna.
	var cw := 4.4
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -cw / 2.0, cw / 2.0, z - 0.6, 0.0, ye - 0.1, ye, PALE, 1.0)
	KT._gable_roof_z(roofs, walls, -cw / 2.0, cw / 2.0, z - 0.6, 0.0, ye, yr, 0.4, PALE, true, fr.roof, 1.0, 1.0)
	_commit(fr.root, walls, roofs)
	KT._win(fr.root, 0.0, ye + 0.7, z - 0.6, 0.9, 0.8, "z-")
	# Kuisti: katos kahdella pilarilla, portaat, pariovi.
	B.mesh(fr.root, B.boxm(Vector3(1.4, 2.2, 0.08)), Vector3(0, 1.1, z - 0.04), Color(0.42, 0.28, 0.18))
	B.mesh(fr.root, B.boxm(Vector3(2.6, 0.12, 1.6)), Vector3(0, 2.75, z - 0.8), WHITE)
	for px: float in [-1.1, 1.1]:
		B.mesh(fr.root, B.boxm(Vector3(0.12, 2.75, 0.12)), Vector3(px, 1.37, z - 1.5), WHITE)
	for s in 3:
		B.mesh(fr.root, B.boxm(Vector3(2.2 - s * 0.2, 0.18, 1.2 - s * 0.3)), Vector3(0, -0.09 - s * 0.18 + 0.36, z - 0.6 - s * 0.15 + 0.3), STONE)
	for cx: float in [-L * 0.25, L * 0.25]:
		B.mesh(fr.root, B.boxm(Vector3(0.6, 1.6, 0.6)), Vector3(cx, yr - 0.2, 0.3), Color(0.55, 0.22, 0.15))


## Suuri makasiini: punamultainen pystylaudoitus valkoisin pilarilistoin, neljä paria ovia portaineen pihan puolella, pienet
## luukut ylhäällä (ilmakuva ennen sotia, Vaalan kunnan Lumman lenkki -esite).
static func _makasiini(fr: Dictionary) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var ye: float = clampf(fr.ez, 3.0, 5.5) if fr.ez > 0.0 else 4.0
	var yr: float = maxf(fr.rz, ye + 1.8) if fr.rz > 0.0 else ye + 2.8
	_body(fr, ye, yr, RED, 0.75, 0.6)
	var z := -D / 2.0 - 0.05
	# Valkoiset pilarilistat jakavat seinän osiin (ilmakuva ennen sotia), ovien edessä kaksiaskelmaiset puuportaat.
	for k in 7:
		var px := -L / 2.0 + L * k / 6.0
		for face: float in [-1.0, 1.0]:
			B.mesh(fr.root, B.boxm(Vector3(0.22, ye - 0.2, 0.06)), Vector3(px, (ye - 0.2) / 2.0 + 0.1, face * (D / 2.0 + 0.04)), WHITE)
	for k in 4:
		var sx := -L * 3.0 / 8.0 + k * L / 4.0
		for s in 2:
			B.mesh(fr.root, B.boxm(Vector3(1.6, 0.2, 0.45 - s * 0.2)), Vector3(sx, 0.1 + s * 0.2 - 0.3, z - 0.3 + s * 0.1), Color(0.45, 0.4, 0.33))
	for k in 4:
		var x := -L * 3.0 / 8.0 + k * L / 4.0
		B.mesh(fr.root, B.boxm(Vector3(2.2, 2.4, 0.08)), Vector3(x, 1.2, z), Color(0.45, 0.13, 0.09))
		B.mesh(fr.root, B.boxm(Vector3(0.08, 2.6, 0.1)), Vector3(x, 1.3, z - 0.02), WHITE)
		B.mesh(fr.root, B.boxm(Vector3(2.8, 0.1, 0.1)), Vector3(x, 2.65, z - 0.02), WHITE)
		for br in [-1.0, 1.0]:
			var b := B.mesh(fr.root, B.boxm(Vector3(0.08, 1.8, 0.06)), Vector3(x + br * 0.65, 1.3, z - 0.05), WHITE)
			b.rotation.z = br * 0.62
		B.mesh(fr.root, B.boxm(Vector3(0.6, 0.5, 0.08)), Vector3(x, ye - 0.6, z), Color(0.3, 0.1, 0.07))  # luukku


## 1940-luvun kivitalli: harmaat kiviseinät (rappaus), punamultaiset laudoitetut päädyt, pienet ikkunat ja talliovi.
static func _talli(fr: Dictionary) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var ye: float = clampf(fr.ez, 2.6, 4.0) if fr.ez > 0.0 else 3.0
	var yr: float = maxf(fr.rz, ye + 1.5) if fr.rz > 0.0 else ye + 2.5
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, fr.y_lo, ye, STONE, 0.25)
	KT._gable_roof_x(roofs, walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, ye, yr, 0.4, RED, fr.roof, 1.0, 0.75)
	_commit(fr.root, walls, roofs)
	(fr.root as Node3D).add_child(B.box_shape(Vector3(L, ye - fr.y_lo, D), Vector3(0, (ye + fr.y_lo) / 2.0, 0)))
	# Kivipinnan saumat: vaakarivit tummempaa kiveä.
	var z := -D / 2.0
	for k in int(ye / 0.45):
		for face: float in [-1.0, 1.0]:
			B.mesh(fr.root, B.boxm(Vector3(L, 0.03, 0.02)), Vector3(0, 0.3 + k * 0.45, face * (D / 2.0 + 0.01)), STONE.darkened(0.25))
	B.mesh(fr.root, B.boxm(Vector3(2.2, 2.3, 0.08)), Vector3(-L / 4.0, 1.15, z - 0.04), Color(0.42, 0.13, 0.09))
	for wx: float in [L / 8.0, L * 3.0 / 8.0]:
		KT._win(fr.root, wx, 1.9, z, 0.7, 0.5, "z-", false)
		KT._win(fr.root, wx, 1.9, -z, 0.7, 0.5, "z+", false)


## Hotellin kivijalka (1919) ja sen kellarit: matala lohkokiviperustus nurmettuneena, kellarin suuaukko holvattuna ja
## puuovi. Paikka arvio muistomerkin pohjoispuolella, suunta asuinrakennuksen mukaan.
static func _kivijalka(v: Node3D) -> void:
	var c := KIVIJALKA_C
	var root := StaticBody3D.new()
	root.name = "AhmalaKivijalka"
	root.position = Vector3(c.x, v.h(c.x, c.y), c.y)
	var ax := Vector2(1, 0)
	for bd in v.data.buildings:
		if int(bd.id) == ASUIN_ID:
			var pts := PackedVector2Array()
			for q in bd.pts:
				pts.append(Vector2(q[0], q[1]))
			var ob: Dictionary = v.call("_obb", pts)
			ax = ob.ax if (ob.size as Vector2).x >= (ob.size as Vector2).y else ob.ay
	root.transform = Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(-ax.y, 0, ax.x)), root.position)  # asuinrakennuksen suuntaan
	v.add_child(root)
	var L := 24.0
	var D := 13.0
	var t := 0.9
	var hh := [0.55, 0.8, 0.4, 0.7]
	var sides := [[Vector3(L, 0, t), Vector3(0, 0, -D / 2.0)], [Vector3(L, 0, t), Vector3(0, 0, D / 2.0)],
		[Vector3(t, 0, D), Vector3(-L / 2.0, 0, 0)], [Vector3(t, 0, D), Vector3(L / 2.0, 0, 0)]]
	for i in sides.size():
		var s: Vector3 = sides[i][0]
		var p: Vector3 = sides[i][1]
		var hgt: float = hh[i]
		var m := B.mesh(root, B.boxm(Vector3(s.x, hgt + 0.6, s.z)), p + Vector3(0, (hgt - 0.6) / 2.0, 0), STONE)
		m.material_override = B.shader_mat("res://shaders/bricks.gdshader", {"brick": STONE, "mortar": STONE.darkened(0.3)})
		root.add_child(B.box_shape(Vector3(s.x, hgt + 0.6, s.z), p + Vector3(0, (hgt - 0.6) / 2.0, 0)))
		for k in 5:  # sammal- ja nurmilaikkuja harjalla
			var g := B.mesh(root, B.sphere(0.5, 8), p + Vector3((k - 2) * s.x / 6.0, hgt, (k - 2) * s.z / 6.0), Color(0.3, 0.4, 0.14))
			g.scale = Vector3(1.4, 0.25, 0.9)
	# Kellarin suu: kivinen holvikaari ja harmaantunut puuovi, eteen laskeva kuoppa (tumma laatta).
	var dz := -D / 2.0 - 0.5
	B.mesh(root, B.boxm(Vector3(2.2, 1.6, 0.5)), Vector3(-L / 4.0, 0.4, dz), STONE.darkened(0.1))
	B.mesh(root, B.boxm(Vector3(1.0, 1.3, 0.1)), Vector3(-L / 4.0, 0.3, dz - 0.27), Color(0.36, 0.32, 0.27))
	B.mesh(root, B.boxm(Vector3(1.2, 0.05, 1.5)), Vector3(-L / 4.0, -0.3, dz - 1.0), Color(0.3, 0.28, 0.24))
	var poly := PackedVector2Array()
	for q: Vector2 in [Vector2(-L / 2.0 - 1.0, -D / 2.0 - 2.5), Vector2(L / 2.0 + 1.0, -D / 2.0 - 2.5), Vector2(L / 2.0 + 1.0, D / 2.0 + 1.0), Vector2(-L / 2.0 - 1.0, D / 2.0 + 1.0)]:
		var w := root.transform * Vector3(q.x, 0, q.y)
		poly.append(Vector2(w.x, w.z))
	v.call("clear_trees_poly", poly)
	v.set_meta("ahmala_kivijalka", root.position)
