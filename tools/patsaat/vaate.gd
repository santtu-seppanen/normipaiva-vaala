extends RefCounted
## Patsaan vaatteet laskettuina vartalon ympärille (tools/patsaat/veista.gd): verho() leikkaa asennossaan olevan vartalon
## pisteet akselia vastaan kohtisuoriin renkaisiin ja kiertää niiden ympärille kankaan annetulla välyksellä, joten hiha, takki ja
## housut seuraavat asentoa eivätkä mene vartalon sisään. Yksityiskohdat (nauha, laatta, nappi) asetetaan kankaan pintaan
## kulman ja kohdan mukaan. Kulma asteina: 0 = edessä, + = hahmon vasemmalle.

const Muoto := preload("res://scripts/muoto.gd")


## Kankaan pinta: renkaat[i] on kehä kohdassa s[i] (korkeus tai osuus akselista).
class Verho:
	var renkaat: Array = []
	var s := PackedFloat32Array()
	var n := 0
	var avoin := false  # kaari ei kierry umpeen (viitta)
	var a0 := 0.0
	var a1 := 360.0

	func _i(k: float) -> Array:
		var i := 0
		while i < s.size() - 2 and (s[i + 1] - k) * signf(s[-1] - s[0]) < 0.0:
			i += 1
		return [i, clampf((k - s[i]) / (s[i + 1] - s[i]), 0.0, 1.0)]

	func piste(aste: float, k: float) -> Vector3:
		var q := _i(k)
		var u: float
		if avoin:
			u = clampf((aste - a0) / (a1 - a0), 0.0, 1.0) * (n - 1)
		else:
			u = fposmod(aste, 360.0) / 360.0 * n
		var j := int(u)
		var f := u - j
		var j1 := mini(j + 1, n - 1) if avoin else (j + 1) % n
		j = mini(j, n - 1)
		var a: PackedVector3Array = renkaat[q[0]]
		var b: PackedVector3Array = renkaat[q[0] + 1]
		return a[j].lerp(a[j1], f).lerp(b[j].lerp(b[j1], f), q[1])

	func normaali(aste: float, k: float) -> Vector3:
		var dk := absf(s[-1] - s[0]) * 0.012
		var u := piste(aste + 3.0, k) - piste(aste - 3.0, k)
		var v := piste(aste, k + dk) - piste(aste, k - dk)
		var nn := u.cross(v).normalized()
		var kesk := Vector3.ZERO
		for p in (renkaat[_i(k)[0]] as PackedVector3Array):
			kesk += p
		kesk /= n
		return nn if nn.dot(piste(aste, k) - kesk) >= 0.0 else -nn


