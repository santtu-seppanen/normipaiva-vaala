extends RefCounted
## Henkselit 3D-osina (look "suspenders", väri "strap_col", docs/vaatteet.md).
##
## Esikuva: vanhat nappihenkselit (Wikimedia Commons, luokka Suspenders, pääkuva): kudottu kuminauha, metallinen säätösolki,
## jonka alla nauha on kaksinkertainen, metallilenkki ja siitä kaksi nahkakielekettä, jotka on napitettu housujen vyötärölle.
## Selässä nauhat yhtyvät nahkaisen vinoneliön alle, ja siitä lähtee yksi nauha alas lenkkiin ja kielekkeisiin.
##
## Kulku mitataan säteillä paidan, kaarrokkeen ja housujen pinnasta lepoasennossa (rungon verkon avaruus: +Y ylös, +Z eteen,
## metrit) ja vedetään kireälle: nauha on pisteiden kupera verho, joten se ei seuraa rinnan ja ristiselän kuoppia. Luupainot
## tulevat paidasta, vyötärön alla housuista.
const Lukko := preload("res://scripts/lukko.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")

const LEV := 0.034  # nauhan leveys
const PAKS := 0.0022
const IRTI := 0.0020  # nauhan alapinta kankaasta
const X_RINTA := 0.088  # nauhan keskikohta vyötäröllä ja rinnalla
const X_OLKA := 0.102  # ja olkapäällä: pääntien ulkopuolella
const X_RISTI := 0.011  # nauhojen keskikohta selän nahkapalan alla
const LENKKI := 0.050  # metallilenkki housujen yläreunasta
const SOLKI := 0.135  # säätösolki lenkistä ylös nauhaa pitkin
const NAPPI := -0.021  # nappi housujen yläreunasta
const RISTI := 0.60  # nahkapalan korkeus vyötärön (0) ja olkapään (1) välissä
const KUMI := 0.0
const NAHKA := 1.0
const METALLI := 2.0

static var _cache := {}


static func lisaa(c: Node3D, paita: MeshInstance3D, housut: MeshInstance3D, vari: Color) -> MeshInstance3D:
	if paita == null or housut == null or paita.mesh == null or housut.mesh == null:
		return null
	var avain := "%s/%s/%s" % [c.get("_mpfb_kind"), paita.name, housut.name]
	if not Lukko.on(_cache, avain):
		Lukko.aseta(_cache, avain, Teko.new(c, paita, housut).verkko())
	var mi := PentinAsu._liita(c, "Henkselit", Lukko.hae(_cache, avain))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/henkselit.gdshader")
	m.set_shader_parameter("vari", vari)
	mi.material_override = m
	return mi


