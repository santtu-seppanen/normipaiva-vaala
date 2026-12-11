extends RefCounted
## Rannekello ja rannekoru, jotka sovitetaan ranteen pintaan (docs/rannekello.md).
##
## Ranteen poikkileikkaus mitataan vartaloverkon lepoasennosta kyynärvarren kärjestä (n. 2 cm kämmenluun yläpuolelta),
## joten ranneke kiertää ihon päällä eikä jää sen sisään millään vartalotyypillä. Kello on 90-luvun musta digikello
## (hartsikuori, harmaa LCD-ikkuna seitsensegmenttinumeroin, napit sivuilla, solki kämmenen puolella).
##
## Kehys F (kyynärvarren luun mukana, BoneAttachment3D "lowerarm_*"): Z = kyynärvartta pitkin kohti kättä,
## Y = ranteen selkäpuoli (lepoasennossa kämmenet alas, eli ylös), X = Y × Z.

const N := 48  # poikkileikkauksen kulmat
const FROM_WRIST := 0.018  # kellon keskikohta ranteen nivelestä kyynärpäähän päin
const GAP := 0.0012  # ranneke ihon yläpuolella

# Kello (metreinä): 12–6-suunta kiertää rannetta (X), leveys kyynärvartta pitkin (Z).
const CASE_X := 0.038
const CASE_Z := 0.034
const CASE_H := 0.0085
const STRAP_W := 0.018
const STRAP_T := 0.0024

const RESIN := Color(0.035, 0.035, 0.04)
const PLATE := Color(0.16, 0.18, 0.22)
const LCD := Color(0.62, 0.66, 0.6)
const INK := Color(0.06, 0.07, 0.06)
const STEEL := Color(0.86, 0.87, 0.9)

static var _cache := {}  # "verkko/luu" -> [profiili, kehys]


## Lisää kellon vasempaan ja rannekorun oikeaan ranteeseen. Palauttaa [kello, koru] (Node3D, null jos verkkoa ei ole).
static func lisaa(c: Node3D) -> Array:
	var watch: Node3D = null
	var bracelet: Node3D = null
	var pl := profiili(c, "_l")
	if not pl.is_empty():
		watch = _attach(c, "_l", _watch(pl.r), pl.frame)
	var pr := profiili(c, "_r")
	if not pr.is_empty():
		bracelet = _attach(c, "_r", _bracelet(pr.r), pr.frame)
	return [watch, bracelet]


## Ranteen poikkileikkaus: {"r": PackedFloat32Array (N kulmaa, kulma 0 = selkäpuoli, kasvaa kohti +X), "frame": kehys
## luurangon lepoavaruudessa}. Tyhjä, jos hahmolla ei ole luurangon vartaloverkkoa.
static func profiili(c: Node3D, lr: String) -> Dictionary:
	var mi: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	if mi == null or mi.mesh == null or mi.skin == null or sk == null:
		return {}
	# Ranteen peittävä hiha (MPFB:n paita) mitataan mukaan: kello on silloin hihansuun päällä.
	var mis: Array = [mi]
	for n in sk.get_children():
		if n is MeshInstance3D and n.visible and str(n.name).begins_with("Shirt_") and n.mesh != null and n.skin != null:
			mis.append(n)
	var key := lr
	for m: MeshInstance3D in mis:
		key += "/%d" % m.mesh.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var ia := sk.find_bone("lowerarm" + lr)
	var ih := sk.find_bone("hand" + lr)
	if ia < 0 or ih < 0:
		return {}
	var wrist := sk.get_bone_global_rest(ih).origin
	var axis := (wrist - sk.get_bone_global_rest(ia).origin).normalized()
	var center := wrist - axis * FROM_WRIST
	var up := (Vector3.UP - axis * Vector3.UP.dot(axis)).normalized()
	var side := up.cross(axis).normalized()
	var frame := Transform3D(Basis(side, up, axis), center)
	var inv := frame.affine_inverse()
	var r := PackedFloat32Array()
	r.resize(N)
	for m: MeshInstance3D in mis:
		_cut(m, sk, ia, inv, r)
	# Tyhjät kulmat täytetään naapureista, sitten pehmennetään (pisteitä on harvassa).
	var have := 0
	for x in r:
		have += 1 if x > 0.0 else 0
	if have < N / 3:
		return {}
	for it in N:
		for k in N:
			if r[k] <= 0.0:
				var l := r[posmod(k - 1, N)]
				var h := r[posmod(k + 1, N)]
				r[k] = (l + h) * 0.5 if l > 0.0 and h > 0.0 else maxf(l, h)
	var s := PackedFloat32Array()
	s.resize(N)
	for k in N:
		s[k] = (r[posmod(k - 1, N)] + 2.0 * r[k] + r[posmod(k + 1, N)]) * 0.25
		s[k] = maxf(s[k], r[k] * 0.98)
	var out := {"r": s, "frame": frame}
	_cache[key] = out
	return out


