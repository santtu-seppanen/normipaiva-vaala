extends RefCounted
## Niittivyö, niittirannekkeet ja kaulapanta MPFB-hahmolle (look "niitit": true; Katja, looks.gd).
##
## Esikuva: 80- ja 90-luvun hevarin nahkavyö ja -rannekkeet: musta nahkahihna, jossa hopeanväriset pyramidiniitit riveissä,
## vyössä kehikkosolki edessä; kaulassa kapea nahkapanta, jossa rivi pieniä niittejä.
## Rakenne: panta = rengas vartalon (vyössä myös housujen) poikkileikkauksen kuperan verhon ympäri lepoasennossa. Taso on
## kohtisuorassa pannan akseliin (vyö: pystyakseli, ranneke: kyynärvarren luu, kaulapanta: kaulan luu). Pannan reunoilla
## on omat leikkeet, joten panta seuraa kapenevaa raajaa. Nahka on VARA + PAKSUUS irti pinnasta ja niitit pyramideina sen
## päällä. Jokainen piste saa lähimmän rungon pisteen luupainot (sama Skin kuin rungolla), joten panta taipuu mukana.
## Pinnat: 0 = nahka, 1 = metalli (niitit, solki).
const AVAIN := "niitit_v1"  # välimuisti rungon verkon metassa
const N := 48  # pisteitä pannan kehällä
const VARA := 0.0015  # m: nahan alapinta ihosta tai housuista
const PAKSUUS := 0.003  # m: nahan paksuus
const NAHKA := Color(0.035, 0.032, 0.03)
const METALLI := Color(0.8, 0.81, 0.84)


class Rak:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var l := PackedInt32Array()  # lähdepiste rungon verkossa (luupainot)


## Asusteet hahmolle. housut = näkyvät housut (vyö niiden päälle) tai null (vyö jää pois).
static func liita(c: Node3D, housut: MeshInstance3D) -> MeshInstance3D:
	var body: MeshInstance3D = c.body_mi
	if body == null or body.mesh == null:
		return null
	var avain := AVAIN + ("_h" if housut != null else "")
	var mesh: ArrayMesh = body.mesh.get_meta(avain) if body.mesh.has_meta(avain) else null
	if mesh == null:
		mesh = _rakenna(c, body, housut)
		if mesh == null:
			return null
		body.mesh.set_meta(avain, mesh)
	var mi := MeshInstance3D.new()
	mi.name = "Niitit"
	mi.mesh = mesh
	mi.skin = body.skin
	mi.transform = body.transform
	c.skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(c.skeleton)
	return mi


static func _materiaali(metalli: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = 0.85 if metalli else 0.0
	m.roughness = 0.28 if metalli else 0.42
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _rakenna(c: Node3D, body: MeshInstance3D, housut: MeshInstance3D) -> ArrayMesh:
	var sk: Skeleton3D = c.skeleton
	var a: Array = body.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if vs.is_empty() or bi.is_empty():
		return null
	var per := bi.size() / vs.size()
	var to_mesh := body.transform.affine_inverse()
	var luu := func(nm: String) -> Vector3: return to_mesh * sk.get_bone_global_rest(sk.find_bone(nm)).origin
	for nm: String in ["lowerarm_l", "hand_l", "lowerarm_r", "hand_r", "neck_01", "Head", "pelvis"]:
		if sk.find_bone(nm) < 0:
			return null
	var nahka := Rak.new()
	var metalli := Rak.new()
	# Vyö: housujen vyötärön päällä. Housujen pisteet tulevat mukaan verhoon (lähdeindeksi -1: painot lähimmästä rungon pisteestä).
	if housut != null and housut.mesh != null:
		var hv: PackedVector3Array = housut.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var siirto := to_mesh * housut.transform
		var lisa := PackedVector3Array()
		var yla := -INF
		for q in hv:
			var p := siirto * q
			lisa.append(p)
			yla = maxf(yla, p.y)
		var lev := 0.036
		_panta(nahka, metalli, vs, lisa, Vector3(0.0, yla - lev * 0.5 - 0.006, 0.0), Vector3.UP, lev, 0.35, 2, 0.0125, 0.0095, 0.0045, true)
	# Rannekkeet: kyynärvarren luun suuntaan, ranteen yläpuolelle.
	for lr: String in ["_l", "_r"]:
		var ka: Vector3 = luu.call("lowerarm" + lr)
		var ra: Vector3 = luu.call("hand" + lr)
		var aks := (ra - ka).normalized()
		_panta(nahka, metalli, vs, PackedVector3Array(), ra - aks * 0.036, aks, 0.044, 0.065, 2, 0.0125, 0.0085, 0.0045, false)
	# Kaulapanta: kaulan puolivälissä, yksi rivi pieniä niittejä.
	var ka2: Vector3 = luu.call("neck_01")
	var pa: Vector3 = luu.call("Head")
	_panta(nahka, metalli, vs, PackedVector3Array(), ka2.lerp(pa, 0.5), (pa - ka2).normalized(), 0.014, 0.1, 1, 0.011, 0.006, 0.003, false)
	if nahka.v.is_empty():
		return null
	var m := ArrayMesh.new()
	for o: Rak in [nahka, metalli]:
		if o.v.is_empty():
			continue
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
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, _materiaali(o == metalli))
	return m


