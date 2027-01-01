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
const SAUNA_ID := -101704     # pieni punainen sauna tien vieressä (käyttäjän kuva pihapiiristä)
const KATSOMO_ID := -101703   # matala tasainen rakennelma (laser 1,9 m): kesäteatterin katsomon paikka
const IDS := [ASUIN_ID, MAKASIINI_ID, TALLI_ID, SAUNA_ID, KATSOMO_ID]
const PIHA := Vector2(7182.0, -5652.0)  # pihan keskipiste (talojen välissä)
## Hotellin kivijalka (24 × 13 m, ilmakuvan hotellin koko) muistomerkin takana joen puolella: muistomerkki 4 m pihan puoleisen
## seinän edessä (arvio: laser ei erota raunioita puiden alta; ilmakuvassa hotelli asuinrakennuksen ja joen välissä).
const KIVIJALKA_C := Vector2(7163.0, -5690.5)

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
			SAUNA_ID:
				_sauna(fr)
			KATSOMO_ID:
				(fr.root as Node3D).queue_free()
				_katsomo(v, pts)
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
static func _body(fr: Dictionary, ye: float, yr: float, col: Color, kind: float, o: float, roof_kind := 1.0) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, fr.y_lo, ye, col, kind)
	KT._gable_roof_x(roofs, walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, ye, yr, o, col, fr.roof, roof_kind, kind)
	_commit(fr.root, walls, roofs)
	(fr.root as Node3D).add_child(B.box_shape(Vector3(L, ye - fr.y_lo, D), Vector3(0, (ye + fr.y_lo) / 2.0, 0)))
	# Valkoiset nurkkalaudat ja räystäslaudat.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.mesh(fr.root, B.boxm(Vector3(0.16, ye - fr.y_lo, 0.16)), Vector3(sx * (L / 2.0 + 0.02), (ye + fr.y_lo) / 2.0, sz * (D / 2.0 + 0.02)), WHITE)
	for sz: float in [-1.0, 1.0]:
		B.mesh(fr.root, B.boxm(Vector3(L + 2.0 * o, 0.2, 0.05)), Vector3(0, ye - 0.05 - o * (yr - ye) / (D / 2.0), sz * (D / 2.0 + o)), WHITE)


## 1800-luvun asuinrakennus. Käyttäjän kuva (nykyaika): yksikerroksinen, keltainen vaakalaudoitus, valkoiset nurkkalaudat ja
## koristeelliset ikkunanpuitteet (kruunu ja alalista), julkisivun keskellä hieman ulkoneva osa omalla matalammalla
## harjakatollaan ja leveällä kolmiosaisella ikkunalla, kaksi piippua, matala kivijalka. Nykyinen harmaa saumapeltikatto on
## uusi; pihalla kuvassa pinoissa vanhat punaiset kattotiilet, joten 90-luvulla katto oli punaista tiiltä (myös ortokuva
## 2010). Ilmakuvassa ennen sotia talo on hotellin edessä. Ovi takasivulla (kuvan sivulla ei ovea).
const YELLOW := Color(0.88, 0.74, 0.42)
const TILE_RED := Color(0.62, 0.24, 0.17)