## Kolmioverkon (luurangon verkko) leikkaus kehyksen F tasolla z = 0: suurin säde kulmittain r:ään.
static func _cut(mi: MeshInstance3D, sk: Skeleton3D, ia: int, inv: Transform3D, r: PackedFloat32Array) -> void:
	# Kyynärvarren ja käden pisteet (painavin luu lowerarm-luun alla), lepoasennossa luurangon avaruudessa.
	var skin: Skin = mi.skin
	var bind_to := []
	for b in skin.get_bind_count():
		var nm := str(skin.get_bind_name(b))
		var bone: int = skin.get_bind_bone(b) if nm == "" else sk.find_bone(nm)
		var j := bone
		while j >= 0 and j != ia:
			j = sk.get_bone_parent(j)
		bind_to.append(sk.get_bone_global_rest(bone) * skin.get_bind_pose(b) if j == ia else null)
	var a: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if vs.is_empty() or bi.is_empty():
		return
	var per := bi.size() / vs.size()
	# Pisteet kehykseen F; ranteen ulkopuoliset (eri luu) merkitään.
	var loc := PackedVector3Array()
	loc.resize(vs.size())
	var ok := PackedByteArray()
	ok.resize(vs.size())
	for i in vs.size():
		var best := 0
		for k in per:
			if bw[i * per + k] > bw[i * per + best]:
				best = k
		var b := bi[i * per + best]
		if b >= bind_to.size() or bind_to[b] == null:
			continue
		loc[i] = inv * ((bind_to[b] as Transform3D) * vs[i])
		ok[i] = 1
	# Poikkileikkaus: kolmioiden leikkaus tasolla z = 0 (verkko on liian harva viipaleeksi).
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var add := func(p: Vector3) -> void:
		var d := Vector2(p.x, p.y).length()
		if d > 0.08:
			return
		var k := posmod(roundi(atan2(p.x, p.y) / TAU * N), N)
		r[k] = maxf(r[k], d)
	for t in range(0, idx.size(), 3):
		var ids := [idx[t], idx[t + 1], idx[t + 2]]
		if not ok[ids[0]] or not ok[ids[1]] or not ok[ids[2]]:
			continue
		var cut := []
		for e in 3:
			var p0 := loc[ids[e]]
			var p1 := loc[ids[(e + 1) % 3]]
			if (p0.z < 0.0) == (p1.z < 0.0):
				continue
			cut.append(p0.lerp(p1, p0.z / (p0.z - p1.z)))
		if cut.size() == 2:
			for q in 7:  # leikkausjanan välipisteet täyttävät kulmat
				add.call((cut[0] as Vector3).lerp(cut[1], q / 6.0))


static func _dir(th: float) -> Vector2:
	return Vector2(sin(th), cos(th))


## Kiinnitys kyynärvarren luuhun: solmun kehys F on lepoasennossa ranteen kohdalla.
static func _attach(c: Node3D, lr: String, node: Node3D, frame: Transform3D) -> Node3D:
	var sk: Skeleton3D = c.skeleton
	var ba := BoneAttachment3D.new()
	ba.bone_name = "lowerarm" + lr
	ba.name = "Rannekello" if lr == "_l" else "Rannekoru"
	sk.add_child(ba)
	node.transform = sk.get_bone_global_rest(sk.find_bone("lowerarm" + lr)).affine_inverse() * frame
	ba.add_child(node)
	return node