class Teko:
	var pinnat: Array[TriangleMesh] = []
	var pt: Lahde
	var ht: Lahde
	var k := PentinAsu.Verkko.new()
	var y_olka := 1.4
	var zc := 0.0
	var y_vyo := 1.0  # housujen yläreuna nauhan kohdalla edessä
	var y_vyo_t := 1.0  # ja takana keskellä
	var y_risti := 1.2
	const Lahde := PentinAsu.Lahde

	func _init(c: Node3D, paita: MeshInstance3D, housut: MeshInstance3D) -> void:
		var body: MeshInstance3D = c.body_mi
		var o := body.transform.affine_inverse() * (c.skeleton as Skeleton3D).get_bone_global_rest(c.skeleton.find_bone("upperarm_l")).origin
		y_olka = o.y
		zc = o.z
		pinnat.append(paita.mesh.generate_triangle_mesh())
		for n in c.skeleton.get_children():
			if n is MeshInstance3D and String(n.name).begins_with("Kaarroke") and not n.is_queued_for_deletion():
				pinnat.append((n as MeshInstance3D).mesh.generate_triangle_mesh())
		var hm := housut.mesh.generate_triangle_mesh()
		pinnat.append(hm)
		pt = Lahde.new(paita, body)
		ht = Lahde.new(housut, body)
		pt.rajaa(AABB(Vector3(-0.17, 0.8, -0.4), Vector3(0.34, 0.9, 0.8)))
		ht.rajaa(AABB(Vector3(-0.17, 0.8, -0.4), Vector3(0.34, 0.9, 0.8)))
		y_vyo = _reuna(hm, X_RINTA, 1.0)
		y_vyo_t = _reuna(hm, 0.0, -1.0)
		y_risti = lerpf(y_vyo_t, y_olka, RISTI)

	func _reuna(hm: TriangleMesh, x: float, puoli: float) -> float:
		var y := y_olka
		while y > y_olka - 0.7:
			if not hm.intersect_ray(Vector3(x, y, zc + 0.5 * puoli), Vector3(0, 0, -puoli)).is_empty():
				return y
			y -= 0.003
		return y_olka - 0.4

	func verkko() -> ArrayMesh:
		for s: float in [1.0, -1.0]:
			_olkain(s)
			_kielekkeet(s * X_RINTA, y_vyo, 1.0)
		_selka()
		var m := ArrayMesh.new()
		k.lisaa(m, null)
		return m

	## Uloin pinta säteellä (alku kaukana ulkona).
	func _osuma(o: Vector3, d: Vector3) -> Vector3:
		var paras := INF
		for tm in pinnat:
			var h := tm.intersect_ray(o, d)
			if not h.is_empty():
				paras = minf(paras, (h.position - o).dot(d))
		return o + d * (paras if paras < 0.499 else 0.38)

	## Säteet [alku, suunta, suurin ja pienin nousu pinnasta] -> kireä kulku: pisteiden kupera verho (z, y) -tasossa, luettuna samoilla säteillä.
	func _kirea(sateet: Array) -> PackedVector3Array:
		var osat := PackedVector3Array()
		var taso := PackedVector2Array()
		for r: Array in sateet:
			var p := _osuma(r[0], r[1])
			osat.append(p)
			taso.append(Vector2(p.z, p.y))
		if taso.size() < 3:
			return osat
		var verho := Geometry2D.convex_hull(taso)
		var syv := PackedFloat32Array()  # matka säteellä: pinta ja kireä kulku
		var kir := PackedFloat32Array()
		for i in sateet.size():
			var o: Vector3 = sateet[i][0]
			var d: Vector3 = sateet[i][1]
			var a := Vector2(o.z, o.y)
			var b := a + Vector2(d.z, d.y) * 0.62
			var paras := (osat[i] - o).length()
			for e in verho.size() - 1:
				var q: Variant = Geometry2D.segment_intersects_segment(a, b, verho[e], verho[e + 1])
				if q != null:
					paras = minf(paras, a.distance_to(q))
			syv.append((osat[i] - o).length() - float(sateet[i][3] if sateet[i].size() > 3 else 0.0))
			kir.append(maxf(paras, syv[i] - float(sateet[i][2] if sateet[i].size() > 2 else 0.02)))
		for kierros in 4:  # nousun raja ei saa jättää nauhaan taitetta
			var uusi := kir.duplicate()
			for i in range(1, kir.size() - 1):
				uusi[i] = minf(kir[i - 1] * 0.25 + kir[i] * 0.5 + kir[i + 1] * 0.25, syv[i])
			kir = uusi
		for i in sateet.size():
			osat[i] = sateet[i][0] + sateet[i][1] * kir[i]
		return osat

	## Nauhan keskikohdan x selässä korkeudella y: olkapäältä suoraan nahkapalan alle.
	func _x_selka(y: float) -> float:
		return lerpf(X_RISTI, X_OLKA, clampf((y - y_risti) / (y_olka + 0.02 - y_risti), 0.0, 1.0))

	## Kolme rataa (vasen reuna, keski, oikea reuna) -> rivit [paikka, sivusuunta, normaali, vasemman ja oikean reunan painuma].
	func _rivit(radat: Array, ulos: Callable) -> Array:
		var out: Array = []
		var n: int = radat[1].size()
		for i in n:
			var p: Vector3 = radat[1][i]
			var t: Vector3 = (radat[1][mini(i + 1, n - 1)] - radat[1][maxi(i - 1, 0)]).normalized()
			var lat: Vector3 = (radat[2][i] - radat[0][i])
			lat = (lat - t * lat.dot(t)).normalized()
			var no := t.cross(lat).normalized()
			if no.dot(ulos.call(p)) < 0.0:
				no = -no
			out.append([p, lat, no, (radat[0][i] - p).dot(no), (radat[2][i] - p).dot(no), t])
		return out

	## Rivit tasavälein kulkua pitkin (n. 1 cm).
	func _tasavali(rata: Array, vali: float) -> Array:
		var keski: PackedVector3Array = rata[1]
		var matka := PackedFloat32Array([0.0])
		for i in range(1, keski.size()):
			matka.append(matka[i - 1] + keski[i].distance_to(keski[i - 1]))
		var n := maxi(int(matka[-1] / vali), 3)
		var out: Array[PackedVector3Array] = []
		for r in 3:
			var tyhja := PackedVector3Array()
			tyhja.resize(n + 1)
			out.append(tyhja)
		var s := 0
		for i in n + 1:
			var m := matka[-1] * i / n
			while s < keski.size() - 2 and matka[s + 1] < m:
				s += 1
			var f := clampf((m - matka[s]) / maxf(matka[s + 1] - matka[s], 0.00001), 0.0, 1.0)
			for r in 3:
				out[r][i] = (rata[r][s] as Vector3).lerp(rata[r][s + 1], f)
		return out

	func _painot(rivit: Array) -> Array:
		var raaka: Array = []
		for r: Array in rivit:
			var p: Vector3 = r[0]
			var raja := y_vyo if p.z > zc else y_vyo_t
			var a := _sanakirja((ht if p.y < raja - 0.004 else pt).paino(p, 5))
			raaka.append(a)
		for kierros in 3:  # viereiset rivit liikkuvat samaan tahtiin, muuten nauha venyy pätkittäin
			var uusi: Array = []
			for i in raaka.size():
				var su := {}
				for e: Array in [[maxi(i - 1, 0), 0.25], [i, 0.5], [mini(i + 1, raaka.size() - 1), 0.25]]:
					for b: int in raaka[e[0]]:
						su[b] = float(su.get(b, 0.0)) + float(raaka[e[0]][b]) * float(e[1])
				uusi.append(su)
			raaka = uusi
		var out: Array = []
		for su: Dictionary in raaka:
			out.append(Lahde._tiivis(su))
		return out

	static func _sanakirja(w: Array) -> Dictionary:
		var d := {}
		for e in range(0, w.size(), 2):
			d[int(w[e])] = float(w[e + 1])
		return d

	## Nauha riveistä: pyöristetyt reunat, paksuus ja irti pinnasta. leveys(t, matka, koko) = puolileveys.
	func _nauha(rivit: Array, painot: Array, irti: float, paks: float, osa: float, leveys: Callable) -> void:
		const U := [-1.0, -1.0, -0.88, -0.45, 0.0, 0.45, 0.88, 1.0, 1.0, 0.0, -1.0]  # päällys, sivut ja alapinta
		const H := [-0.4, 0.62, 1.0, 1.0, 1.0, 1.0, 1.0, 0.62, -0.4, -0.4, -0.4]
		var matka := PackedFloat32Array([0.0])
		for i in range(1, rivit.size()):
			matka.append(matka[i - 1] + (rivit[i][0] as Vector3).distance_to(rivit[i - 1][0]))
		var alku := k.v.size()
		for i in rivit.size():
			var r: Array = rivit[i]
			var w: float = leveys.call(matka[i], matka[-1])
			for j in U.size():
				var u: float = U[j]
				# Reunojen painuma (r[3], r[4]) on mitattu täydeltä puolileveydeltä.
				var pain := (float(r[3]) if u < 0.0 else float(r[4])) * pow(absf(u) * w / (LEV * 0.5), 2.0)
				var p: Vector3 = r[0] + r[1] * (u * w) + r[2] * (irti + paks * float(H[j]) + clampf(pain, -0.006, 0.006))
				k.piste(p, painot[i], osa, Vector2(u * w, matka[i]), 0 if j < 9 else 1, w)
		var m := U.size()
		var oik: bool = (rivit[0][1] as Vector3).cross(rivit[0][5]).dot(rivit[0][2]) > 0.0
		for i in rivit.size() - 1:
			for j in m - 1:
				var a := alku + i * m + j
				if oik:
					k.nelio(a, a + 1, a + m + 1, a + m)
				else:
					k.nelio(a + 1, a, a + m, a + m + 1)

	## Laatikko rivin kannassa: keski (sivulle, pitkin, ulos) ja puolikkaat.
	func _palkki(r: Array, w: Array, keski: Vector3, puoli: Vector3, osa := METALLI) -> void:
		var o: Vector3 = r[0] + r[1] * keski.x + r[5] * keski.y + r[2] * keski.z
		var ax: Array[Vector3] = [r[1] * puoli.x, r[5] * puoli.y, r[2] * puoli.z]
		var kat := 1.0 if ax[0].cross(ax[1]).dot(ax[2]) > 0.0 else -1.0
		for f in 6:
			var n := ax[f / 2] * (1.0 if f % 2 == 0 else -1.0)
			var a := ax[(f / 2 + 1) % 3] * (1.0 if f % 2 == 0 else -1.0) * kat
			var b := ax[(f / 2 + 2) % 3]
			var i := k.v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				k.piste(o + n + a * q.x + b * q.y, w, osa, Vector2.ZERO, 100 + f)
			k.nelio(i, i + 1, i + 2, i + 3)

	## Metallikehys: ulkomitat lev x kork, tangon paksuus, välitanko.
	func _kehys(r: Array, w: Array, lev: float, kork: float, tanko: float, irti: float, vali: bool) -> void:
		var h := tanko * 0.5
		for s: float in [-1.0, 1.0]:
			_palkki(r, w, Vector3(0, s * (kork * 0.5 - h), irti), Vector3(lev * 0.5, h, h))
			_palkki(r, w, Vector3(s * (lev * 0.5 - h), 0, irti), Vector3(h, kork * 0.5 - tanko, h))
		if vali:
			_palkki(r, w, Vector3(0, 0, irti + 0.0004), Vector3(lev * 0.5 - tanko, h * 0.9, h))

	func _nappi(r: Array, w: Array, matka: Vector2, irti: float) -> void:
		const N := 16
		var o: Vector3 = r[0] + r[1] * matka.x + r[5] * matka.y + r[2] * irti
		var kat := 1.0 if (r[1] as Vector3).cross(r[5]).dot(r[2]) > 0.0 else -1.0
		var renkaat := [[0.0062, 0.0], [0.0066, 0.0012], [0.0061, 0.0022], [0.0046, 0.0020], [0.0038, 0.0013], [0.0, 0.0015]]
		var alku := k.v.size()
		for e in renkaat.size():
			for q in N:
				var a := TAU * q / N * kat
				k.piste(o + (r[1] * cos(a) + r[5] * sin(a)) * float(renkaat[e][0]) + r[2] * float(renkaat[e][1]), w, METALLI, Vector2.ZERO, 200)
		for e in renkaat.size() - 1:
			for q in N:
				var a := alku + e * N + q
				var b := alku + e * N + (q + 1) % N
				k.nelio(a, b, b + N, a + N)

	## Nauha edestä lenkistä olkapään yli selän nahkapalan alle, solki ja sen alla kaksinkertainen nauha.
	func _olkain(s: float) -> void:
		var y0 := y_vyo + LENKKI + 0.003
		var yc := y_olka - 0.10
		var radat: Array = []
		for dx: float in [-LEV * 0.5, 0.0, LEV * 0.5]:
			var sateet: Array = []
			for i in 18:
				sateet.append([Vector3(s * lerpf(X_RINTA, X_OLKA, smoothstep(0.35, 1.0, i / 18.0)) + dx, lerpf(y0, yc, i / 18.0), zc + 0.5), Vector3(0, 0, -1)])
			for i in 33:
				var a := PI * i / 32.0
				var d := Vector3(0, sin(a), cos(a))
				var x := X_OLKA if a < PI * 0.5 else _x_selka(yc + sin(a) * 0.14)
				sateet.append([Vector3(s * x + dx, yc, zc) + d * 0.5, -d, lerpf(0.02, 0.006, pow(sin(a), 3.0)), 0.003 * pow(sin(a), 3.0)])  # olkapäällä pintaa vasten
			for i in range(1, 15):
				var y := lerpf(yc, y_risti - 0.012, i / 14.0)
				sateet.append([Vector3(s * _x_selka(y) + dx, y, zc - 0.5), Vector3(0, 0, 1)])
			radat.append(_kirea(sateet))
		var keski := Vector3(0, y_olka - 0.12, zc)
		var rivit := _rivit(_tasavali(radat, 0.011), func(p: Vector3) -> Vector3: return Vector3(0, p.y - keski.y if p.y > keski.y else 0.0, p.z - keski.z))
		var painot := _painot(rivit)
		var irti := IRTI + (0.0009 if s > 0.0 else 0.0)  # selässä nauhat menevät päällekkäin
		_nauha(rivit, painot, irti, PAKS, KUMI, func(_m: float, _l: float) -> float: return LEV * 0.5)
		# Soljen rivi matkan mukaan; sen alla nauha on taitettu kaksin kerroin.
		var j := 0
		var m := 0.0
		while m < SOLKI and j < rivit.size() - 2:
			m += (rivit[j + 1][0] as Vector3).distance_to(rivit[j][0])
			j += 1
		_nauha(rivit.slice(0, j + 1), painot.slice(0, j + 1), irti + PAKS, PAKS * 0.9, KUMI, func(_m: float, _l: float) -> float: return LEV * 0.5 - 0.0006)
		_kehys(rivit[j], painot[j], LEV + 0.010, 0.021, 0.0032, irti + PAKS * 1.7, true)

	## Metallilenkki ja kaksi nahkakielekettä nappeineen. x0 = keskikohta, y_v = housujen yläreuna, puoli = 1 edessä, -1 takana.
	func _kielekkeet(x0: float, y_v: float, puoli: float) -> void:
		var rata := func(x_fn: Callable, y_a: float, y_b: float, n: int, lev: float) -> Array:
			var radat: Array = []
			for dx: float in [-lev, 0.0, lev]:
				var sateet: Array = []
				for i in n + 1:
					var t := float(i) / n
					sateet.append([Vector3(x_fn.call(t) + dx, lerpf(y_a, y_b, t), zc + 0.5 * puoli), Vector3(0, 0, -puoli)])
				radat.append(_kirea(sateet))
			return radat
		var ulos := func(_p: Vector3) -> Vector3: return Vector3(0, 0, puoli)
		var y_l := y_v + LENKKI
		# Lenkki: nauhan ja nahan välissä.
		var rl := _rivit(rata.call(func(_t: float) -> float: return x0, y_l - 0.012, y_l + 0.012, 2, LEV * 0.5), ulos)
		var pl := _painot(rl)
		_kehys(rl[1], pl[1], LEV + 0.007, 0.013, 0.0030, 0.0042, false)
		# Kielekkeet haarautuvat lenkistä: yläpäässä sama nahka, alapäässä 5 cm erillään.
		for h: float in [1.0, -1.0]:
			var rk := _rivit(_tasavali(rata.call(func(t: float) -> float: return x0 + h * lerpf(0.0045, 0.0265, pow(t, 0.8)), y_l + 0.002, y_v + NAPPI - 0.011, 9, 0.0075), 0.005), ulos)
			var pk := _painot(rk)
			_nauha(rk, pk, IRTI + (0.0006 if h > 0.0 else 0.0), 0.0026, NAHKA, func(m: float, l: float) -> float:
				var loppu := l - m  # pyöreä pää
				return 0.0082 * (1.0 if loppu > 0.0082 else sqrt(maxf(1.0 - pow(1.0 - loppu / 0.0082, 2.0), 0.0))))
			var i := maxi(rk.size() - 3, 0)
			_nappi(rk[i], pk[i], Vector2.ZERO, IRTI + 0.0030)
		# Nahan taite lenkin alla.
		var rt := _rivit(rata.call(func(_t: float) -> float: return x0, y_l + 0.003, y_l - 0.020, 4, LEV * 0.5), ulos)
		_nauha(rt, _painot(rt), IRTI + 0.0026, 0.0022, NAHKA, func(m: float, l: float) -> float: return lerpf(0.0148, 0.0105, m / l))

	## Selän nahkapala ja yksi nauha siitä alas.
	func _selka() -> void:
		var ulos := func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1)
		var tee := func(y_a: float, y_b: float, n: int) -> Array:
			var radat: Array = []
			for dx: float in [-LEV * 0.5, 0.0, LEV * 0.5]:
				var sateet: Array = []
				for i in n + 1:
					sateet.append([Vector3(dx, lerpf(y_a, y_b, float(i) / n), zc - 0.5), Vector3(0, 0, 1)])
				radat.append(_kirea(sateet))
			# Selkäranka on uralla: nauha kulkee uran yli.
			for i in n + 1:
				radat[1][i] = Vector3(0, radat[1][i].y, minf(radat[1][i].z, (radat[0][i].z + radat[2][i].z) * 0.5))
			return radat
		var rs := _rivit(_tasavali(tee.call(y_risti - 0.02, y_vyo_t + LENKKI + 0.003, 14), 0.011), ulos)
		_nauha(rs, _painot(rs), IRTI, PAKS, KUMI, func(_m: float, _l: float) -> float: return LEV * 0.5)
		_kielekkeet(0.0, y_vyo_t, -1.0)
		var rp := _rivit(_tasavali(tee.call(y_risti + 0.058, y_risti - 0.052, 12), 0.005), ulos)
		_nauha(rp, _painot(rp), IRTI + PAKS + 0.0012, 0.0026, NAHKA, func(m: float, l: float) -> float:
			var t := m / l  # vinoneliö: levein kohta ylempänä, päät pyöristetyt
			var w := lerpf(0.015, 0.029, smoothstep(0.0, 0.42, t)) if t < 0.42 else lerpf(0.029, 0.015, (t - 0.42) / 0.58)
			return w * minf(1.0, sqrt(minf(m, l - m) / 0.006 + 0.02)))