static func _asuin(fr: Dictionary) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var ye: float = clampf(fr.ez, 3.2, 3.8) if fr.ez > 0.0 else 3.5  # yksi kerros (kuva); laserin ez ei sovi kuvaan
	var yr: float = ye + D / 2.0 * tan(deg_to_rad(33.0))  # lappeen kaltevuus kuvasta n. 33°
	fr.roof = TILE_RED
	_body(fr, ye, yr, YELLOW, 1.0, 0.5, 0.5)
	B.mesh(fr.root, B.boxm(Vector3(L + 0.1, 0.55, D + 0.1)), Vector3(0, 0.0, 0), STONE)  # kivijalka
	var z := -D / 2.0
	var cw := 5.4
	var pz := 0.35  # keskiosan ulkonema
	# Keskiosa: seinä ulkonemassa, oma harjakatto (harja n. 2/3 päälappeen korkeudesta), valkoiset nurkkalaudat.
	var yc := ye + (yr - ye) * 0.62
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -cw / 2.0, cw / 2.0, z - pz, z + 0.2, fr.y_lo, ye, YELLOW, 1.0)
	KT._gable_roof_z(roofs, walls, -cw / 2.0, cw / 2.0, z - pz, z + 2.0, ye, yc, 0.4, YELLOW, true, TILE_RED, 0.5, 1.0)
	_commit(fr.root, walls, roofs)
	for sx: float in [-1.0, 1.0]:
		B.mesh(fr.root, B.boxm(Vector3(0.16, ye - fr.y_lo, 0.16)), Vector3(sx * cw / 2.0, (ye + fr.y_lo) / 2.0, z - pz), WHITE)
	_koriste_ikkuna(fr.root, 0.0, 1.95, z - pz, 3.6, 1.3, -1.0)
	# Siipien ikkunat (kuvassa yksi kummallakin puolella keskiosaa), takasivulla kolme, päädyissä kaksi.
	var wx := cw / 2.0 + (L / 2.0 - cw / 2.0) / 2.0
	for sx: float in [-1.0, 1.0]:
		_koriste_ikkuna(fr.root, sx * wx, 1.85, z, 1.05, 1.5, -1.0)
	for k in 3:
		_koriste_ikkuna(fr.root, (k - 1) * L / 3.0 + (0.0 if k != 1 else 2.2), 1.85, -z, 1.05, 1.5, 1.0)
	for sx: float in [-1.0, 1.0]:
		for zz: float in [-D / 4.0, D / 4.0]:
			KT._win(fr.root, zz, 1.85, sx * L / 2.0, 1.0, 1.4, "x+" if sx > 0.0 else "x-")
	# Ovi ja portaat takasivulla.
	B.mesh(fr.root, B.boxm(Vector3(1.0, 2.1, 0.08)), Vector3(-0.6, 1.05, -z + 0.04), Color(0.42, 0.3, 0.2))
	for s in 2:
		B.mesh(fr.root, B.boxm(Vector3(1.6, 0.4, 0.9 - s * 0.35)), Vector3(-0.6, -0.1 - s * 0.2, -z + 0.45 - s * 0.17), STONE)
	for cx: float in [-L * 0.26, L * 0.12]:
		B.mesh(fr.root, B.boxm(Vector3(0.7, 1.4, 0.7)), Vector3(cx, yr - 0.1, 0.4), Color(0.28, 0.28, 0.3))  # rapatut piiput
		B.mesh(fr.root, B.boxm(Vector3(0.8, 0.1, 0.8)), Vector3(cx, yr + 0.6, 0.4), Color(0.2, 0.2, 0.22))


## Koristeellinen ikkuna (kuva): valkoinen karmi ja ristikko (KT._win), yläpuolella kruunulista keskihuipulla, alla
## ikkunalauta ja koristeltu alalista. face: -1 = -Z-seinä, +1 = +Z-seinä.
static func _koriste_ikkuna(root: Node3D, x: float, y: float, z: float, w: float, h: float, face: float) -> void:
	KT._win(root, x, y, z, w, h, "z-" if face < 0.0 else "z+", true, true)
	var n := face
	B.mesh(root, B.boxm(Vector3(w + 0.35, 0.12, 0.08)), Vector3(x, y + h / 2.0 + 0.16, z + n * 0.05), WHITE)
	var peak := B.mesh(root, B.boxm(Vector3(0.36, 0.36, 0.06)), Vector3(x, y + h / 2.0 + 0.24, z + n * 0.05), WHITE)
	peak.rotation.z = PI / 4.0
	peak.scale = Vector3(1.0, 0.45, 1.0)
	B.mesh(root, B.boxm(Vector3(w + 0.3, 0.08, 0.14)), Vector3(x, y - h / 2.0 - 0.1, z + n * 0.07), WHITE)
	B.mesh(root, B.boxm(Vector3(w * 0.7, 0.14, 0.05)), Vector3(x, y - h / 2.0 - 0.22, z + n * 0.04), WHITE)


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