## Yksi panta. vs = rungon pisteet (painojen lähde), lisa = muut verhoon kuuluvat pisteet (housut). keski ja aks = pannan
## keskipiste ja akseli, lev = leveys akselin suunnassa, rmax = pisteet tätä kauempana akselista jätetään pois (muut
## raajat). Niitit: rivit x (kehä / jako) pyramidia, kanta koko ja korkeus kork. solki = vyön kehikkosolki edessä (+Z).
static func _panta(nahka: Rak, metalli: Rak, vs: PackedVector3Array, lisa: PackedVector3Array, keski: Vector3, aks: Vector3, lev: float,
		rmax: float, rivit: int, jako: float, koko: float, kork: float, solki: bool) -> void:
	var etu := Vector3(0.0, 0.0, 1.0) if absf(aks.z) < 0.9 else Vector3(0.0, 1.0, 0.0)
	var e1 := (etu - aks * etu.dot(aks)).normalized()  # kulma 0 = eteen
	var e2 := aks.cross(e1).normalized()
	var siivu := maxf(lev * 0.35, 0.007)
	# Leikkeet: ala, keski, ylä. Jokaisesta kupera verho tasossa (e1, e2).
	var hs := [-lev * 0.5, 0.0, lev * 0.5]
	var pisteet: Array = [[], [], []]  # tavalliset taulukot: Packed-taulukko taulukon sisällä kopioituisi lisättäessä
	var lahteet := PackedInt32Array()  # rungon pisteet pannan kohdalla (painojen haku)
	for k in vs.size() + lisa.size():
		var p: Vector3 = vs[k] if k < vs.size() else lisa[k - vs.size()]
		var d := p - keski
		var h := d.dot(aks)
		if absf(h) > lev * 0.5 + siivu:
			continue
		var q := Vector2(d.dot(e1), d.dot(e2))
		if q.length() > rmax:
			continue
		if k < vs.size():
			lahteet.append(k)
		for r in 3:
			if absf(h - float(hs[r])) <= siivu:
				(pisteet[r] as Array).append(q)
	if (pisteet[1] as Array).size() < 8 or lahteet.is_empty():
		return
	var hull1 := Geometry2D.convex_hull(PackedVector2Array(pisteet[1] as Array))
	var cen := Vector2.ZERO
	for q in hull1:
		cen += q
	cen /= hull1.size()
	var sade: Array = []  # leike -> PackedFloat32Array säde suunnittain
	for r in 3:
		var hull := Geometry2D.convex_hull(PackedVector2Array(pisteet[r] as Array)) if (pisteet[r] as Array).size() >= 8 else hull1
		var rs := PackedFloat32Array()
		for k in N:
			var kulma := TAU * k / N
			rs.append(_sade(hull, cen, Vector2(cos(kulma), sin(kulma))))
		sade.append(rs)
	var lahin := func(p: Vector3) -> int:
		var best := lahteet[0]
		var bd := INF
		for k in lahteet:
			var dd := p.distance_squared_to(vs[k])
			if dd < bd:
				bd = dd
				best = k
		return best
	var paikka := func(r: float, kulma_i: float, h: float, ulos: float) -> Array:
		# r = leikkeen indeksi liukulukuna (0..2), kulma_i = kehän indeksi liukulukuna
		var k0 := posmod(floori(kulma_i), N)
		var k1 := (k0 + 1) % N
		var ft := kulma_i - floorf(kulma_i)
		var r0 := clampi(floori(r), 0, 1)
		var fr := clampf(r - r0, 0.0, 1.0)
		var s0 := lerpf((sade[r0] as PackedFloat32Array)[k0], (sade[r0] as PackedFloat32Array)[k1], ft)
		var s1 := lerpf((sade[r0 + 1] as PackedFloat32Array)[k0], (sade[r0 + 1] as PackedFloat32Array)[k1], ft)
		var kulma := TAU * kulma_i / N
		var suunta := e1 * cos(kulma) + e2 * sin(kulma)
		var p := keski + e1 * cen.x + e2 * cen.y + aks * h + suunta * (lerpf(s0, s1, fr) + ulos)
		return [p, suunta]
	# Nahka: reunat (sisä -> ulko) ja ulkopinta kolmella rivillä.
	var ulko := VARA + PAKSUUS
	var rivi := func(r: float, h: float, ulos: float, nrm_aks: float) -> void:
		for k in N + 1:
			var o: Array = paikka.call(r, float(k % N), h, ulos)
			nahka.v.append(o[0])
			nahka.n.append(aks * nrm_aks if nrm_aks != 0.0 else (o[1] as Vector3))
			nahka.c.append(NAHKA)
			nahka.l.append(lahin.call(o[0]))
	var alku := nahka.v.size()
	rivi.call(0.0, -lev * 0.5, VARA * 0.3, -1.0)
	rivi.call(0.0, -lev * 0.5, ulko, -1.0)
	rivi.call(0.0, -lev * 0.5, ulko, 0.0)
	rivi.call(1.0, 0.0, ulko, 0.0)
	rivi.call(2.0, lev * 0.5, ulko, 0.0)
	rivi.call(2.0, lev * 0.5, ulko, 1.0)
	rivi.call(2.0, lev * 0.5, VARA * 0.3, 1.0)
	for jakso: Array in [[0, 1], [2, 3], [3, 4], [5, 6]]:
		var ra: int = alku + int(jakso[0]) * (N + 1)
		var rb: int = alku + int(jakso[1]) * (N + 1)
		for k in N:
			_kolmio(nahka, ra + k, rb + k, ra + k + 1)
			_kolmio(nahka, ra + k + 1, rb + k, rb + k + 1)
	# Niitit: pyramidit riveissä, vuororivein limittäin. Soljen kohta jää tyhjäksi.
	var keha := 0.0
	for k in N:
		keha += ((paikka.call(1.0, float(k), 0.0, ulko)[0] as Vector3) - (paikka.call(1.0, float(k + 1), 0.0, ulko)[0] as Vector3)).length()
	var maara := maxi(6, roundi(keha / jako))
	var solki_k := 0.034 / maxf(keha, 0.01) * N  # soljen puolileveys kehän indekseinä
	for j in rivit:
		var h := lev * ((j + 0.5) / rivit - 0.5)
		var r := 1.0 + 2.0 * h / lev
		for k in maara:
			var ki := float(N) * (k + 0.5 * (j % 2)) / maara
			if solki and (ki < solki_k or ki > N - solki_k):
				continue
			var o: Array = paikka.call(r, ki, h, ulko)
			var o2: Array = paikka.call(r, ki + 0.25, h, ulko)
			var ulos: Vector3 = o[1]
			var tang := ((o2[0] as Vector3) - (o[0] as Vector3))
			tang = (tang - ulos * tang.dot(ulos)).normalized()
			var pysty := ulos.cross(tang).normalized()
			_pyramidi(metalli, o[0], tang * koko * 0.5, pysty * koko * 0.5, ulos * kork, lahin.call(o[0]))
	if solki:
		var o: Array = paikka.call(1.0, 0.0, 0.0, ulko + 0.0015)
		var ulos: Vector3 = o[1]
		var tang := aks.cross(ulos).normalized()
		var src: int = lahin.call(o[0])
		var lw := 0.026  # kehikon puolileveys
		var lh := lev * 0.5 + 0.006
		var t := 0.0025  # tangon puolipaksuus
		var c0: Vector3 = o[0]
		for sx: float in [-1.0, 1.0]:
			_laatikko(metalli, c0 + tang * lw * sx, tang * t, aks * (lh + t), ulos * t, src)
			_laatikko(metalli, c0 + aks * lh * sx, tang * lw, aks * t, ulos * t, src)
		_laatikko(metalli, c0 + tang * lw * 0.45 + ulos * t, tang * lw * 0.6, aks * 0.0016, ulos * 0.0016, src)  # piikki