## Ranneke: kireä nauha ranteen ja kellon kuoren ympäri (kupera verho), kulman mukaan säde.
static func _hull_radii(r: PackedFloat32Array, extra: PackedVector2Array) -> PackedFloat32Array:
	var pts := PackedVector2Array()
	for k in N:
		pts.append(_dir(TAU * k / N) * (r[k] + GAP))
	pts.append_array(extra)
	var hull := Geometry2D.convex_hull(pts)
	var out := PackedFloat32Array()
	out.resize(N)
	for k in N:
		var d := _dir(TAU * k / N)
		var best := 0.0
		for i in hull.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, d * 0.2, hull[i], hull[i + 1])
			if hit != null:
				best = maxf(best, (hit as Vector2).length())
		out[k] = best if best > 0.0 else r[k] + GAP
	return out


static func _mat(col: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = name
	parent.add_child(mi)
	return mi


## Nauha kulmittaisilla säteillä: suorakaiteen poikkileikkaus (leveys Z:ssa, paksuus ulospäin).
static func _band(rad: PackedFloat32Array, w: float, t: float, wave := 0.0, waves := 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(k: int, out: float, z: float) -> Vector3:
		var th := TAU * k / N
		var d := _dir(th)
		var rr := rad[posmod(k, N)] + out
		if waves > 0:
			rr += wave * (0.5 + 0.5 * cos(th * waves))
		return Vector3(d.x * rr, d.y * rr, z)
	var sec := [[0.0, -w * 0.5], [0.0, w * 0.5], [t, w * 0.5], [t, -w * 0.5]]  # sisä, sisä, ulko, ulko
	for k in N:
		for e in 4:
			var a: Array = sec[e]
			var b: Array = sec[(e + 1) % 4]
			var p00: Vector3 = ring.call(k, a[0], a[1])
			var p01: Vector3 = ring.call(k, b[0], b[1])
			var p10: Vector3 = ring.call(k + 1, a[0], a[1])
			var p11: Vector3 = ring.call(k + 1, b[0], b[1])
			var n := (p10 - p00).cross(p01 - p00).normalized()
			for p in [p00, p11, p10, p00, p01, p11]:
				st.set_normal(-n)
				st.add_vertex(p)
	return st.commit()


## Pyöristetty suorakulmainen laatta (kuori, taulu): ääriviiva XZ-tasossa, y0..y1, yläreunassa viiste.
static func _slab(sx: float, sz: float, cr: float, y0: float, y1: float, bevel: float) -> ArrayMesh:
	var outline := PackedVector2Array()
	var seg := 5
	var corners := [Vector2(sx, sz), Vector2(-sx, sz), Vector2(-sx, -sz), Vector2(sx, -sz)]
	for ci in 4:
		var c: Vector2 = corners[ci]
		var cc := c - Vector2(signf(c.x), signf(c.y)) * cr
		for s in seg + 1:
			var ang := PI * 0.5 * ci + PI * 0.5 * s / seg
			outline.append(cc + Vector2(cos(ang), sin(ang)) * cr)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	var top := PackedVector2Array()
	for p in outline:
		top.append(p * ((p.length() - bevel) / p.length()) if p.length() > bevel else p)
	var yb := y1 - bevel
	for i in n:
		var j := (i + 1) % n
		var a := outline[i]
		var b := outline[j]
		var ta := top[i]
		var tb := top[j]
		# Sivu ja viiste.
		for q in [[Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, yb, b.y), Vector3(a.x, yb, a.y)],
				[Vector3(a.x, yb, a.y), Vector3(b.x, yb, b.y), Vector3(tb.x, y1, tb.y), Vector3(ta.x, y1, ta.y)]]:
			var nn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_normal(-nn)
				st.add_vertex(q[idx])
		# Kansi ja pohja (viuhka keskeltä).
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0, y1, 0))
		st.add_vertex(Vector3(ta.x, y1, ta.y))
		st.add_vertex(Vector3(tb.x, y1, tb.y))
		st.set_normal(Vector3.DOWN)
		st.add_vertex(Vector3(0, y0, 0))
		st.add_vertex(Vector3(b.x, y0, b.y))
		st.add_vertex(Vector3(a.x, y0, a.y))
	return st.commit()


