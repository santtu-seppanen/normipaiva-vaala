extends RefCounted
## Kiertotien 70-luvun omakotitalot (Vaala, yksi-data). Kiertotie 3:n katukuvan (käyttäjän kuva) mukaan: yksikerroksinen
## matala talo, loiva peltiharjakatto (laser 2022: räystäs n. 3 m, harja 3,4–5,8 m), pystylaudoitus, leveä tummanpunainen
## räystäslauta ja ikkunanpuitteet; kadun puolella pieni ulko-oven syvennys, keltatiilinen seinäosa, autokatos ja eteen
## ulkoneva varasto saman lappeen alla (räystäs porrastuu), katolla kaksi mustaa peltipiippua. Kaikkien kadun talojen laser on samanlainen (matala katto); värit muissa kuin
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
	# Pohja. Kiertotie 3:n kuva kadulta vasemmalta oikealle (kadulta katsoen oikea = -X): pensaan takana pieni
	# ulko-oven syvennys, päärungon julkisivu kolmine ikkunoineen, keltatiilinen seinäosa, autokatos (avoin, perällä
	# ovi) ja eteen ulkoneva varasto. Räystäs porrastuu tiiliosan kohdalla: tiiliosan, autokatoksen ja varaston yllä
	# katto jatkuu samaa lapetta ulkonevan osan eteen (matalampi räystäs). Suorakaiteen etureuna = varaston etuseinä.
	var loc := PackedVector2Array()
	for q in pts:
		var d := q - c
		loc.append(Vector2(d.dot(ax), d.dot(ay)))
	var rect: bool = absf(v._poly_area(pts)) > 0.9 * L * D
	var wing := false
	var zF := -D / 2.0  # päärungon julkisivu
	var xs := -L / 2.0  # varaston ja autokatoksen raja (kadulta katsoen varaston vasen reuna)
	var xc1 := -L / 2.0  # autokatoksen vasen reuna = tiiliosan oikea reuna
	var xstep := -L / 2.0 - 0.6  # räystään porras (ulkonevan katon vasen reuna)
	var zC := zF
	var dn0 := 0.0
	var dn1 := 0.0
	var zN := zF
	if rect and L > 12.0:
		wing = true
		zF = -D / 2.0 + 2.0
		xs = -L / 2.0 + 2.6
		xc1 = xs + 3.2
		xstep = xc1 + 2.0
		zC = zF + 1.2
		dn1 = L / 2.0 - 1.4
		dn0 = dn1 - 1.3
		zN = zF + 0.9
		loc = PackedVector2Array([Vector2(-L / 2.0, -D / 2.0), Vector2(xs, -D / 2.0), Vector2(xs, zC), Vector2(xc1, zC),
			Vector2(xc1, zF), Vector2(dn0, zF), Vector2(dn0, zN), Vector2(dn1, zN), Vector2(dn1, zF), Vector2(L / 2.0, zF),
			Vector2(L / 2.0, D / 2.0), Vector2(-L / 2.0, D / 2.0)])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var col: Color = PHOTO if num == 3 else WALLS[rng.randi() % WALLS.size()]
	var trim: Color = TRIM[0] if num == 3 else TRIM[rng.randi() % TRIM.size()]
	var y0 := lo - hi - 0.4  # seinä alimpaan kulmaan asti
	var ye := EAVE
	var rise := clampf(ridge_h - EAVE - 0.1, 0.5, 2.4)
	var yr := ye + rise
	var yat := func(z: float) -> float: return yr - rise * absf(z) / (D / 2.0)  # lappeen korkeus (harja z = 0)
	# Seinät pystylautana (facade 0,75) lappeen alle asti; ulkonormaali reunan kohtisuorasta, ulospäin pohjasta.
	var front_edges: Array = []  # [a, b] -Z:aan katsovat reunat
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		var e2 := b - a
		if e2.length() < 0.05:
			continue
		var nn := Vector2(e2.y, -e2.x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + nn * 0.05, loc):
			nn = -nn
		var n3 := Vector3(nn.x, 0, nn.y)
		var ya: float = yat.call(a.y)
		var yb: float = yat.call(b.y)
		if absf(a.y) < 0.01 or absf(b.y) < 0.01 or signf(a.y) == signf(b.y):
			_q(walls, xf, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, yb, b.y), Vector3(a.x, ya, a.y)], n3, col, 0.75)
		else:  # pääty harjan yli: kaksi osaa
			var m := Vector2(a.x, 0.0)
			_q(walls, xf, [Vector3(a.x, y0, a.y), Vector3(m.x, y0, 0), Vector3(m.x, yr, 0), Vector3(a.x, ya, a.y)], n3, col, 0.75)
			_q(walls, xf, [Vector3(m.x, y0, 0), Vector3(b.x, y0, b.y), Vector3(b.x, yb, b.y), Vector3(m.x, yr, 0)], n3, col, 0.75)
		if nn.y < -0.9:
			front_edges.append([a, b])
	# Katto: loiva harjakatto (harja pohjan keskellä), räystäs 0,6 m; etulappe ulottuu ulkonevan osan kohdalla pidemmälle.
	var o := 0.6
	var x0 := -L / 2.0 - o
	var x1 := L / 2.0 + o
	var zf := -D / 2.0 - o
	var zfm := zF - o
	var zb := D / 2.0 + o
	var nf := Vector3(0, D / 2.0, -rise).normalized()
	var nb := Vector3(0, nf.y, -nf.z)
	if wing:
		_q(roofs, xf, [Vector3(x0, yat.call(zf), zf), Vector3(xstep, yat.call(zf), zf), Vector3(xstep, yr, 0), Vector3(x0, yr, 0)], nf, ROOF, 1.0)
		_q(roofs, xf, [Vector3(xstep, yat.call(zfm), zfm), Vector3(x1, yat.call(zfm), zfm), Vector3(x1, yr, 0), Vector3(xstep, yr, 0)], nf, ROOF, 1.0)
	else:
		_q(roofs, xf, [Vector3(x0, yat.call(zf), zf), Vector3(x1, yat.call(zf), zf), Vector3(x1, yr, 0), Vector3(x0, yr, 0)], nf, ROOF, 1.0)
	_q(roofs, xf, [Vector3(x1, yat.call(zb), zb), Vector3(x0, yat.call(zb), zb), Vector3(x0, yr, 0), Vector3(x1, yr, 0)], nb, ROOF, 1.0)
	# Räystäslaudat (leveä tummanpunainen kuvassa) räystäiden ja päätyjen reunoille.
	var bw := 0.38
	var edges: Array = []
	if wing:
		edges.append([Vector3(x0, 0, zf), Vector3(xstep, 0, zf)])
		edges.append([Vector3(xstep, 0, zf), Vector3(xstep, 0, zfm)])
		edges.append([Vector3(xstep, 0, zfm), Vector3(x1, 0, zfm)])
		edges.append([Vector3(x1, 0, zfm), Vector3(x1, 0, 0)])
	else:
		edges.append([Vector3(x0, 0, zf), Vector3(x1, 0, zf)])
		edges.append([Vector3(x1, 0, zf), Vector3(x1, 0, 0)])
	edges.append([Vector3(x0, 0, zf), Vector3(x0, 0, 0)])
	for sx: float in [x0, x1]:
		edges.append([Vector3(sx, 0, 0), Vector3(sx, 0, zb)])
	edges.append([Vector3(x0, 0, zb), Vector3(x1, 0, zb)])
	for ed: Array in edges:
		var pa: Vector3 = ed[0]
		var pb: Vector3 = ed[1]
		pa.y = yat.call(pa.z) + 0.06 - bw / 2.0
		pb.y = yat.call(pb.z) + 0.06 - bw / 2.0
		var dv := pb - pa
		_box(bt, xf, Vector3(0.05, bw, dv.length() + 0.05), (pa + pb) / 2.0, trim, Basis.looking_at(dv.normalized(), Vector3.UP if absf(dv.normalized().y) < 0.99 else Vector3.RIGHT))
	# Ulkonevan katon alapinta (autokatoksen katto) ja kivetys.
	var door := Vector3.INF
	if wing:
		var ys: float = yat.call(-D / 2.0) - 0.06
		_box(bt, xf, Vector3(xstep - x0, 0.04, zF - zf), Vector3((x0 + xstep) / 2.0, ys, (zf + zF) / 2.0), trim.darkened(0.3))
		_box(bt, xf, Vector3(xc1 - xs, 0.12, zC + D / 2.0), Vector3((xs + xc1) / 2.0, 0.04, (zC - D / 2.0) / 2.0), Color(0.4, 0.39, 0.37))
		# Keltatiilinen seinäosa päärungon julkisivussa autokatoksen vieressä.
		var bm := MeshInstance3D.new()
		bm.mesh = B.boxm(Vector3(xstep - xc1, ys - y0, 0.1))
		bm.material_override = B.shader_mat("res://shaders/bricks.gdshader", {"brick": BRICK, "mortar": BRICK.lightened(0.3)})
		bm.transform = xf * Transform3D(Basis(), Vector3((xc1 + xstep) / 2.0, (ys + y0) / 2.0, zF - 0.05))
		v.add_child(bm)
		# Autokatoksen perällä ovi (varasto/kodinhoitohuone).
		_box(bt, xf, Vector3(0.9, 2.0, 0.08), Vector3(xs + 1.0, 1.0, zC - 0.04), Color(0.3, 0.2, 0.13))
		# Ulko-ovi pienessä syvennyksessä (pensaan takana kuvassa), kynnyslaatta.
		door = Vector3((dn0 + dn1) / 2.0, 0, zN)
		_box(bt, xf, Vector3(1.0, 2.1, 0.08), Vector3(door.x, 1.05, zN - 0.04), Color(0.36, 0.22, 0.14))
		_box(bt, xf, Vector3(0.06, 0.06, 0.06), Vector3(door.x - 0.35, 1.05, zN - 0.1), Color(0.8, 0.75, 0.6))
		_box(bt, xf, Vector3(dn1 - dn0 + 0.6, 0.12, 1.5), Vector3(door.x, 0.04, zN - 0.75), Color(0.55, 0.54, 0.5))
		# Julkisivun ikkunat: kaksi isoa vasemmalla (oven puolella), pieni tiiliosan vieressä.
		var wx0 := dn0 - 1.5
		var wx1 := xstep + 0.9
		for k in 3:
			var wx := lerpf(wx0, wx1, k / 2.0)
			_window(bt, xf, Vector3(wx, 1.65, zF), Vector3(0, 0, -1), 1.15 if k < 2 else 1.3, 1.05 if k < 2 else 0.75, trim)
		# Varaston etuseinässä ei ikkunaa (kuva); päädyssä pieni ikkuna.
		_window(bt, xf, Vector3(-L / 2.0, 1.7, -D / 2.0 + 1.3), Vector3(-1, 0, 0), 0.7, 0.6, trim)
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
		_window(bt, xf, Vector3(sx * L / 2.0, 1.65, D * 0.2), Vector3(sx, 0, 0), 1.1, 1.0, trim)
	for k in maxi(2, int(L / 4.5)):
		var wx := -L / 2.0 + L * (k + 0.5) / maxi(2, int(L / 4.5))
		_window(bt, xf, Vector3(wx, 1.65, D / 2.0), Vector3(0, 0, 1), 1.3, 1.05, trim)
	# Mustat peltipiiput (kuvassa iso matala ja pienempi) lappeella.
	for ch: Array in [[-L * 0.22, Vector3(1.1, 0.9, 0.8)], [L * 0.12, Vector3(0.55, 0.75, 0.55)]]:
		var sv: Vector3 = ch[1]
		_box(bt, xf, sv, Vector3(float(ch[0]), yr + sv.y / 2.0 - 0.15, 0.5), Color(0.08, 0.08, 0.09))
	# Törmäys pohjan muodon mukaan (syvennys jää avoimeksi ovelle asti).
	for part: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(loc):
		var hull := PackedVector3Array()
		for q in part:
			hull.append(Vector3(q.x, y0, q.y))
			hull.append(Vector3(q.x, yat.call(-D / 2.0), q.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = hull
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = xf
		body.add_child(cs)
	# Pohja ajoalueesta pois (räystään kokoisena) ja ovi taloluetteloon (main.gd lisää out * 1,0).
	var poly := PackedVector2Array()
	for k: Vector2 in [Vector2(x0, zf), Vector2(x1, zf), Vector2(x1, zb), Vector2(x0, zb)]:  # räystään ulkoraja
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