## Pihasauna (käyttäjän kuva pihapiiristä): punamultainen pystylaudoitus, valkoiset nurkkalaudat ja puitteet, harmaa
## huopakatto, päädyssä valkoinen luukku, pitkällä sivulla valkoinen ovi ja pieni ikkuna.
static func _sauna(fr: Dictionary) -> void:
	var L: float = fr.L
	var D: float = fr.D
	var ye := 2.5
	var yr := ye + D / 2.0 * tan(deg_to_rad(30.0))
	fr.roof = Color(0.3, 0.3, 0.31)
	_body(fr, ye, yr, RED, 0.75, 0.4, 0.0)
	var z := -D / 2.0
	B.mesh(fr.root, B.boxm(Vector3(0.95, 1.95, 0.08)), Vector3(L / 4.0, 0.98, z - 0.04), Color(0.82, 0.82, 0.8))
	B.mesh(fr.root, B.boxm(Vector3(1.1, 2.05, 0.06)), Vector3(L / 4.0, 1.0, z - 0.02), WHITE)
	KT._win(fr.root, -L / 4.0, 1.5, z, 0.7, 0.6, "z-")
	for sx: float in [-1.0, 1.0]:
		B.mesh(fr.root, B.boxm(Vector3(0.08, 0.75, 0.6)), Vector3(sx * (L / 2.0 + 0.04), ye + 0.6, 0), WHITE)  # päätyluukku


## Kesäteatterin katsomo (käyttäjän kuva: puiset penkkiterassit nurmirinteessä saunan ja makasiinin välissä, noin kahdeksan
## riviä): rivit nousevat rinnettä ylös länteen (laser: maa laskee itään tielle päin), näyttämö alhaalla idässä. Teatteria
## on esitetty "yli 20 vuotta" ennen taukoa (TINFO), joten 90-luvulla katsomo on luultavasti ollut; paikka ja leveys
## ovat arvio (MML:n pohja -101703 laajennettuna).
static func _katsomo(v: Node3D, pts: PackedVector2Array) -> void:
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	var fwd := Vector2(1, 0)  # katse itään, näyttämölle
	var side := Vector2(0, 1)
	var wood := Color(0.42, 0.38, 0.32)
	var root := Node3D.new()
	root.name = "AhmalaKatsomo"
	v.add_child(root)
	for k in 8:
		var rc := c + fwd * (4.0 - k * 1.1)  # eturivi idässä
		var w := 16.0 - absf(k - 3.5) * 0.3
		for half: float in [-1.0, 1.0]:  # kaksi lohkoa, keskikäytävä
			var mid := rc + side * half * (w / 4.0 + 0.5)
			var gm: float = v.h(mid.x, mid.y)
			B.mesh(root, B.boxm(Vector3(0.38, 0.06, w / 2.0 - 0.5)), Vector3(mid.x, gm + 0.45, mid.y), wood)  # istuinlauta
			B.mesh(root, B.boxm(Vector3(0.05, 0.6, w / 2.0 - 0.5)), Vector3(mid.x + 0.17, gm + 0.15, mid.y), wood.darkened(0.25))  # otsalauta
	# Näyttämö: matala lautalava katsomon edessä alhaalla.
	var sc := c + fwd * 12.0
	var gs: float = v.h(sc.x, sc.y)
	B.mesh(root, B.boxm(Vector3(6.0, 0.4, 12.0)), Vector3(sc.x, gs + 0.1, sc.y), wood.darkened(0.1))
	var poly := PackedVector2Array()
	for q: Vector2 in [Vector2(-8, -10), Vector2(16, -10), Vector2(16, 10), Vector2(-8, 10)]:
		poly.append(c + fwd * q.x + side * q.y)
	v.call("clear_trees_poly", poly)
	v.set_meta("ahmala_katsomo", Vector3(c.x, v.h(c.x, c.y), c.y))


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