## Renkaat pisteiden pts ympärille. akseli = [Vector3, ...] (renkaiden keskipisteet), s = kunkin renkaan kohta, etu = suunta kulmaan 0.
## o: seg (36), viipale (0,02 m puolipaksuus), vali = luku tai Callable(aste, s) -> m, kupera 0..1 (1 = kangas pingottuu kuopan
## yli), sade = Callable(aste, s, laskettu) -> m (lopullinen säde), tangentti (vakio, esim. UP: vaakarenkaat).
static func verho(pts: PackedVector3Array, akseli: Array, s: Array, etu: Vector3, o := {}) -> Verho:
	var v := Verho.new()
	v.n = int(o.get("seg", 36))
	v.s = PackedFloat32Array(s)
	var viipale: float = o.get("viipale", 0.02)
	var kup: float = o.get("kupera", 0.6)
	var edel := PackedFloat32Array()
	var raa := []  # säteet ennen välystä
	var suunnat := []
	for i in akseli.size():
		var c: Vector3 = akseli[i]
		var t: Vector3 = o.get("tangentti", Vector3.ZERO)
		if t == Vector3.ZERO:
			t = ((akseli[mini(i + 1, akseli.size() - 1)] as Vector3) - (akseli[maxi(i - 1, 0)] as Vector3)).normalized()
		var f := (etu - t * etu.dot(t)).normalized()
		var l := f.cross(Vector3.UP) if absf(t.y) > 0.99 else f.cross(t if t.y > 0.0 else -t)
		l = (-l).normalized()  # hahmon vasen, kun katse on -Z ja akseli ylös
		var r := PackedFloat32Array()
		r.resize(v.n)
		r.fill(-1.0)
		var taso := PackedVector2Array()
		for p in pts:
			var d := p - c
			if absf(d.dot(t)) > viipale:
				continue
			var q := Vector2(d.dot(f), d.dot(l))
			if q.length() > float(o.get("max_r", 9.0)):
				continue  # taipeen toinen puoli (kyynärvarren taso leikkaa olkavarren) ei kuulu renkaaseen
			taso.append(q)
			var j := int(roundf(fposmod(q.angle(), TAU) / TAU * v.n)) % v.n
			r[j] = maxf(r[j], q.length())
		if taso.size() < 4:
			if edel.is_empty():
				edel.resize(v.n)
				edel.fill(float(o.get("oletus", 0.05)))  # ensimmäinen rengas on vartalon sisällä
			r = edel.duplicate()
		else:
			_tayta(r)
			var h := Geometry2D.convex_hull(taso)
			for j in v.n:
				var a := TAU * j / v.n
				r[j] = lerpf(r[j], maxf(_sade(h, Vector2(cos(a), sin(a))), r[j] * 0.7), kup)
			r = _silota(r, int(o.get("silota", 2)))
		edel = r
		raa.append(r)
		suunnat.append([f, l])
	raa = _pitkin(raa, int(o.get("pitkin", 4)))
	for i in akseli.size():
		var c: Vector3 = akseli[i]
		var f: Vector3 = suunnat[i][0]
		var l: Vector3 = suunnat[i][1]
		var r: PackedFloat32Array = raa[i]
		var ren := PackedVector3Array()
		for j in v.n:
			var aste := 360.0 * j / v.n
			if aste > 180.0:
				aste -= 360.0
			var va: Variant = o.get("vali", 0.01)
			var sa: float = r[j] + ((va as Callable).call(aste, v.s[i]) if va is Callable else float(va))
			if o.has("sade"):
				sa = (o.sade as Callable).call(aste, v.s[i], sa)
			var a := TAU * j / v.n
			ren.append(c + (f * cos(a) + l * sin(a)) * sa)
		v.renkaat.append(ren)
	return v


## Säteiden tasoitus akselin suunnassa: pelihahmon omien vaatteiden helmat eivät jää portaiksi. Ensin levitetään suurin säde
## naapureihin, jotta tasoitettu pinta ei painu vartalon sisään.
static func _pitkin(raa: Array, kertaa: int) -> Array:
	if kertaa <= 0 or raa.size() < 4:
		return raa
	var n: int = (raa[0] as PackedFloat32Array).size()
	var k := raa.size()
	var u := []
	for i in k:
		var r := (raa[i] as PackedFloat32Array).duplicate()
		for d: int in [-1, 1]:
			var q: PackedFloat32Array = raa[clampi(i + d, 0, k - 1)]
			for j in n:
				r[j] = maxf(r[j], q[j])
		u.append(r)
	for x in kertaa:
		var e := []
		for i in k:
			var a: PackedFloat32Array = u[maxi(i - 1, 0)]
			var b: PackedFloat32Array = u[i]
			var c: PackedFloat32Array = u[mini(i + 1, k - 1)]
			var r := PackedFloat32Array()
			r.resize(n)
			for j in n:
				r[j] = b[j] * 0.5 + (a[j] + c[j]) * 0.25
			e.append(r)
		u = e
	return u