## Säde keskipisteestä cen suuntaan d kuperan monikulmion reunaan.
static func _sade(hull: PackedVector2Array, cen: Vector2, d: Vector2) -> float:
	var best := 0.0
	var n := hull.size()
	for k in n:
		var a := hull[k] - cen
		var b := hull[(k + 1) % n] - cen
		var e := b - a
		var det := d.x * (-e.y) - d.y * (-e.x)
		if absf(det) < 1e-12:
			continue
		var t := (a.x * (-e.y) - a.y * (-e.x)) / det
		var s := (d.x * a.y - d.y * a.x) / det
		if t > 0.0 and s >= -1e-6 and s <= 1.0 + 1e-6:
			best = maxf(best, t)
	return best


## Pyramidiniitti: neliökanta (puolisivut ex, ey) ja kärki kannan keskeltä suuntaan ez. Tasavarjostus: joka sivulla omat pisteet.
static func _pyramidi(o: Rak, c: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, src: int) -> void:
	var k := [c - ex - ey, c + ex - ey, c + ex + ey, c - ex + ey]
	var huippu := c + ez
	for j in 4:
		var a: Vector3 = k[j]
		var b: Vector3 = k[(j + 1) % 4]
		var nrm := (b - a).cross(huippu - a).normalized()
		if nrm.dot((a + b) * 0.5 - c + ez * 0.5) < 0.0:
			nrm = -nrm
		var base := o.v.size()
		for p: Vector3 in [a, b, huippu]:
			o.v.append(p)
			o.n.append(nrm)
			o.c.append(METALLI)
			o.l.append(src)
		_kolmio(o, base, base + 1, base + 2)


