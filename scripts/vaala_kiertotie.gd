extends RefCounted
## Kiertotien 70-luvun omakotitalot (Vaala, yksi-data). Kiertotie 3:n katukuvan (käyttäjän kuva) mukaan: yksikerroksinen
## matala talo, loiva peltiharjakatto (laser 2022: räystäs n. 3 m, harja 3,4–5,8 m), pystylaudoitus, leveä tummanpunainen
## räystäslauta ja ikkunanpuitteet, kadun puolella katettu sisäänkäyntisyvennys ja sen vieressä keltatiilinen seinäosa,
## katolla kaksi mustaa peltipiippua. Kaikkien kadun talojen laser on samanlainen (matala katto); värit muissa kuin
## numerossa 3 ovat arvio (docs/avoimet-viat.md V-92).
## Paikallinen kehys talokohtaisesti: X = pohjan pitkä sivu, -Z = julkisivu lähimmälle tielle, y = 0 maassa.

const B := preload("res://scripts/build.gd")

## Pelin rakennusaineiston (MML) tunnisteet Kiertotien osoitteille (OSM addr:street=Kiertotie, lähin pohja).
const IDS := {-101581: 1, -101580: 2, -101578: 3, -101579: 4, -101568: 5, -101574: 6, -101570: 7, -101573: 8,
	-101558: 9, -101562: 10, -101565: 11, -101563: 12, -101559: 13, -101561: 14, -101523: 15, -101522: 16,
	-101521: 17, -101516: 18, -101520: 19, -101509: 20, -101511: 21, -101512: 23, -101513: 25, -101529: 27,
	-101525: 29, -101526: 31}

const PHOTO := Color(0.84, 0.5, 0.17)  # Kiertotie 3: oranssinkeltainen
const WALLS := [Color(0.84, 0.5, 0.17), Color(0.47, 0.31, 0.2), Color(0.56, 0.22, 0.14), Color(0.83, 0.72, 0.5),
	Color(0.6, 0.62, 0.5), Color(0.86, 0.7, 0.34)]
const TRIM := [Color(0.34, 0.07, 0.05), Color(0.24, 0.15, 0.1), Color(0.92, 0.9, 0.84)]
const BRICK := Color(0.7, 0.52, 0.32)  # kellanruskea tiili (kuva)
const ROOF := Color(0.24, 0.25, 0.27)
const GLASS := Color(0.14, 0.18, 0.22)
const EAVE := 2.9  # räystään korkeus maasta (laser)


## Rakentaa kaikki Kiertotien talot. Palauttaa talojen määrän.
static func build(v: Node3D, grid: Dictionary, body: StaticBody3D) -> int:
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bt := B.Batch.new()
	var n := 0
	for bd in v.data.buildings:
		var id := int(bd.id)
		if not IDS.has(id):
			continue
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() < 3:
			continue
		_house(v, int(IDS[id]), id, pts, float(bd.get("h", 3.8)), grid, body, walls, roofs, bt)
		n += 1
	var mi := MeshInstance3D.new()
	mi.mesh = walls.commit()
	mi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	v.add_child(mi)
	var mr := MeshInstance3D.new()
	mr.mesh = roofs.commit()
	mr.material_override = B.shader_mat("res://shaders/roof.gdshader")
	v.add_child(mr)
	if not bt.is_empty():
		var mb := MeshInstance3D.new()
		mb.mesh = bt.commit()
		mb.material_override = B.vcol_mat()
		v.add_child(mb)
	return n