## Seitsensegmenttinumerot (esim. "12:34") laatikoina XZ-tasossa y:n korkeudella; luettava suunta: 12 (−X) ylhäällä.
static func _digits(text: String, h: float, y: float, cx: float, cz: float) -> ArrayMesh:
	const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc",
		"7": "abc", "8": "abcdefg", "9": "abcdfg"}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := h * 0.55
	var th := h * 0.13
	# Lukusuunta: ylös = −X (kello 12); ylhäältä (+Y) katsottuna tekstin oikea on silloin −Z.
	var box := func(u0: float, v0: float, u1: float, v1: float) -> void:
		var p := [Vector3(cx - v1, y, cz - u0), Vector3(cx - v1, y, cz - u1), Vector3(cx - v0, y, cz - u1), Vector3(cx - v0, y, cz - u0)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[idx])
	var total := 0.0
	for ch in text:
		total += w * 0.35 if ch == ":" else w * 1.3
	var u := -total * 0.5
	for ch in text:
		if ch == ":":
			box.call(u + w * 0.1, -h * 0.25 - th * 0.5, u + w * 0.1 + th, -h * 0.25 + th * 0.5)
			box.call(u + w * 0.1, h * 0.25 - th * 0.5, u + w * 0.1 + th, h * 0.25 + th * 0.5)
			u += w * 0.35
			continue
		var segs: String = SEG.get(ch, "")
		var v0 := -h * 0.5
		for s in segs:
			match s:
				"a": box.call(u, v0 + h - th, u + w, v0 + h)
				"g": box.call(u, v0 + h * 0.5 - th * 0.5, u + w, v0 + h * 0.5 + th * 0.5)
				"d": box.call(u, v0, u + w, v0 + th)
				"f": box.call(u, v0 + h * 0.5, u + th, v0 + h)
				"b": box.call(u + w - th, v0 + h * 0.5, u + w, v0 + h)
				"e": box.call(u, v0, u + th, v0 + h * 0.5)
				"c": box.call(u + w - th, v0, u + w, v0 + h * 0.5)
		u += w * 1.3
	return st.commit()


