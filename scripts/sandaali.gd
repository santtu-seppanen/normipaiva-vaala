extends RefCounted
## Sandaalit MPFB-hahmolle (look.shoe "sandaali", character.gd _setup_mpfb; V-232): paljaat jalkaterät (Feet-lisäosa) ja
## niiden alle pohja, kaksi hihnaa jalkapöydän yli ja kantakuppi. MakeHumanin kengät ovat kaikki umpikenkiä.
##
## Kaikki mitat lasketaan jalkaterän verkosta (lepoasento, Feet-verkon avaruus, +Z = varpaat):
## - pohja: jalanjäljen kupera ääriviiva + REUNA; yläpinta jalkapohjan alimmassa kohdassa, paksuus POHJA. Malli on
##   nostettu lenkkarin pohjan mukaan (character.gd SOLE) ja paljas jalkapohja on vain pari milliä sen yläpuolella, joten
##   mallia nostetaan erotuksen verran (verkon meta "nosto" -> character.gd _shoe_lift): pohjan alapinta osuu maahan
## - hihna: jalan poikkileikkauksen kupera yläkaari pohjan reunasta reunaan hihnan etu- ja takareunan kohdalla (hihna
##   kallistuu jalkapöydän mukana), VARA irti ihosta
## - kantakuppi: kantapään kupera ääriviiva neljällä korkeudella pohjasta KUPPI_H:hon
## Jokainen piste saa lähimmän jalkaterän pisteen luupainot: pohja taipuu päkiästä varpaiden mukana.
const AVAIN := "sandaali_v3"  # välimuisti Feet-verkon metassa
const REUNA := 0.004  # m: pohja jalanjäljen ulkopuolelle
const VARA := 0.0012  # hihnan sisäpinta ihosta
const PAKSUUS := 0.0025  # hihnan ja kupin paksuus
const POHJA := 0.009  # pohjan paksuus
## Lenkkarin alin piste lepoasennossa on kaarevan pohjan kärki tai kanta, ei tukipinta: ilman korjausta sandaalin pohja jäi
## Idle-asennossa 3,4 mm ilmaan (kengat.tscn --e3 2026-12-23, Sinikka f_sinikka ja Minttu f_bust, oikea jalka; lenkkari 0,4 mm).
const NOSTO_KORJAUS := -0.003
const HIHNAT := [[0.72, 0.018], [0.54, 0.026]]  # [keskikohta kannasta (osuus jalan pituudesta), leveys m]
const KUPPI := 0.3  # kantakupin pituus jalan pituudesta
const KUPPI_H := 0.03  # ja korkeus pohjasta kantapään takana (m); sivuilla kuppi madaltuu KUPPI_PAA-osaan
const KUPPI_PAA := 0.4
const N := 14  # pisteitä hihnan poikki ja kupin ympäri


class Rak:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var l := PackedInt32Array()  # lähdepiste jalkaterän verkossa (luupainot)


## Sandaalit hahmon jalkoihin. feet = näkyvä Feet-lisäosa, kenka = saman tyypin lenkkari (shoes05, piilossa): maan taso.
static func liita(c: Node3D, feet: MeshInstance3D, kenka: MeshInstance3D, col: Color) -> MeshInstance3D:
	var mesh: ArrayMesh = feet.mesh.get_meta(AVAIN) if feet.mesh.has_meta(AVAIN) else null
	if mesh == null:
		mesh = _rakenna(feet, kenka)
		if mesh == null:
			return null
		feet.mesh.set_meta(AVAIN, mesh)
	var mi := MeshInstance3D.new()
	mi.name = "Sandaalit"
	mi.mesh = mesh
	mi.skin = feet.skin
	mi.transform = feet.transform
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	c.skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(c.skeleton)
	return mi