static func _tayta(r: PackedFloat32Array) -> void:
	var n := r.size()
	var alku := r.duplicate()
	for j in n:
		if alku[j] >= 0.0:
			continue
		var a := 1
		while alku[(j - a + n) % n] < 0.0:
			a += 1
		var b := 1
		while alku[(j + b) % n] < 0.0:
			b += 1
		r[j] = lerpf(alku[(j - a + n) % n], alku[(j + b) % n], float(a) / (a + b))


static func _silota(r: PackedFloat32Array, kertaa: int) -> PackedFloat32Array:
	var n := r.size()
	for k in kertaa:
		var o := r.duplicate()
		for j in n:
			o[j] = r[j] * 0.5 + (r[(j + 1) % n] + r[(j - 1 + n) % n]) * 0.25
		r = o
	return r


static func _sade(h: PackedVector2Array, d: Vector2) -> float:
	var pisin := 0.0
	for i in h.size() - 1:
		var x: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, d * 3.0, h[i], h[i + 1])
		if x != null:
			pisin = maxf(pisin, (x as Vector2).length())
	return pisin


## Raajan akseli kolmen nivelen kautta: taive pyöristetään, ja jokaisella renkaalla on kohta 0..1 (nivel puolivälissä 0,5).
static func raaja(a: Vector3, b: Vector3, c: Vector3, k := 22, pyor := 0.22) -> Array:
	var ak := []
	var s := []
	for i in k + 1:
		var t := float(i) / k
		var p: Vector3
		if t < 0.5 - pyor / 2.0 or t > 0.5 + pyor / 2.0:
			p = a.lerp(b, t * 2.0) if t < 0.5 else b.lerp(c, t * 2.0 - 1.0)
		else:
			var u := (t - 0.5 + pyor / 2.0) / pyor
			var p0 := a.lerp(b, 1.0 - pyor)
			var p2 := b.lerp(c, pyor)
			p = p0.lerp(b, u).lerp(b.lerp(p2, u), u)
		ak.append(p)
		s.append(t)
	return [ak, s]


## Kangas verkoksi: ulkopinta ja paksuuden verran sisempi pinta reunoissa (suu näkyy umpinaisena kankaana).
static func kangas(m: Muoto, v: Verho, mat: Material, suu_alku := 0.0, suu_loppu := 0.0) -> void:
	var g := []
	if suu_alku > 0.0:
		g.append_array(_suu(v, 0, suu_alku))
	g.append_array(v.renkaat)
	if suu_loppu > 0.0:
		var t := _suu(v, v.renkaat.size() - 1, suu_loppu)
		t.reverse()
		g.append_array(t)
	m.hila(g, mat, false, 50.0)


static func _suu(v: Verho, i: int, pak: float) -> Array:
	var r: PackedVector3Array = v.renkaat[i]
	var toinen: PackedVector3Array = v.renkaat[1 if i == 0 else i - 1]
	var c := Muoto._keski(r)
	var sis := Muoto._keski(toinen) - c
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for p in r:
		var q := p - (p - c).normalized() * pak
		a.append(q)
		b.append(q + sis.normalized() * 0.06)
	return [b, a]


## Viitta tai muu avoin kangas verhon v pinnalta: reunat = Callable(s) -> Vector2(alkukulma, loppukulma), s-arvot ks, poimut =
## Callable(kulma, s) -> m (siirto pinnasta), paksuus pak. Umpinainen kuori (ulko- ja sisäpinta), jonka helma ja reunat ovat paksut.
static func viitta(m: Muoto, v: Verho, ks: Array, reunat: Callable, poimut: Callable, pak: float, mat: Material, nu := 60) -> void:
	var g := []
	for k: float in ks:
		var e: Vector2 = reunat.call(k)
		var ulko := PackedVector3Array()
		var sisa := PackedVector3Array()
		for j in nu + 1:
			var a := lerpf(e.x, e.y, float(j) / nu)
			var p := v.piste(a, k)
			var nn := v.normaali(a, k)
			nn = (nn - Vector3.UP * nn.y * 0.7).normalized()
			p += nn * float(poimut.call(a, k))
			ulko.append(p)
			sisa.append(p - nn * pak)
		sisa.reverse()
		ulko.append_array(sisa)
		g.append(ulko)
	m.hila(g, mat, false, 50.0)
	for i in [0, g.size() - 1]:  # päädyt nauhana: ulko- ja sisäreunan väli
		var r: PackedVector3Array = g[i]
		var ylos := PackedVector3Array()
		var alas := PackedVector3Array()
		for j in nu + 1:
			ylos.append(r[j])
			alas.append(r[r.size() - 1 - j])
		m.avoin([ylos, alas], mat, Muoto._keski(r) - Muoto._keski(g[1 if i == 0 else i - 1]))