## Lohkottu graniittikivi 1 × 1 × 1 (skaalataan paikalleen): pyöristetty, epäsäännöllinen särmiö. Pisteväri luonnonkivi.gdshaderille.
static func _lohko(k: int) -> ArrayMesh:
	var kohina := FastNoiseLite.new()
	kohina.seed = k * 17 + 3
	kohina.frequency = 1.1
	kohina.fractal_octaves = 3
	var arpa := RandomNumberGenerator.new()
	arpa.seed = k * 97 + 11
	var vino := Vector3(arpa.randf_range(-0.12, 0.12), arpa.randf_range(-0.08, 0.08), arpa.randf_range(-0.1, 0.1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var m := 14
	for j in m + 1:
		for i in n + 1:
			var fi := PI * j / m
			var a := TAU * (i % n) / n
			var d := Vector3(sin(fi) * cos(a), cos(fi), sin(fi) * sin(a))
			var u := d / pow(pow(absf(d.x), 7.0) + pow(absf(d.y), 7.0) + pow(absf(d.z), 7.0), 1.0 / 7.0) * 0.5
			var kuhmu := kohina.get_noise_3dv(u * 1.6)
			u *= 1.0 + 0.16 * kuhmu
			u += Vector3(u.y * vino.x, u.x * vino.y, u.y * vino.z)
			st.set_color(Color(clampf(0.8 + kuhmu * 1.4, 0.0, 1.0), clampf(u.y * 0.9 + 0.62, 0.0, 1.0), 0))
			st.add_vertex(u)
	for j in m:
		for i in n:
			var q := j * (n + 1) + i
			for r: int in [q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]:
				st.add_index(r)
	st.generate_normals()
	return st.commit()


## Lohkokivimuurin kivet riveittäin ylhäältä alas maan alle. p = sivun keskikohta, s = sivun mitat (pitkä sivu x tai z), hgt = yläpinta.
static func _muuri(v: Node3D, root: Node3D, p: Vector3, s: Vector3, hgt: float, arpa: RandomNumberGenerator, lohkot: Array) -> void:
	var pitka := maxf(s.x, s.z)
	var paksu := minf(s.x, s.z)
	var suunta := Vector3(1, 0, 0) if s.x > s.z else Vector3(0, 0, 1)
	for rivi in 6:
		var yla := hgt - rivi * 0.44
		var x := -pitka / 2.0 - arpa.randf_range(0.0, 0.4)
		while x < pitka / 2.0:
			var l := arpa.randf_range(0.65, 1.35)
			var q := p + suunta * (x + l / 2.0)
			var g := root.transform * q
			var maa: float = v.h(g.x, g.z) - root.position.y
			if yla > maa - 0.12:
				# Ylärivi on rosoinen: osa kivistä on painunut tai pyörähtänyt.
				var lasku := arpa.randf_range(0.0, 0.1) if rivi > 0 else (arpa.randf_range(0.18, 0.34) if arpa.randf() < 0.14 else arpa.randf_range(-0.04, 0.09))
				var kanta := Basis(Vector3.UP, arpa.randf_range(-0.07, 0.07) + (PI if arpa.randf() < 0.5 else 0.0) + (0.0 if s.x > s.z else PI / 2.0)) * Basis(Vector3.RIGHT, arpa.randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, arpa.randf_range(-0.04, 0.04))
				(lohkot[arpa.randi() % lohkot.size()] as Array).append(Transform3D(kanta.scaled_local(Vector3(l * 1.03, 0.5, paksu * arpa.randf_range(0.94, 1.1))), q + Vector3(0, yla - 0.24 - lasku, 0)))
			x += l


## Kellarin suu muurin ulkosivulla (-Z): kiviholvi, harmaantunut lankkuovi saranoineen ja laakakivet edessä. o = suun keskikohta muurissa.
static func _kellarin_suu(v: Node3D, root: Node3D, o: Vector3, arpa: RandomNumberGenerator, lohkot: Array) -> void:
	var g := root.transform * (o + Vector3(0, 0, -0.9))
	var maa: float = v.h(g.x, g.z) - root.position.y
	var pohja := Vector3(o.x, maa, o.z - 0.32)
	var aseta := func(pos: Vector3, koko: Vector3, kulma: float) -> void:
		(lohkot[arpa.randi() % lohkot.size()] as Array).append(Transform3D((Basis(Vector3.BACK, kulma) * Basis(Vector3.UP, arpa.randf_range(-0.05, 0.05))).scaled_local(koko), pohja + pos))
	for sx: float in [-1.0, 1.0]:  # pielet kahdesta kivestä kerrallaan
		for k in 2:
			aseta.call(Vector3(sx * 0.86, 0.22 + k * 0.46, 0), Vector3(0.62, 0.5, 0.95), 0.0)
	for k in 9:  # holvikivet puolikaarella, säde 0,8 m
		var a := lerpf(0.12, PI - 0.12, k / 8.0)
		aseta.call(Vector3(cos(a) * 0.8, 0.86 + sin(a) * 0.8, 0), Vector3(0.52, 0.31, 0.95), a)
	# Pimeä kellarin sisäpuoli ja ovi, jonka yläreuna seuraa holvia.
	B.mesh(root, B.boxm(Vector3(1.3, 1.5, 0.1)), pohja + Vector3(0, 0.72, 0.1), Color(0.03, 0.03, 0.03))
	for k in 7:
		var x := -0.51 + k * 0.17
		var ylareuna := 0.86 + sqrt(maxf(0.62 * 0.62 - x * x, 0.0)) - 0.02
		var l := B.mesh(root, B.boxm(Vector3(0.16, ylareuna, 0.035)), pohja + Vector3(x, ylareuna / 2.0, -0.12 + (0.004 if k % 2 == 1 else 0.0)), Color(0.42, 0.39, 0.35).darkened(arpa.randf_range(0.0, 0.18)))
		l.name = "Lauta%d" % k
	var rauta := Color(0.12, 0.1, 0.09)
	for y: float in [0.35, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.95, 0.055, 0.012)), pohja + Vector3(-0.08, y, -0.145), rauta)
	B.tube(root, pohja + Vector3(0.42, 0.62, -0.15), pohja + Vector3(0.42, 0.8, -0.15), 0.012, rauta)
	for q: Array in [[Vector3(-0.1, 0.0, -0.75), Vector3(1.25, 0.16, 0.6)], [Vector3(0.12, -0.03, -1.4), Vector3(1.0, 0.15, 0.55)], [Vector3(-0.08, -0.05, -2.0), Vector3(0.8, 0.14, 0.5)]]:
		aseta.call(q[0], q[1], arpa.randf_range(-0.03, 0.03))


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
	var arpa := RandomNumberGenerator.new()
	arpa.seed = 1919
	var lohkot := [[], [], [], [], [], []]  # muodon mukaan: kivien paikat (MultiMesh)
	var sides := [[Vector3(L, 0, t), Vector3(0, 0, -D / 2.0)], [Vector3(L, 0, t), Vector3(0, 0, D / 2.0)],
		[Vector3(t, 0, D), Vector3(-L / 2.0, 0, 0)], [Vector3(t, 0, D), Vector3(L / 2.0, 0, 0)]]
	for i in sides.size():
		var s: Vector3 = sides[i][0]
		var p: Vector3 = sides[i][1]
		var hgt: float = hh[i]
		root.add_child(B.box_shape(Vector3(s.x, hgt + 0.6, s.z), p + Vector3(0, (hgt - 0.6) / 2.0, 0)))
		# Täyte kivien välissä: multa, ettei muurista näy läpi.
		var multa := B.mesh(root, B.boxm(Vector3(s.x - 0.25, hgt + 0.6, s.z - 0.25)), p + Vector3(0, (hgt - 1.5) / 2.0, 0), Color(0.13, 0.12, 0.08))
		multa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_muuri(v, root, p, s, hgt, arpa, lohkot)
	_kellarin_suu(v, root, Vector3(-L / 4.0, 0, -D / 2.0 - t / 2.0), arpa, lohkot)
	for k in lohkot.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _lohko(k)
		mm.instance_count = (lohkot[k] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, lohkot[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = B.shader_mat("res://shaders/luonnonkivi.gdshader", {"savy": [Color(0.45, 0.43, 0.41), Color(0.5, 0.43, 0.4), Color(0.4, 0.4, 0.4)][k % 3], "sammal": 0.72, "siemen": float(k * 3)})
		root.add_child(mmi)
	var poly := PackedVector2Array()
	for q: Vector2 in [Vector2(-L / 2.0 - 1.0, -D / 2.0 - 2.5), Vector2(L / 2.0 + 1.0, -D / 2.0 - 2.5), Vector2(L / 2.0 + 1.0, D / 2.0 + 1.0), Vector2(-L / 2.0 - 1.0, D / 2.0 + 1.0)]:
		var w := root.transform * Vector3(q.x, 0, q.y)
		poly.append(Vector2(w.x, w.z))
	v.call("clear_trees_poly", poly)
	v.set_meta("ahmala_kivijalka", root.position)