static func _rakenna(feet: MeshInstance3D, kenka: MeshInstance3D) -> ArrayMesh:
	var a: Array = feet.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if vs.is_empty() or bi.is_empty():
		return null
	var per := bi.size() / vs.size()
	var maa := INF
	if kenka != null and kenka.mesh != null:
		var t := feet.transform.affine_inverse() * kenka.transform
		for v in (kenka.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			maa = minf(maa, (t * v).y)
	var o := Rak.new()
	var nosto := 0.0
	for puoli: float in [-1.0, 1.0]:
		var idx := PackedInt32Array()
		for i in vs.size():
			if vs[i].x * puoli > 0.0:
				idx.append(i)
		if idx.size() >= 20:
			nosto = maxf(nosto, _jalka(o, vs, idx, maa))
	if o.v.is_empty():
		return null
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for k in o.v.size():
		var s := o.l[k] * per
		var parhaat: Array = []
		for j in per:
			parhaat.append([bw[s + j], bi[s + j]])
		parhaat.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		var sum := 0.0
		for j in 4:
			sum += float(parhaat[j][0]) if j < per else 0.0
		for j in 4:
			bones.append(int(parhaat[j][1]) if j < per else 0)
			weights.append(float(parhaat[j][0]) / sum if j < per and sum > 0.0 else 0.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = o.v
	arr[Mesh.ARRAY_NORMAL] = o.n
	arr[Mesh.ARRAY_COLOR] = o.c
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = o.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("nosto", nosto * feet.transform.basis.get_scale().y)  # mallin nosto, jolla pohjan alapinta on maassa
	return m


## Yhden jalan sandaali. Palauttaa nostotarpeen: maan taso - pohjan alapinta (Feet-verkon avaruus).
static func _jalka(o: Rak, vs: PackedVector3Array, idx: PackedInt32Array, maa: float) -> float:
	var y0 := INF
	var z0 := INF
	var z1 := -INF
	var ruudut := {}
	for i in idx:
		y0 = minf(y0, vs[i].y)
		z0 = minf(z0, vs[i].z)
		z1 = maxf(z1, vs[i].z)
		var key := Vector3i((vs[i] / 0.02).floor())
		if not ruudut.has(key):
			ruudut[key] = []
		(ruudut[key] as Array).append(i)
	var pit := z1 - z0
	var yt := y0  # pohjan yläpinta = jalkapohjan alin kohta
	var yb := yt - POHJA
	if OS.get_environment("SANDAALI_LOKI") != "":
		print("SANDAALI pituus %.1f cm, pohja %.1f mm (jalkapohja %.4f, maa %.4f)" % [pit * 100.0, (yt - yb) * 1000.0, yt, maa])
	var lahin := func(p: Vector3) -> int:
		var paras := -1
		var d2 := INF
		var k0 := Vector3i((p / 0.02).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					for i: int in ruudut.get(k0 + Vector3i(dx, dy, dz), []):
						var d := vs[i].distance_squared_to(p)
						if d < d2:
							d2 = d
							paras = i
		if paras < 0:
			for i in idx:
				var d := vs[i].distance_squared_to(p)
				if d < d2:
					d2 = d
					paras = i
		return paras
	# Pohja.
	var jalki := PackedVector2Array()
	for i in idx:
		if vs[i].y < y0 + 0.03:
			jalki.append(Vector2(vs[i].x, vs[i].z))
	var hull := Geometry2D.convex_hull(jalki)
	var keha := _tasaa(hull, 37)  # suljettu: viimeinen = ensimmäinen
	var cen := Vector2.ZERO
	for k in 36:
		cen += keha[k] / 36.0
	var norm := _normaalit(keha, cen, true)
	for k in keha.size():
		keha[k] += norm[k] * REUNA
	var yla: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var ala: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var sivu: Array = [PackedVector3Array(), PackedVector3Array()]
	var n_yla: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var n_ala: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var n_sivu: Array = [PackedVector3Array(), PackedVector3Array()]
	var s3: Array = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for k in keha.size():
		var osat := [keha[k], cen.lerp(keha[k], 0.5), cen]
		for r in 3:
			var q: Vector2 = osat[r]
			yla[r].append(Vector3(q.x, yt, q.y))
			ala[r].append(Vector3(q.x, yb, q.y))
			n_yla[r].append(Vector3.UP)
			n_ala[r].append(Vector3.DOWN)
			s3[r].append(lahin.call(Vector3(q.x, yt + 0.004, q.y)))
		sivu[0].append(Vector3(keha[k].x, yt, keha[k].y))
		sivu[1].append(Vector3(keha[k].x, yb, keha[k].y))
		for r in 2:
			n_sivu[r].append(Vector3(norm[k].x, 0.0, norm[k].y))
	_ruudukko(o, yla, n_yla, Color(0.86, 0.76, 0.62), s3)  # pohjallinen: vaalea nahka
	_ruudukko(o, ala, n_ala, Color(0.3, 0.28, 0.26), s3)
	_ruudukko(o, sivu, n_sivu, Color(0.94, 0.94, 0.94), [s3[0], s3[0]])
	# Hihnat jalkapöydän yli.
	for h: Array in HIHNAT:
		var rivit: Array = []
		var nrm: Array = []
		for reuna: float in [-0.5, 0.5]:
			var zc: float = z0 + pit * float(h[0]) + float(h[1]) * reuna
			var x := _leveys(keha, zc)
			var polku := _poikki(vs, idx, zc, 0.004, x.x + 0.003, x.y - 0.003, yt)
			var c2 := Vector2((x.x + x.y) * 0.5, yt)
			var n2 := _normaalit(polku, c2, false)
			var rivi := PackedVector3Array()
			var rn := PackedVector3Array()
			for k in polku.size():
				rn.append(Vector3(n2[k].x, n2[k].y, 0.0))
				rivi.append(Vector3(polku[k].x, polku[k].y, zc) + rn[k] * VARA)
			rivit.append(rivi)
			nrm.append(rn)
		_nauha(o, rivit, nrm, Color.WHITE, lahin)
	# Kantakuppi.
	var za := z0 + pit * KUPPI
	var kupit: Array = []
	var kn: Array = []
	for r in 4:
		var yk := yt + KUPPI_H * r / 3.0
		var p2 := PackedVector2Array()
		for i in idx:  # ääriviiva kaikesta rivin alla ja 12 mm sen yläpuolella: yläreuna ei uppoa kantapään pullistumaan
			if vs[i].z < za + 0.015 and vs[i].y < yk + 0.012:
				p2.append(Vector2(vs[i].x, vs[i].z))
		var ketju := _tasaa(_kaari(Geometry2D.convex_hull(p2), za), N + 2)
		var kc := Vector2.ZERO
		for q in ketju:
			kc += q / ketju.size()
		var n2 := _normaalit(ketju, Vector2(kc.x, za), false)
		var rivi := PackedVector3Array()
		var rn := PackedVector3Array()
		for k in ketju.size():
			rn.append(Vector3(n2[k].x, 0.0, n2[k].y))
			# Kuppi madaltuu sivuille: ylempi ääriviiva on alempaa leveämpi, joten matalampi kohta ei mene ihoon.
			var kork := lerpf(KUPPI_PAA, 1.0, pow(sin(PI * k / (ketju.size() - 1.0)), 0.6))
			rivi.append(Vector3(ketju[k].x, yt + (yk - yt) * kork, ketju[k].y) + rn[k] * VARA)
		kupit.append(rivi)
		kn.append(rn)
	_nauha(o, kupit, kn, Color(0.97, 0.97, 0.97), lahin)
	return (maa - yb + NOSTO_KORJAUS) if maa < INF else 0.0


## Murtoviiva n pisteeksi tasavälein kaaren pituuden mukaan (päätepisteet säilyvät).
static func _tasaa(p: PackedVector2Array, n: int) -> PackedVector2Array:
	var len := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		len.append(len[i - 1] + p[i].distance_to(p[i - 1]))
	var out := PackedVector2Array()
	var k := 1
	for j in n:
		var s := len[len.size() - 1] * j / (n - 1)
		while k < p.size() - 1 and len[k] < s:
			k += 1
		var seg := len[k] - len[k - 1]
		out.append(p[k - 1].lerp(p[k], clampf((s - len[k - 1]) / seg, 0.0, 1.0) if seg > 1e-9 else 0.0))
	return out


## Viivan pisteiden normaalit tasossa, keskipisteestä cen poispäin. suljettu: viimeinen piste = ensimmäinen.
static func _normaalit(p: PackedVector2Array, cen: Vector2, suljettu: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := p.size()
	for k in m:
		var a := p[(k - 1 + m - 1) % (m - 1)] if suljettu else p[maxi(k - 1, 0)]
		var b := p[(k + 1) % (m - 1)] if suljettu else p[mini(k + 1, m - 1)]
		var t := (b - a).normalized()
		var n := Vector2(t.y, -t.x)
		out.append(n if n.dot(p[k] - cen) >= 0.0 else -n)
	return out


## Suljetun kehän (x, z) x-väli kohdassa z.
static func _leveys(keha: PackedVector2Array, z: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for k in keha.size() - 1:
		var a := keha[k]
		var b := keha[k + 1]
		if (a.y - z) * (b.y - z) <= 0.0 and absf(a.y - b.y) > 1e-9:
			var x := lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return Vector2(lo, hi)


## Jalan poikkileikkauksen (x, y) kupera yläkaari kohdassa zc pohjan reunasta (xl, yt) toiseen (xr, yt), N pistettä.
static func _poikki(vs: PackedVector3Array, idx: PackedInt32Array, zc: float, dz: float, xl: float, xr: float, yt: float) -> PackedVector2Array:
	var p2 := PackedVector2Array([Vector2(xl, yt), Vector2(xr, yt)])
	for i in idx:
		if absf(vs[i].z - zc) < dz:
			p2.append(Vector2(vs[i].x, maxf(vs[i].y, yt)))
	var hull := Geometry2D.convex_hull(p2)
	hull.remove_at(hull.size() - 1)
	var m := hull.size()
	var ia := 0
	var ib := 0
	for k in m:
		if hull[k].distance_squared_to(p2[0]) < hull[ia].distance_squared_to(p2[0]):
			ia = k
		if hull[k].distance_squared_to(p2[1]) < hull[ib].distance_squared_to(p2[1]):
			ib = k
	var eteen := PackedVector2Array()
	var k2 := ia
	while true:
		eteen.append(hull[k2])
		if k2 == ib:
			break
		k2 = (k2 + 1) % m
	var taakse := PackedVector2Array()
	k2 = ia
	while true:
		taakse.append(hull[k2])
		if k2 == ib:
			break
		k2 = (k2 - 1 + m) % m
	return _tasaa(eteen if eteen.size() > taakse.size() else taakse, N)


## Kuperan kehän (x, z) osa z <= za avoimena ketjuna leikkauspisteestä toiseen kantapään ympäri.
static func _kaari(hull: PackedVector2Array, za: float) -> PackedVector2Array:
	hull.remove_at(hull.size() - 1)
	var q := PackedVector2Array()
	var m := hull.size()
	for k in m:
		var a := hull[k]
		var b := hull[(k + 1) % m]
		if a.y <= za:
			q.append(a)
		if (a.y - za) * (b.y - za) < 0.0:
			q.append(Vector2(lerpf(a.x, b.x, (za - a.y) / (b.y - a.y)), za))
	var alku := 0
	for k in q.size():  # leikkaussärmä: kaksi peräkkäistä pistettä tasolla za
		if absf(q[k].y - za) < 1e-6 and absf(q[(k + 1) % q.size()].y - za) < 1e-6:
			alku = (k + 1) % q.size()
	var out := PackedVector2Array()
	for k in q.size():
		out.append(q[(alku + k) % q.size()])
	return out


## Paksu nauha ruudukosta: sisäpinta P (rivit x pisteet), ulkopinta PAKSUUS normaalin suuntaan ja reunat umpeen.
static func _nauha(o: Rak, P: Array, Nr: Array, col: Color, lahin: Callable) -> void:
	var rivit := P.size()
	var m: int = (P[0] as PackedVector3Array).size()
	var ulko: Array = []
	var n_sisa: Array = []
	var src: Array = []
	for r in rivit:
		var u := PackedVector3Array()
		var ns := PackedVector3Array()
		var s := PackedInt32Array()
		for k in m:
			u.append(P[r][k] + Nr[r][k] * PAKSUUS)
			ns.append(-Nr[r][k])
			s.append(lahin.call(P[r][k]))
		ulko.append(u)
		n_sisa.append(ns)
		src.append(s)
	_ruudukko(o, ulko, Nr, col, src)
	_ruudukko(o, P, n_sisa, col.darkened(0.12), src)
	for r: int in [0, rivit - 1]:  # pitkät reunat
		var toinen := 1 if r == 0 else rivit - 2
		var rn := PackedVector3Array()
		for k in m:
			rn.append(((P[r][k] as Vector3) - (P[toinen][k] as Vector3)).normalized())
		_ruudukko(o, [P[r], ulko[r]], [rn, rn], col.darkened(0.06), [src[r], src[r]])
	for k: int in [0, m - 1]:  # päät
		var toinen := 1 if k == 0 else m - 2
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var rn := PackedVector3Array()
		var s := PackedInt32Array()
		for r in rivit:
			a.append(P[r][k])
			b.append(ulko[r][k])
			rn.append(((P[r][k] as Vector3) - (P[r][toinen] as Vector3)).normalized())
			s.append(src[r][k])
		_ruudukko(o, [a, b], [rn, rn], col.darkened(0.06), [s, s])


static func _ruudukko(o: Rak, P: Array, Nr: Array, col: Color, S: Array) -> void:
	var rivit := P.size()
	var m: int = (P[0] as PackedVector3Array).size()
	var base := o.v.size()
	for r in rivit:
		for k in m:
			o.v.append(P[r][k])
			o.n.append(Nr[r][k])
			o.c.append(col)
			o.l.append(S[r][k])
	for r in rivit - 1:
		for k in m - 1:
			var a := base + r * m + k
			_kolmio(o, a, a + 1, a + m)
			_kolmio(o, a + 1, a + m + 1, a + m)


## Kolmio niin päin, että etupinta (Godot: myötäpäivään) on pisteiden normaalin puolella.
static func _kolmio(o: Rak, a: int, b: int, c: int) -> void:
	var etu := (o.v[c] - o.v[a]).cross(o.v[b] - o.v[a])
	if etu.length_squared() < 1e-18:
		return
	if etu.dot(o.n[a] + o.n[b] + o.n[c]) < 0.0:
		o.i.append_array(PackedInt32Array([a, c, b]))
	else:
		o.i.append_array(PackedInt32Array([a, b, c]))