## Suorakulmainen särmiö (puoliakselit ex, ey, ez), tasavarjostus.
static func _laatikko(o: Rak, c: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, src: int) -> void:
	for sivu: Array in [[ex, ey, ez], [-ex, ey, ez], [ey, ez, ex], [-ey, ez, ex], [ez, ex, ey], [-ez, ex, ey]]:
		var nn: Vector3 = sivu[0]
		var u: Vector3 = sivu[1]
		var w: Vector3 = sivu[2]
		var base := o.v.size()
		for p: Vector3 in [c + nn - u - w, c + nn + u - w, c + nn + u + w, c + nn - u + w]:
			o.v.append(p)
			o.n.append(nn.normalized())
			o.c.append(METALLI)
			o.l.append(src)
		_kolmio(o, base, base + 1, base + 2)
		_kolmio(o, base, base + 2, base + 3)


## Kolmio niin päin, että etupinta (Godot: myötäpäivään) on pisteiden normaalin puolella.
static func _kolmio(o: Rak, a: int, b: int, c: int) -> void:
	var etu := (o.v[c] - o.v[a]).cross(o.v[b] - o.v[a])
	if etu.length_squared() < 1e-18:
		return
	if etu.dot(o.n[a] + o.n[b] + o.n[c]) < 0.0:
		o.i.append_array(PackedInt32Array([a, c, b]))
	else:
		o.i.append_array(PackedInt32Array([a, b, c]))