## Nauha kankaan pinnassa: polku = [Vector2(aste, s), ...], lev = leveys, pak = paksuus.
static func nauha(m: Muoto, v: Verho, polku: Array, lev: Variant, pak: float, mat: Material, tiheys := 5, umpi := false) -> void:
	var p := PackedVector2Array()
	for i in polku.size() - 1:
		for k in tiheys:
			p.append((polku[i] as Vector2).lerp(polku[i + 1], float(k) / tiheys))
	if not umpi:
		p.append(polku[-1])
	var ks := PackedVector3Array()
	var ns := PackedVector3Array()
	for q in p:
		ks.append(v.piste(q.x, q.y))
		ns.append(v.normaali(q.x, q.y))
	var g := []
	var n := p.size()
	for i in n:
		var e := (ks[(i + 1) % n if umpi else mini(i + 1, n - 1)] - ks[(i - 1 + n) % n if umpi else maxi(i - 1, 0)]).normalized()
		var x := e.cross(ns[i]).normalized()
		var w: float = ((lev as Callable).call(float(i) / (n - 1)) if lev is Callable else float(lev)) / 2.0
		var r := PackedVector3Array()
		for o: Vector2 in [Vector2(-1.0, -0.4), Vector2(-1.0, 0.7), Vector2(-0.8, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.7), Vector2(1.0, -0.4)]:
			r.append(ks[i] + x * w * o.x + ns[i] * pak * o.y)
		g.append(r)
	if umpi:
		m.hila(g, mat, true, 35.0)
	else:
		m.loft(g, mat, true, 35.0)


## Kohoava laatta kankaan pinnassa (tasku, kaulus, läppä): kulmat [Vector2(aste, s) x 4] kiertojärjestyksessä.
static func laatta(m: Muoto, v: Verho, kulmat: Array, pak: float, mat: Material, nx := 6, ny := 6) -> void:
	var g := []
	for i in ny + 3:
		var t := clampf(float(i - 1) / ny, 0.0, 1.0)
		var r := PackedVector3Array()
		for j in nx + 3:
			var u := clampf(float(j - 1) / nx, 0.0, 1.0)
			var q: Vector2 = (kulmat[0] as Vector2).lerp(kulmat[1], u).lerp((kulmat[3] as Vector2).lerp(kulmat[2], u), t)
			var ala := i == 0 or i == ny + 2 or j == 0 or j == nx + 2
			r.append(v.piste(q.x, q.y) + v.normaali(q.x, q.y) * (-0.3 * pak if ala else pak))
		g.append(r)
	m.avoin(g, mat, v.normaali(kulmat[0].x, kulmat[0].y), 35.0)


static func nappi(m: Muoto, v: Verho, k: Vector2, r: float, h: float, mat: Material) -> void:
	var nn := v.normaali(k.x, k.y)
	m.sorvi(v.piste(k.x, k.y) - nn * h * 0.5, nn, [Vector2(0, 0), Vector2(r, 0), Vector2(r, h), Vector2(r * 0.7, h * 1.5), Vector2(0, h * 1.5)], mat, 12)