static func _watch(r: PackedFloat32Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Kello"
	# Kuoren pohja lepää ranteen selkäpuolella (kulma 0) nauhan päällä.
	var y0 := r[0] + GAP + STRAP_T * 0.5
	var hx := CASE_X * 0.5
	var hz := CASE_Z * 0.5
	var y1 := y0 + CASE_H
	# Ranneke: kireä nauha ranteen ja kuoren korvakkeiden ympäri.
	var lug := PackedVector2Array([Vector2(hx, y0 + CASE_H * 0.35), Vector2(-hx, y0 + CASE_H * 0.35)])
	var strap := _hull_radii(r, lug)
	_mi(root, _band(strap, STRAP_W, STRAP_T), _mat(RESIN.lightened(0.05), 0.4), "Ranneke")
	# Kuori (hartsi), taulu (tummansininen metalli), LCD-ikkuna ja numerot.
	_mi(root, _slab(hx, hz, 0.0045, y0, y1, 0.0015), _mat(RESIN, 0.45), "Kuori")
	_mi(root, _slab(hx - 0.0045, hz - 0.0035, 0.002, y1 - 0.0004, y1 + 0.0002, 0.0002), _mat(PLATE, 0.3, 0.6), "Taulu")
	var lcd_x := 0.0015
	_mi(root, _slab(0.0062, 0.0105, 0.0008, y1 + 0.0002, y1 + 0.00035, 0.0), _mat(STEEL, 0.3, 0.55), "Kehys").position.x = lcd_x
	var lcd := _mat(LCD, 0.15)
	lcd.clearcoat_enabled = true
	_mi(root, _slab(0.0055, 0.0098, 0.0006, y1 + 0.00035, y1 + 0.0005, 0.0), lcd, "LCD").position.x = lcd_x
	_mi(root, _digits("12:34", 0.0058, y1 + 0.00056, lcd_x + 0.0006, 0.0), _mat(INK, 0.6), "Numerot")
	# Pikkuteksti ja värikoristeet taululla (punainen ja sininen viiva kuten 90-luvun digikelloissa).
	var red := BoxMesh.new()
	red.size = Vector3(0.0012, 0.0002, 0.012)
	_mi(root, red, _mat(Color(0.75, 0.15, 0.12), 0.4), "Viiva").position = Vector3(-0.0082, y1 + 0.0003, 0)
	var blue := BoxMesh.new()
	blue.size = Vector3(0.0009, 0.0002, 0.016)
	_mi(root, blue, _mat(Color(0.25, 0.45, 0.85), 0.4), "Viiva2").position = Vector3(0.0095, y1 + 0.0003, 0)
	# Napit: kaksi kättä kohti olevalla sivulla (+Z), yksi kyynärpään puolella (−Z).
	var btn := CylinderMesh.new()
	btn.top_radius = 0.0011
	btn.bottom_radius = 0.0011
	btn.height = 0.003
	btn.radial_segments = 10
	var steel := _mat(STEEL, 0.3, 0.55)
	for p in [Vector3(-0.009, y0 + CASE_H * 0.55, hz), Vector3(0.009, y0 + CASE_H * 0.55, hz), Vector3(-0.009, y0 + CASE_H * 0.55, -hz)]:
		var b := _mi(root, btn, steel, "Nappi")
		b.position = p
		b.rotation.x = PI * 0.5
	# Solki kämmenen puolella (kulma PI): metallinen kehys nauhan päällä.
	var k := N / 2
	var ry := -(strap[k] + STRAP_T)
	# Kehys (neljä tankoa) ja piikki nauhan päällä, vieressä nauhan pidike ja reikiä.
	var solki := Node3D.new()
	solki.name = "Solki"
	root.add_child(solki)
	solki.position = Vector3(0, ry - 0.0006, 0)
	var bx := 0.0075
	var bz := STRAP_W * 0.5 + 0.0012
	for bar in [[Vector3(0, 0, bz), Vector3(2 * bx, 0.0013, 0.0013)], [Vector3(0, 0, -bz), Vector3(2 * bx, 0.0013, 0.0013)],
			[Vector3(bx, 0, 0), Vector3(0.0013, 0.0013, 2 * bz)], [Vector3(-bx, 0, 0), Vector3(0.0013, 0.0013, 2 * bz)],
			[Vector3(-bx * 0.5, -0.0004, 0), Vector3(bx, 0.0008, 0.0009)]]:
		var bmesh := BoxMesh.new()
		bmesh.size = bar[1]
		_mi(solki, bmesh, steel, "Tanko").position = bar[0]
	var keeper := BoxMesh.new()
	keeper.size = Vector3(0.0045, 0.0018, STRAP_W + 0.0012)
	var th_k := PI - 0.42
	var kr := strap[N / 2] + STRAP_T + 0.0004
	var km := _mi(root, keeper, _mat(RESIN.lightened(0.06), 0.45), "Pidike")
	km.position = Vector3(sin(th_k) * kr, cos(th_k) * kr, 0)
	km.rotation.z = -th_k
	var hole := CylinderMesh.new()
	hole.top_radius = 0.0009
	hole.bottom_radius = 0.0009
	hole.height = 0.0006
	hole.radial_segments = 8
	var ink := _mat(Color(0.0, 0.0, 0.0), 0.9)
	for q in 4:
		var th_h := PI + 0.25 + q * 0.14
		var hr := strap[posmod(roundi(th_h / TAU * N), N)] + STRAP_T + 0.0001
		var hm := _mi(root, hole, ink, "Reika")
		hm.position = Vector3(sin(th_h) * hr, cos(th_h) * hr, 0)
		hm.rotation.z = -th_h
	return root


## Hopeinen rannekoru: helmiketju löysästi ranteen ympärillä.
static func _bracelet(r: PackedFloat32Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Koru"
	var rad := _hull_radii(r, PackedVector2Array())
	for k in N:
		rad[k] += 0.003
	_mi(root, _band(rad, 0.0035, 0.0028, 0.0009, 40), _mat(STEEL, 0.28, 0.55), "Ketju")
	return root
