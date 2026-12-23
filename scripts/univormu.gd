extends RefCounted
## Juhlaunivormun osat paidan pintaan sovitettuina: pystykaulus, kaksi nappiriviä, olkanauha koko vartalon ympäri, epoletit
## ja rintatähti (keisarin kyyti). Pinta mitataan paistetusta verkosta (Pose.limb_points) nykyisessä asennossa, joten
## kutsu vasta, kun hahmo on asetettu paikalleen (Pose.sit) ja kiinnitykset ovat päivittyneet (yksi ruutu).
## Osat ovat rintarangan (spine_03) kiinnityksessä: U = kiinnityksen avaruus, X = hahmon oikea, Y = ylös, -Z = eteen.

const Muoto := preload("res://scripts/muoto.gd")
const Pose := preload("res://scripts/pose.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const LUUT := ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"]
const OLKA := ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "spine_03"]


## Pinnan etäisyys pisteestä o suuntaan d (pisteet enintään r säteestä), -INF jos osumia ei ole.
static func _sade(p: PackedVector3Array, o: Vector3, d: Vector3, r: float) -> float:
	var m := -INF
	for q in p:
		var v := q - o
		var t := v.dot(d)
		if t > m and (v - d * t).length_squared() < r * r:
			m = t
	return m


## Aukot täyteen naapureista ja tasoitus renkaana (umpi) tai rivinä. vara = kuinka paljon tasoitus saa painua mitatun pinnan alle.
static func _tasoita(a: PackedFloat32Array, kertaa: int, umpi: bool, vara := 0.004) -> PackedFloat32Array:
	var n := a.size()
	for i in n:
		if a[i] == -INF:
			for k in range(1, n):
				var e := a[(i - k + n) % n]
				var s := a[(i + k) % n]
				if e != -INF or s != -INF:
					a[i] = maxf(e, s)
					break
	for kerta in kertaa:
		var b := a.duplicate()
		for i in n:
			var e := (i - 1 + n) % n if umpi else maxi(i - 1, 0)
			var s := (i + 1) % n if umpi else mini(i + 1, n - 1)
			b[i] = maxf(a[i] - vara, (a[e] + 2.0 * a[i] + a[s]) / 4.0)
		a = b
	return a


static func _luu(c: Node3D, u: Node3D, luu: String) -> Vector3:
	return u.to_local(c.to_global(c.bone_position(luu)))


## Keisarin univormu. Palauttaa osien solmun (null ilman näyttöä: verkkoa ei paisteta).
static func keisari(c: Node3D, takki: Color) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var u := Node3D.new()
	u.name = "Univormu"
	c.attach("spine_03", u, Vector3.ZERO)
	var pt := Pose.limb_points(c, u, LUUT, 1, null, null, true)
	var olka := Pose.limb_points(c, u, OLKA, 1, null, null, true)
	var kaula := Pose.limb_points(c, u, ["neck_01", "spine_03", "clavicle_l", "clavicle_r"], 1, null, null, true)
	var m := Muoto.new()
	var kulta: Material = Vehicles._mat("univormu_kulta", Color(0.85, 0.66, 0.22), 0.45, 0.34)
	var puna: Material = Vehicles._mat("univormu_puna", Color(0.62, 0.07, 0.08), 0.0, 0.9)
	var sini: Material = Vehicles._mat("univormu_sini", Color(0.36, 0.6, 0.85), 0.0, 0.55)
	var hopea: Material = Vehicles._mat("univormu_hopea", Color(0.86, 0.87, 0.9), 0.5, 0.3)
	var kangas := _kaulus(m, kaula, _luu(c, u, "neck_01"), _luu(c, u, "Head"), puna, kulta, Vehicles._mat("univormu_takki" + takki.to_html(), takki, 0.0, 0.92))
	_napit(m, pt, _luu(c, u, "neck_01").y - 0.06, kulta)
	var raja := absf(_luu(c, u, "upperarm_r").x) - 0.015
	for q in olka:  # olan päällinen painottuu olkavarteen: mukaan nauhan alle
		if absf(q.x) < raja:
			pt.append(q)
	pt.append_array(kangas)  # nauha kulkee kankaan päältä
	_olkanauha(m, pt, _luu(c, u, "neck_01"), _luu(c, u, "spine_01"), sini)
	_tahti(m, pt, _luu(c, u, "neck_01").y - 0.17, hopea, kulta, sini)
	for sd: float in [-1.0, 1.0]:
		_epoletti(m, olka, _luu(c, u, "upperarm_r" if sd > 0.0 else "upperarm_l"), _luu(c, u, "neck_01"), kulta)
	m.solmu(u, "Univormu")
	return u