static func _house(v: Node3D, num: int, id: int, pts: PackedVector2Array, ridge_h: float, grid: Dictionary,
		body: StaticBody3D, walls: SurfaceTool, roofs: SurfaceTool, bt: B.Batch) -> void:
	var ob: Dictionary = v._obb(pts)
	var c: Vector2 = ob.center
	var ax: Vector2 = ob.ax
	var sz: Vector2 = ob.size
	if sz.y > sz.x:
		ax = ob.ay
		sz = Vector2(sz.y, sz.x)
	var ay := Vector2(-ax.y, ax.x)
	# Julkisivu tielle: -Z osoittaa lähimpään tiehen.
	var rd: Array = v._fill_road(c, grid)
	var to_road: Vector2 = rd[0]
	if to_road != Vector2.ZERO and ay.dot(to_road) > 0.0:
		ay = -ay
		ax = -ax
	# Kehys: X = ax, Z = ay (ay osoittaa tiestä poispäin, joten -Z = tielle).
	var L := sz.x
	var D := sz.y
	var lo := INF
	var hi := -INF
	for q in pts:
		lo = minf(lo, v.h(q.x, q.y))
		hi = maxf(hi, v.h(q.x, q.y))
	var xf := Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(ay.x, 0, ay.y)), Vector3(c.x, hi, c.y))
	# Seinäpohja paikallisena: suorakaiteeseen syvennys kadun puolelle (kuva), muu muoto aineistosta.
	var loc := PackedVector2Array()
	for q in pts:
		var d := q - c
		loc.append(Vector2(d.dot(ax), d.dot(ay)))
	var rect: bool = absf(v._poly_area(pts)) > 0.9 * L * D
	var niche := Rect2()
	if rect and L > 12.0:
		# Syvennys julkisivun oikeassa päässä kadulta katsoen (kuva): -Z:aan katsovalle oikea on -X.
		var xa := -L / 2.0 + 1.3
		var xb := xa + 3.6
		var dn := 2.4
		niche = Rect2(xa, -D / 2.0, xb - xa, dn)
		loc = PackedVector2Array([Vector2(-L / 2.0, -D / 2.0), Vector2(xa, -D / 2.0), Vector2(xa, -D / 2.0 + dn),
			Vector2(xb, -D / 2.0 + dn), Vector2(xb, -D / 2.0), Vector2(L / 2.0, -D / 2.0), Vector2(L / 2.0, D / 2.0),
			Vector2(-L / 2.0, D / 2.0)])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var col: Color = PHOTO if num == 3 else WALLS[rng.randi() % WALLS.size()]
	var trim: Color = TRIM[0] if num == 3 else TRIM[rng.randi() % TRIM.size()]
	var y0 := lo - hi - 0.4  # seinä alimpaan kulmaan asti
	var ye := EAVE
	var rise := clampf(ridge_h - EAVE - 0.1, 0.5, 2.4)
	var yr := ye + rise
	# Seinät pystylautana (facade 0,75); ulkonormaali reunan kohtisuorasta, ulospäin pohjasta.
	var front_edges: Array = []  # [a, b] -Z:aan katsovat reunat
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		var e := b - a
		if e.length() < 0.05:
			continue
		var nn := Vector2(e.y, -e.x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + nn * 0.05, loc):
			nn = -nn
		var n3 := Vector3(nn.x, 0, nn.y)
		_q(walls, xf, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, ye, b.y), Vector3(a.x, ye, a.y)], n3, col, 0.75)
		if nn.y < -0.9:
			front_edges.append([a, b])
	# Katto: loiva harjakatto pohjan suorakaiteen yli (myös syvennyksen ja L-pohjan loven yli), räystäs 0,6 m.
	var o := 0.6
	var x0 := -L / 2.0 - o
	var x1 := L / 2.0 + o
	var zf := -D / 2.0 - o
	var zb := D / 2.0 + o
	var yl := ye - rise * o / (D / 2.0)
	var nf := Vector3(0, D / 2.0, -rise).normalized()
	_q(roofs, xf, [Vector3(x0, yl, zf), Vector3(x1, yl, zf), Vector3(x1, yr, 0), Vector3(x0, yr, 0)], nf, ROOF, 1.0)
	_q(roofs, xf, [Vector3(x1, yl, zb), Vector3(x0, yl, zb), Vector3(x0, yr, 0), Vector3(x1, yr, 0)], Vector3(0, nf.y, -nf.z), ROOF, 1.0)
	# Päätykolmiot laudoitettuina.
	for sx: float in [-1.0, 1.0]:
		var gx := sx * L / 2.0
		_q(walls, xf, [Vector3(gx, ye, -D / 2.0), Vector3(gx, ye, D / 2.0), Vector3(gx, yr, 0), Vector3(gx, yr, 0)], Vector3(sx, 0, 0), col, 0.75)
	# Räystäslaudat (leveä tummanpunainen kuvassa) ja räystään alapinta.
	var bw := 0.38
	for sz2: float in [-1.0, 1.0]:
		_box(bt, xf, Vector3(x1 - x0 + 0.06, bw, 0.05), Vector3(0, yl - bw / 2.0 + 0.06, sz2 * (D / 2.0 + o)), trim)
	var slope_len := sqrt(pow(D / 2.0 + o, 2) + pow(yr - yl, 2))
	var ang := atan2(yr - yl, D / 2.0 + o)
	for sx: float in [-1.0, 1.0]:
		for sz2: float in [-1.0, 1.0]:
			_box(bt, xf, Vector3(0.05, bw, slope_len), Vector3(sx * (L / 2.0 + o), (yl + yr) / 2.0 - bw / 2.0 + 0.06, sz2 * (D / 2.0 + o) / 2.0),
				trim, Basis(Vector3.RIGHT, sz2 * ang))
	_box(bt, xf, Vector3(x1 - x0, 0.04, zb - zf), Vector3(0, ye - 0.02, 0), trim.darkened(0.25))
	# Syvennyksen kulmatolppa (L-pohjan loven ulkokulma tai suorakaiteen syvennyksen reunat ovat seinää).
	var bb := Rect2(Vector2(-L / 2.0, -D / 2.0), Vector2(L, D))
	for k: Vector2 in [bb.position, Vector2(bb.end.x, bb.position.y), bb.end, Vector2(bb.position.x, bb.end.y)]:
		var inside := false
		for q in loc:
			if q.distance_to(k) < 0.3:
				inside = true
		if not inside:
			_box(bt, xf, Vector3(0.16, ye - y0, 0.16), Vector3(k.x - signf(k.x) * 0.1, (ye + y0) / 2.0, k.y - signf(k.y) * 0.1), trim)
	# Kadun puoli: ikkunat (3 kpl, tummanpunaiset puitteet) ja syvennyksen vieressä tiiliosa; ovi syvennyksen perällä.
	var door := Vector3.INF
	if niche.size != Vector2.ZERO:
		var bx := niche.end.x + 1.0
		var bm := MeshInstance3D.new()  # keltatiili tiilivarjostimella (saumat)
		bm.mesh = B.boxm(Vector3(2.0, ye - y0 - 0.1, 0.1))
		bm.material_override = B.shader_mat("res://shaders/bricks.gdshader", {"brick": BRICK, "mortar": BRICK.lightened(0.3)})
		bm.transform = xf * Transform3D(Basis(), Vector3(bx, (ye + y0) / 2.0 - 0.05, -D / 2.0 - 0.05))
		v.add_child(bm)
		var dz := niche.position.y + niche.size.y
		door = Vector3(niche.get_center().x + 0.6, 0, dz)
		_box(bt, xf, Vector3(1.0, 2.1, 0.08), Vector3(door.x, 1.05, dz - 0.04), Color(0.36, 0.22, 0.14))
		_box(bt, xf, Vector3(0.06, 0.06, 0.06), Vector3(door.x + 0.35, 1.05, dz - 0.1), Color(0.8, 0.75, 0.6))
		_box(bt, xf, Vector3(niche.size.x, 0.1, niche.size.y), Vector3(niche.get_center().x, 0.05, niche.get_center().y), Color(0.55, 0.54, 0.5))
		var wx0 := L / 2.0 - 1.6
		var wx1 := niche.end.x + 2.9
		for k in 3:
			var wx := lerpf(wx0, wx1, k / 2.0)
			_window(bt, xf, Vector3(wx, 1.65, -D / 2.0), Vector3(0, 0, -1), 1.15 if k < 2 else 1.3, 1.05 if k < 2 else 0.75, trim)
	else:
		# Aineiston muoto: ikkunat pisimmälle kadun puoleiselle reunalle, ovi lyhimmän (loven) reunan keskelle.
		var longest: Array = []
		var shortest: Array = []
		for fe: Array in front_edges:
			var ln := (fe[1] as Vector2).distance_to(fe[0])
			if longest.is_empty() or ln > (longest[1] as Vector2).distance_to(longest[0]):
				longest = fe
			if shortest.is_empty() or ln < (shortest[1] as Vector2).distance_to(shortest[0]):
				shortest = fe
		if not longest.is_empty():
			var a: Vector2 = longest[0]
			var b: Vector2 = longest[1]
			var nw := maxi(1, int(a.distance_to(b) / 3.2))
			for k in nw:
				var p := a.lerp(b, (k + 0.5) / nw)
				_window(bt, xf, Vector3(p.x, 1.65, p.y), Vector3(0, 0, -1), 1.2, 1.05, trim)
		var ds: Array = shortest if front_edges.size() > 1 else []
		if not ds.is_empty():
			var p: Vector2 = ((ds[0] as Vector2) + (ds[1] as Vector2)) / 2.0
			door = Vector3(p.x, 0, p.y)
			_box(bt, xf, Vector3(1.0, 2.1, 0.08), Vector3(p.x, 1.05, p.y - 0.04), Color(0.36, 0.22, 0.14))
		elif not longest.is_empty():
			var p: Vector2 = ((longest[0] as Vector2) + (longest[1] as Vector2)) / 2.0 + Vector2(0.0, 0.0)
			door = Vector3(p.x + 1.8, 0, p.y)
			_box(bt, xf, Vector3(1.0, 2.1, 0.08), Vector3(door.x, 1.05, p.y - 0.04), Color(0.36, 0.22, 0.14))
	# Päädyt ja takasivu: ikkunat.
	for sx: float in [-1.0, 1.0]:
		_window(bt, xf, Vector3(sx * L / 2.0, 1.65, D * 0.15), Vector3(sx, 0, 0), 1.1, 1.0, trim)
	for k in maxi(2, int(L / 4.5)):
		var wx := -L / 2.0 + L * (k + 0.5) / maxi(2, int(L / 4.5))
		_window(bt, xf, Vector3(wx, 1.65, D / 2.0), Vector3(0, 0, 1), 1.3, 1.05, trim)
	# Mustat peltipiiput (kuvassa iso matala ja pienempi).
	for ch: Array in [[-L * 0.22, Vector3(1.1, 0.9, 0.8)], [L * 0.12, Vector3(0.55, 0.75, 0.55)]]:
		var s: Vector3 = ch[1]
		_box(bt, xf, s, Vector3(float(ch[0]), yr + s.y / 2.0 - 0.15, 0.5), Color(0.08, 0.08, 0.09))
	# Törmäys pohjan muodon mukaan (syvennys jää avoimeksi ovelle asti).
	for part: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(loc):
		var hull := PackedVector3Array()
		for q in part:
			hull.append(Vector3(q.x, y0, q.y))
			hull.append(Vector3(q.x, ye, q.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = hull
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = xf
		body.add_child(cs)
	# Pohja ajoalueesta pois (räystään kokoisena) ja ovi taloluetteloon (main.gd lisää out * 1,0).
	var poly := PackedVector2Array()
	for k: Vector2 in [Vector2(x0, zf), Vector2(x1, zf), Vector2(x1, zb), Vector2(x0, zb)]:
		var w := xf * Vector3(k.x, 0, k.y)
		poly.append(Vector2(w.x, w.z))
	v._bld_polys.append(poly)
	if door != Vector3.INF:
		var out := xf.basis * Vector3.FORWARD
		var dp := xf * door
		v.house_doors.append({"pos": Vector3(dp.x, v.h(dp.x, dp.z), dp.z), "out": out, "type": "house", "len": L, "id": id})


## Neliö kahtena kolmiona, väri ja aineen tyyppi alfassa (facade: 0,75 pystylauta; roof: 1,0 saumapelti).
static func _q(st: SurfaceTool, xf: Transform3D, ps: Array, n: Vector3, col: Color, kind: float) -> void:
	var nw := (xf.basis * n).normalized()
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(col.r, col.g, col.b, kind))
		st.set_normal(nw)
		st.set_uv(Vector2.ZERO)  # ei kerrosvyöhykkeitä (facade.gdshader): yksikerroksinen laudoitus
		st.add_vertex(xf * (ps[i] as Vector3))


static func _box(bt: B.Batch, xf: Transform3D, size: Vector3, pos: Vector3, col: Color, bs := Basis()) -> void:
	bt.add(B.boxm(size), xf * Transform3D(bs, pos), col)


## Ikkuna seinässä: puite, lasi ja pystypuite. p seinän pinnassa, nrm ulospäin (paikallinen).
static func _window(bt: B.Batch, xf: Transform3D, p: Vector3, nrm: Vector3, w: float, h: float, frame: Color) -> void:
	var bs := Basis(Vector3.UP, atan2(nrm.x, nrm.z))
	_box(bt, xf, Vector3(w + 0.2, h + 0.2, 0.05), p + nrm * 0.03, frame, bs)
	_box(bt, xf, Vector3(w, h, 0.05), p + nrm * 0.05, GLASS, bs)
	_box(bt, xf, Vector3(0.06, h, 0.06), p + nrm * 0.07 + bs * Vector3(w * 0.15, 0, 0), frame, bs)
	_box(bt, xf, Vector3(w + 0.3, 0.06, 0.16), p + nrm * 0.08 + Vector3(0, -h / 2.0 - 0.12, 0), Color(0.6, 0.6, 0.6), bs)