## Pystykaulus kaulan ympäri. Palauttaa kaula-aukon kankaan pinnan pisteet (nauha kulkee niiden päältä).
static func _kaulus(m: Muoto, p: PackedVector3Array, a: Vector3, paa: Vector3, puna: Material, kulta: Material, takki: Material) -> PackedVector3Array:
	var y := (paa - a).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	var z := x.cross(y)
	var n := 26
	var o := a + y * 0.012
	var r := PackedFloat32Array()
	for i in n:
		var d := x * cos(TAU * i / n) + z * sin(TAU * i / n)
		var ala := _sade(p, o, d, 0.016)
		r.append(maxf(ala, _sade(p, o + y * 0.03, d, 0.016)))
	r = _tasoita(r, 3, true)
	var kehys := func(h: float, lisa: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for i in n:
			var d := x * cos(TAU * i / n) + z * sin(TAU * i / n)
			q.append(o + y * h + d * (minf(r[i], 0.085) + lisa))
		return q
	# Ulkopinta alhaalta ylös ja sisäpinta takaisin alas; kultareunus ylhäällä ja alhaalla.
	m.hila([kehys.call(-0.02, 0.002), kehys.call(-0.02, 0.009), kehys.call(0.042, 0.007), kehys.call(0.042, 0.002)], puna, true, 30.0)
	# Takin kaula-aukko umpeen: kangas kauluksen juuresta ulos paidan päälle (paidan oma aukko on väljä).
	var ok := a + y * 0.03
	var osat := []
	var pinta := PackedVector3Array()
	for e in 5:
		var kulma := deg_to_rad(8.0 + 13.0 * e)
		var rr := PackedFloat32Array()
		for i in n:
			var d := (x * cos(TAU * i / n) + z * sin(TAU * i / n)) * cos(kulma) - y * sin(kulma)
			rr.append(_sade(p, ok, d, 0.02))
		rr = _tasoita(rr, 6, true)
		var q := PackedVector3Array()
		for i in n:
			var d := (x * cos(TAU * i / n) + z * sin(TAU * i / n)) * cos(kulma) - y * sin(kulma)
			q.append(ok + d * (minf(rr[i], 0.16) + (0.004 if e < 4 else -0.012)))  # ulkoreuna painuu paidan sisään
		osat.append(q)
		for i in n:  # pisteet tihennettyinä, jotta mittaussäteet eivät kulje niiden välistä
			if e < 4:
				pinta.append_array([q[i], (q[i] + q[(i + 1) % n]) / 2.0])
			if e > 0:
				var ed: PackedVector3Array = osat[e - 1]
				pinta.append_array([(q[i] + ed[i]) / 2.0, (q[i] + ed[(i + 1) % n]) / 2.0])
	m.hila(osat, takki, false, 60.0)
	for h: float in [-0.012, 0.038]:
		m.hila([kehys.call(h, 0.006), kehys.call(h - 0.003, 0.0115), kehys.call(h + 0.003, 0.0115)], kulta, true, 60.0)
	return pinta


static func _napit(m: Muoto, p: PackedVector3Array, y0: float, kulta: Material) -> void:
	for sd: float in [-1.0, 1.0]:
		for k in 5:
			var o := Vector3(sd * lerpf(0.075, 0.045, k / 4.0), y0 - k * 0.062, 0.0)
			var e := _sade(p, o, Vector3.FORWARD, 0.022)
			if e != -INF:
				m.sorvi(o + Vector3.FORWARD * (e - 0.002), Vector3.FORWARD, [Vector2(0.0, 0.0095), Vector2(0.003, 0.0095), Vector2(0.006, 0.006), Vector2(0.007, 0.0005)],
					kulta, 10)


## Leveä silkkinauha oikealta olalta vasemmalle lantiolle, edestä ja takaa. Nauhan keskitaso kulkee olan ja lantion pisteiden
## kautta; jokaisessa kulmassa mitataan pinta kolmelta kohdalta nauhan leveydeltä.
static func _olkanauha(m: Muoto, p: PackedVector3Array, kaula: Vector3, vyotaro: Vector3, sini: Material) -> void:
	var s := Vector3(0.105, kaula.y - 0.01, kaula.z)
	var l := Vector3(-0.15, vyotaro.y - 0.02, vyotaro.z)
	var o := (s + l) / 2.0
	var e1 := (s - l).normalized()
	var norm := e1.cross(Vector3.BACK).normalized()
	var e2 := norm.cross(e1)
	var w := 0.085
	var lahi := PackedVector3Array()
	for q in p:
		if absf((q - o).dot(norm)) < w / 2.0 + 0.026:
			lahi.append(q)
	var n := 44
	var rivit: Array[PackedFloat32Array] = []
	for k in 3:
		var r := PackedFloat32Array()
		for i in n:
			r.append(_sade(lahi, o + norm * (k - 1) * w / 2.0, e1 * cos(TAU * i / n) + e2 * sin(TAU * i / n), 0.024))
		rivit.append(_tasoita(r, 3, true, 0.0))
	for i in n:  # nauha on jäykkä leveyssuunnassa: keskilinja ei painu reunojen väliin
		rivit[1][i] = maxf(rivit[1][i], (rivit[0][i] + rivit[2][i]) / 2.0)
	var renkaat := []
	for i in n:
		var d := e1 * cos(TAU * i / n) + e2 * sin(TAU * i / n)
		var q := PackedVector3Array()
		for k in 3:
			q.append(o + norm * (k - 1) * w / 2.0 + d * (rivit[k][i] + (0.007 if k == 1 else 0.005)))
		for k in [2, 1, 0]:
			q.append(o + norm * (k - 1) * w / 2.0 + d * (rivit[k][i] + 0.0025))
		renkaat.append(q)
	m.hila(renkaat, sini, true, 50.0)


static func _tahti(m: Muoto, p: PackedVector3Array, y: float, hopea: Material, kulta: Material, sini: Material) -> void:
	var o := Vector3(-0.1, y, 0.0)
	var e := _sade(p, o, Vector3.FORWARD, 0.022)
	if e == -INF:
		return
	# Pinnan suunta neljästä naapurista, jotta tähti myötäilee rintaa.
	var dx := _sade(p, o + Vector3(-0.025, 0, 0), Vector3.FORWARD, 0.022) - _sade(p, o + Vector3(0.025, 0, 0), Vector3.FORWARD, 0.022)
	var dy := _sade(p, o + Vector3(0, 0.025, 0), Vector3.FORWARD, 0.022) - _sade(p, o + Vector3(0, -0.025, 0), Vector3.FORWARD, 0.022)
	var ulos := Vector3(clampf(dx / 0.05, -0.8, 0.8), -clampf(dy / 0.05, -0.8, 0.8), -1.0).normalized()
	var x := Vector3.UP.cross(ulos).normalized()
	var yl := ulos.cross(x)
	var k0 := o + Vector3.FORWARD * e + ulos * 0.002
	var ala := PackedVector3Array()
	var yla := PackedVector3Array()
	for i in 32:  # kahdeksan sakaraa
		var r: float = [0.036, 0.024, 0.017, 0.024][i % 4]
		var d := x * sin(TAU * i / 32) + yl * cos(TAU * i / 32)
		ala.append(k0 + d * r)
		yla.append(k0 + d * r * 0.55 + ulos * 0.005)
	m.loft([ala, yla], hopea, true, 20.0)
	m.sorvi(k0 + ulos * 0.004, ulos, [Vector2(0.0, 0.0135), Vector2(0.003, 0.0125)], kulta, 18)
	m.sorvi(k0 + ulos * 0.0065, ulos, [Vector2(0.0, 0.01), Vector2(0.002, 0.009), Vector2(0.0025, 0.0005)], sini, 16)


## Epoletti: olkaimen hihna kaulukselta olkapäälle, soikea kilpi olkanivelen päällä ja punoshapsut sen ulkoreunassa.
static func _epoletti(m: Muoto, p: PackedVector3Array, nivel: Vector3, kaula: Vector3, kulta: Material) -> void:
	var sd := signf(nivel.x)
	var k := Vector3(nivel.x + sd * 0.012, nivel.y, nivel.z)  # kilven keskikohta (xz)
	var alku := Vector3(sd * 0.085, kaula.y, lerpf(kaula.z, nivel.z, 0.6))
	var yh := func(x: float, z: float) -> float: return _sade(p, Vector3(x, nivel.y - 0.05, z), Vector3.UP, 0.02)
	var korkeus := PackedFloat32Array()
	for i in 7:
		var q := alku.lerp(k, i / 6.0)
		korkeus.append(yh.call(q.x, q.z))
	korkeus = _tasoita(korkeus, 2, false)
	var renkaat := []
	for i in 7:
		var q := alku.lerp(k, i / 6.0)
		q.y = nivel.y - 0.05 + korkeus[i] + 0.006
		renkaat.append(Muoto.soikio(q, Vector3(0, 0, 0.026), Vector3(0, 0.0045, 0), 12, 3.0))
	m.loft(renkaat, kulta)
	# Kilpi: soikea levy hieman ulospäin kallellaan, paksu punosreuna.
	var y0 := nivel.y - 0.05 + korkeus[6] + 0.006
	var ulos := Vector3(sd, -0.35, 0.0).normalized()
	var o := Vector3(k.x, y0, k.z)
	var reuna := func(r: float, h: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for i in 24:
			q.append(o + ulos * (sin(TAU * i / 24) * 0.05 * r) + Vector3(0, 0, cos(TAU * i / 24) * 0.062 * r) + Vector3(0, h, 0))
		return q
	m.loft([reuna.call(0.96, -0.006), reuna.call(1.0, 0.0), reuna.call(0.96, 0.007), reuna.call(0.82, 0.009), reuna.call(0.78, 0.007), reuna.call(0.4, 0.0105), reuna.call(0.02, 0.0115)], kulta, true, 35.0)
	for i in 19:  # hapsut ulkoreunan puolikkaalla
		var a := lerpf(-0.42, 0.42, i / 18.0) * PI
		var h := o + ulos * (cos(a) * 0.049) + Vector3(0, -0.002, sin(a) * 0.061)
		m.tanko(h, h + Vector3(sd * 0.008 * cos(a), -0.052, 0.006 * sin(a)), 0.0048, kulta, 0.004, 6)
