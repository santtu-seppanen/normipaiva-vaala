extends RefCounted
## Halkopino: halkaistuista koivu- ja mäntyhaloista ladottu tiivis pino (mokki.gd _build_summer_kitchen ja
## Santun oma pino, santtu_puuhat.gd). Esikuva: suomalainen pihapino, jossa halkojen päät ovat katsojaan päin, poikkileikkaukset ovat
## kiiloja, neljänneksiä ja puolikkaita, tuohi näkyy kaarevalla puolella, päädyt on ladottu ristiin ja päällä on
## aaltopelti kivillä. Koko pino on yksi mesh ja yksi materiaali (aine, halko.gdshader).
##
## Kehys: x = pinon pituus (origo keskellä), y = ylös (0 = maa), z = halon suunta (päät ±z-puolella).

const B := preload("res://scripts/build.gd")
const Lukko := preload("res://scripts/lukko.gd")

const RIVI := 0.098  # rivin korkeus (halon paksuus)
const LEV := Vector2(0.095, 0.15)  # yhden ruudun leveys: yksi paksu halko tai kaksi kiilaa
const ALUSPUU := 0.09  # aluspuiden paksuus: alin rivi irti maasta
const TUOHI := Color(0.87, 0.85, 0.79)
const KAARNA := Color(0.36, 0.25, 0.17)
const PINTA := Color(0.84, 0.69, 0.46)  # tuore halkaistu puu
const YDIN := Color(0.64, 0.45, 0.26)
const HARMAA := Color(0.6, 0.55, 0.48)  # vanhempi, harmaantunut
# Kyljen pinta värin alfassa (halko.gdshader)
const PUU := 0.67
const KAARNAPINTA := 0.33
const TUOHIPINTA := 0.0
const TUOHI_SAVY := Color(0.93, 0.92, 0.9)  # kuvan kerroin


## Halkojen yhteinen materiaali: pisteväri sävynä, tuohi, kaarna ja puun syyt kuvista.
static func aine() -> ShaderMaterial:
	if not Lukko.on(B._mats, "halko"):
		Lukko.aseta(B._mats, "halko", B.shader_mat("res://shaders/halko.gdshader", {"tuohi": load("res://assets/puut/kaarna_koivu.jpg"),
			"kaarna": load("res://assets/puut/kaarna_manty.jpg")}))
	return Lukko.hae(B._mats, "halko")


## Pino: pituus ja korkeus metreinä. valinnat: siemen, syvyys (halon pituus), ristikko (päädyt ristiin ladottu), pelti (kate ja
## kivet), kolmio = kuinka suuri osa ylimmästä rivistä on täynnä (1 = tasainen).
static func pino(pituus: float, korkeus: float, valinnat := {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(valinnat.get("siemen", 7))
	var syv: float = valinnat.get("syvyys", 0.4)
	var ristikko: bool = valinnat.get("ristikko", true)
	var pelti: bool = valinnat.get("pelti", true)
	var taysi: float = valinnat.get("kolmio", 1.0)
	var root := Node3D.new()
	root.name = "Halkopino"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -pituus / 2.0
	var x1 := pituus / 2.0
	var rivit := maxi(1, roundi((korkeus - ALUSPUU) / RIVI))
	var kaari := rng.randf() * TAU
	for r in rivit:
		var y0 := ALUSPUU + r * RIVI
		var a := x0
		var b := x1
		if ristikko:  # päätytornit: joka toinen rivi pinon suuntaan, joka toinen poikittain
			for puoli in [-1.0, 1.0]:
				var cx: float = (x0 + syv / 2.0) if puoli < 0.0 else (x1 - syv / 2.0)
				var u := -syv / 2.0
				while u < syv / 2.0 - 0.02:
					var u1 := u + syv / 4.0
					if r % 2 == 0:
						var tf := Transform3D(Basis.IDENTITY, Vector3(cx, 0, 0))
						for h in _ruutu(rng, u, u1, y0, y0 + RIVI):
							_halko(st, rng, h, syv, tf)
					else:
						var tf2 := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(cx, 0, 0))
						for h in _ruutu(rng, u, u1, y0, y0 + RIVI):
							_halko(st, rng, h, syv, tf2)
					u = u1
			a += syv + 0.01
			b -= syv + 0.01
		if r == rivit - 1 and taysi < 1.0:  # vajaa ylärivi: aloitettu kohta
			b = lerpf(a, b, taysi)
		var x := a
		var vino0 := 0.0  # ruudun vasemman ja oikean reunan kallistus: sama viiva naapurille, joten rakoa ei jää
		while x < b - 0.03:
			var w := rng.randf_range(LEV.x, LEV.y)
			var vino1 := rng.randf_range(-0.028, 0.028)
			if b - x - w < 0.07:
				w = b - x
				vino1 = 0.0
			for h in _ruutu(rng, x, x + w, y0, y0 + RIVI):
				for i in h.pts.size():
					var q: Vector2 = h.pts[i]
					var u := clampf((q.x - x) / w, 0.0, 1.0)
					q.x += lerpf(vino0, vino1, u) * ((q.y - y0) / RIVI - 0.5)
					# Rivien aaltoilu: sama funktio rivien rajalla, joten halot lepäävät toistensa päällä.
					var reuna := clampf(minf(q.x - a, b - q.x) / 0.15, 0.0, 1.0) * clampf((q.y - ALUSPUU) / 0.2, 0.0, 1.0)
					q.y += (0.02 * sin(q.x * 5.3 + kaari + q.y * 6.0) + 0.011 * sin(q.x * 14.0 - q.y * 13.0 + kaari * 2.0)) * reuna
					h.pts[i] = q
				_halko(st, rng, h, syv, Transform3D.IDENTITY)
			x += w
			vino0 = vino1
	# Pinon sisus tummana halkojen välien takana (raoista ei näy läpi).
	var sisus_h := (rivit - 1.0) * RIVI
	if sisus_h > 0.05:
		_laatikko(st, Vector3(0, ALUSPUU + sisus_h / 2.0, 0), Vector3(pituus - 0.12, sisus_h - 0.02, syv - 0.14), Color(0.11, 0.085, 0.06))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = aine()
	root.add_child(mi)
	# Aluspuut: kaksi rankaa pinon suuntaan ja kivet niiden alla (jatkuvat maan sisään, loiva rinne ei jätä niitä ilmaan).
	for z in [-syv * 0.3, syv * 0.3]:
		B.mesh(root, B.cyl(ALUSPUU / 2.0, ALUSPUU / 2.0, pituus + 0.12, 8), Vector3(0, ALUSPUU / 2.0, z), KAARNA.darkened(0.2), Vector3(0, 0, 90))
	for x in [x0 + 0.15, 0.0, x1 - 0.15]:
		var kivi := B.mesh(root, B.sphere(0.5, 9), Vector3(x, -0.06, 0), Color(0.42, 0.41, 0.39))
		kivi.scale = Vector3(0.2, 0.24, syv + 0.06)
	if pelti:
		_kate(root, rng, pituus, ALUSPUU + rivit * RIVI + 0.004, syv)
	return root


## Aloitettu pino (mokki.gd halkoja): se osa, josta halkoja otetaan ja johon pelaajan hakkaamat ladotaan. Alin rivi on täysi ja ylemmät
## lyhenevät, joten pino nojaa vasemmalla (x 0) peitettyyn pinoon ja viettää oikealle. Jokainen halko on aina samanlainen samassa paikassa.
const AVOIN_RIVIT := [7, 7, 6, 6, 5, 5, 4, 4, 3, 3]
const AVOIN_LEV := 0.121


static func aloitettu_tilaa() -> int:
	return AVOIN_RIVIT.reduce(func(s: int, n: int) -> int: return s + n, 0)


static func aloitettu(n: int, syv := 0.4) -> ArrayMesh:
	if n <= 0:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for r in AVOIN_RIVIT.size():
		for i in AVOIN_RIVIT[r]:
			if k >= n:
				break
			var rng := RandomNumberGenerator.new()
			rng.seed = k * 7919 + 503
			for h in _ruutu(rng, i * AVOIN_LEV, (i + 1) * AVOIN_LEV, ALUSPUU + r * RIVI, ALUSPUU + (r + 1) * RIVI):
				_halko(st, rng, h, syv, Transform3D.IDENTITY)
			k += 1
	st.generate_normals()
	return st.commit()


## Yksi ruutu halkoja irrallisena (Santun kasvava pino): leveys w, korkeus RIVI, y = 0 pohjassa. muoto = poikkileikkaus (_ruutu t),
## esim. PUOLIKAS tai KARANKA; oletus arpoo.
const NELJANNES := 0.5
const PUOLIKAS := 0.7
const KARANKA := 0.9


static func halko(siemen: int, w := 0.12, syv := 0.4, muoto := -1.0) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 7919 + 17
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in _ruutu(rng, -w / 2.0, w / 2.0, 0.0, RIVI, muoto):
		_halko(st, rng, h, syv, Transform3D.IDENTITY)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = aine()
	return mi


## Ruudun täyttävät poikkileikkaukset: [{pts: monikulmio vastapäivään, kuori: reunat joissa on kuorta, ydin: indeksi tai keskikohta}].
static func _ruutu(rng: RandomNumberGenerator, x0: float, x1: float, y0: float, y1: float, muoto := -1.0) -> Array:
	var bl := Vector2(x0, y0)
	var br := Vector2(x1, y0)
	var tr := Vector2(x1, y1)
	var tl := Vector2(x0, y1)
	var out: Array = []
	var t := rng.randf()
	if muoto >= 0.0:
		t = muoto
	if t < 0.3:  # kaksi kiilaa vastakkain
		var s := rng.randf_range(-0.012, 0.012)
		if rng.randf() < 0.5:
			out = [_kiila(bl, br, tl + Vector2(s, 0)), {"pts": [br, tr, tl + Vector2(s, 0)], "kuori": [rng.randi() % 2], "ydin": -1}]
		else:
			out = [_kiila(br, tr + Vector2(s, 0), bl), {"pts": [bl, tr + Vector2(s, 0), tl], "kuori": [1 + rng.randi() % 2], "ydin": -1}]
		out[1].keski = ((out[1].pts[0] as Vector2) + out[1].pts[1] + out[1].pts[2]) / 3.0
	elif t < 0.64:  # neljännes: ydin kulmassa, kuori kaarella
		var kulmat := [[bl, br, tl], [br, tr, bl], [tr, tl, br], [tl, bl, tr]]
		var k: Array = kulmat[rng.randi() % 4]
		var c: Vector2 = k[0]
		var pts: Array = [c]
		for i in 6:
			var a := i / 5.0 * PI / 2.0
			pts.append(c + ((k[1] as Vector2) - c) * cos(a) + ((k[2] as Vector2) - c) * sin(a))
		out = [{"pts": pts, "kuori": [1, 2, 3, 4, 5], "ydin": 0}]
	elif t < 0.86:  # puolikas: litteä puoli alas tai ylös
		var ylos := rng.randf() < 0.65 or muoto >= 0.0
		var c := (bl + br) / 2.0 if ylos else (tl + tr) / 2.0
		var pts2: Array = []
		for i in 8:
			var a := i / 7.0 * PI + (0.0 if ylos else PI)
			var sx: float = signf(cos(a)) * pow(absf(cos(a)), 0.75)
			var sy: float = signf(sin(a)) * pow(absf(sin(a)), 0.8)
			pts2.append(c + Vector2(sx * (x1 - x0) / 2.0, sy * (y1 - y0)))
		out = [{"pts": pts2, "kuori": [0, 1, 2, 3, 4, 5, 6], "ydin": -1, "keski": c + Vector2(0, (0.012 if ylos else -0.012))}]
	elif t < 0.94:  # ohut pyöreä karanka, halkaisematon
		var c := (bl + tr) / 2.0
		var pts3: Array = []
		for i in 9:
			var a := i / 9.0 * TAU
			pts3.append(c + Vector2(cos(a) * (x1 - x0) * 0.49, sin(a) * (y1 - y0) * 0.49))
		out = [{"pts": pts3, "kuori": range(9), "ydin": -1, "keski": c}]
	else:  # sydänhalko: vino nelikulmio, kuori yhdellä sivulla
		var j := func() -> Vector2: return Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.004, 0.004))
		out = [{"pts": [bl + j.call(), br + j.call(), tr + j.call(), tl + j.call()], "kuori": [rng.randi() % 4], "ydin": -1,
			"keski": (bl + tr) / 2.0}]
	for h in out:  # pieni rako naapuriin ja kulmien epätasaisuus
		_pyorista(h)
		var mid := Vector2.ZERO
		for q in h.pts:
			mid += q / float(h.pts.size())
		for i in h.pts.size():
			var q: Vector2 = h.pts[i]
			h.pts[i] = mid + (q - mid) * 0.955 + Vector2(rng.randf_range(-0.0025, 0.0025), rng.randf_range(-0.0025, 0.0025))
	return out


## Kuori on puun pyöreää pintaa: yksi suora kuorireuna (sydänhalko, kiila) kaareutuu päistään sisäänpäin. Kaari ei ulotu alkuperäisen
## reunan yli, joten naapurihalkoon ei mennä.
static func _pyorista(h: Dictionary) -> void:
	if (h.kuori as Array).size() != 1:
		return
	var e: int = h.kuori[0]
	var n: int = h.pts.size()
	var a: Vector2 = h.pts[e]
	var b: Vector2 = h.pts[(e + 1) % n]
	var sis := (b - a).orthogonal().normalized()
	if sis.dot((h.keski as Vector2) - a) < 0.0:
		sis = -sis
	var syvyys := a.distance_to(b) * 0.17
	var uudet: Array = []
	for i in 5:
		var u := i / 4.0
		uudet.append(a.lerp(b, u) + sis * syvyys * pow(absf(u * 2.0 - 1.0), 2.0))
	var pts: Array = (h.pts as Array).duplicate()
	pts[(e + 1) % n] = uudet[4]
	pts[e] = uudet[0]
	for i in 3:
		pts.insert(e + 1 + i, uudet[1 + i])
	h.pts = pts
	h.kuori = [e, e + 1, e + 2, e + 3]


## Kiila: ydin a, kuori kaarella b -> c (vähän pullistuva).
static func _kiila(a: Vector2, b: Vector2, c: Vector2) -> Dictionary:
	var n := (c - b).orthogonal().normalized()
	if n.dot(b - a) < 0.0:
		n = -n
	var m1 := b.lerp(c, 0.33) + n * 0.006
	var m2 := b.lerp(c, 0.67) + n * 0.005
	return {"pts": [a, b, m1, m2, c], "kuori": [1, 2, 3], "ydin": 0}


## Yksi halko: päädyt (ydin tummempi, kuoren reuna) ja kyljet. tf vie (x, y, z = pituus) pinon kehykseen.
static func _halko(st: SurfaceTool, rng: RandomNumberGenerator, h: Dictionary, syv: float, tf: Transform3D) -> void:
	var pts: Array = h.pts
	var n := pts.size()
	var ala := 0.0
	for i in n:
		ala += (pts[i] as Vector2).cross(pts[(i + 1) % n])
	if ala < 0.0:  # vastapäivään (katsottuna +z:sta)
		pts = pts.duplicate()
		pts.reverse()
		var k2: Array = []
		for e in h.kuori:
			k2.append((2 * n - 2 - int(e)) % n)
		h = {"pts": pts, "kuori": k2, "ydin": (n - 1 - int(h.ydin)) if int(h.ydin) >= 0 else -1, "keski": h.get("keski", Vector2.ZERO)}
	var koivu := rng.randf() < 0.75
	var savy := rng.randf_range(0.84, 1.05)
	var vanha := rng.randf_range(0.0, 0.35) if rng.randf() < 0.7 else rng.randf_range(0.4, 0.8)
	var pinta := _kerro(PINTA.lerp(HARMAA, vanha), savy)
	var ydin := _kerro(YDIN.lerp(HARMAA.darkened(0.25), vanha), savy)
	var c: Vector2 = pts[int(h.ydin)] if int(h.ydin) >= 0 else h.keski
	var z0 := -syv / 2.0 + rng.randf_range(-0.02, 0.016)
	var z1 := syv / 2.0 + rng.randf_range(-0.016, 0.02)
	for puoli in 2:
		var z := z1 if puoli == 1 else z0
		var vino := Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))  # sahattu pää vähän vinossa
		var p3 := func(q: Vector2) -> Vector3: return tf * Vector3(q.x, q.y, z + (q - c).dot(vino))
		for i in n:
			var i1 := (i + 1) % n
			if i == int(h.ydin) or i1 == int(h.ydin):
				continue
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i1]
			var kuorta: bool = i in h.kuori
			var ai := a.lerp(c, 0.07) if kuorta else a
			var bi := b.lerp(c, 0.07) if kuorta else b
			# Vuosirengas: tumma ydin, vaalea pintapuu ja ohut tummempi rengas välissä.
			var am := a.lerp(c, 0.52)
			var bm := b.lerp(c, 0.52)
			var rengas := pinta.lerp(ydin, 0.55)
			_kolmio(st, [p3.call(c), p3.call(am), p3.call(bm)], [ydin, rengas, rengas], puoli == 1)
			_nelio(st, [p3.call(am), p3.call(ai), p3.call(bi), p3.call(bm)], [pinta.lerp(ydin, 0.25), pinta, pinta, pinta.lerp(ydin, 0.25)], puoli == 1)
			if kuorta:
				var kc := (TUOHI if koivu else KAARNA).darkened(0.15)
				_nelio(st, [p3.call(ai), p3.call(a), p3.call(b), p3.call(bi)], [kc, kc, kc, kc], puoli == 1)
		if rng.randf() < 0.45:  # kuivumishalkeama ytimestä pintaan
			var e: Vector2 = (pts[rng.randi() % n] as Vector2)
			if e.distance_to(c) > 0.03:
				var d := (e - c).normalized()
				var s := d.orthogonal() * 0.0022
				var o := Vector3(0, 0, 0.0015 if puoli == 1 else -0.0015)
				var q0: Vector3 = p3.call(c + d * 0.006)
				var q1: Vector3 = p3.call(c + d * 0.5 * e.distance_to(c) - s)
				var q2: Vector3 = p3.call(c + d * 0.5 * e.distance_to(c) + s)
				var q3: Vector3 = p3.call(c + d * 0.9 * e.distance_to(c))
				o = tf.basis * o
				var hc := Color(0.2, 0.13, 0.08)
				_kolmio(st, [q0 + o, q1 + o, q3 + o], [hc, hc, hc], puoli == 1)
				_kolmio(st, [q0 + o, q3 + o, q2 + o], [hc, hc, hc], puoli == 1)
	# Kyljet: tuohi, kaarna tai halkaistu puupinta syineen (halko.gdshader). UV metreinä, jokaisella halolla eri kohta kuvasta.
	var u := rng.randf_range(0.0, 3.0)
	var v0 := rng.randf_range(0.0, 3.0)
	var v1 := v0 + z1 - z0
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var u1 := u + a.distance_to(b)
		var col: Color
		if i not in h.kuori:
			col = Color(_kerro(pinta, rng.randf_range(0.9, 1.0)), PUU)
		elif koivu:
			col = Color(_kerro(TUOHI_SAVY, savy), TUOHIPINTA)
		else:
			col = Color(_kerro(Color.WHITE, savy), KAARNAPINTA)
		_nelio(st, [tf * Vector3(a.x, a.y, z0), tf * Vector3(b.x, b.y, z0), tf * Vector3(b.x, b.y, z1), tf * Vector3(a.x, a.y, z1)],
			[col, col, col, col], true, [Vector2(u, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u, v1)], 1 if i in h.kuori else -1)
		u = u1


static func _kerro(c: Color, k: float) -> Color:
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1))


## Kolmio, jonka pisteet ovat vastapäivään etupuolelta katsottuna (Godotin etupinta on myötäpäivään: järjestys käännetään).
## uv = kuvan kohdat pisteittäin (vain kyljillä), ryhma = pehmeä varjostus (kuoren kaari), -1 = särmikäs.
static func _kolmio(st: SurfaceTool, p: Array, c: Array, etu: bool, uv := [], ryhma := -1) -> void:
	for i in ([0, 2, 1] if etu else [0, 1, 2]):
		st.set_smooth_group(ryhma)
		st.set_color(c[i])
		st.set_uv(uv[i] if not uv.is_empty() else Vector2.ZERO)
		st.add_vertex(p[i])


static func _nelio(st: SurfaceTool, p: Array, c: Array, etu: bool, uv := [], ryhma := -1) -> void:
	_kolmio(st, [p[0], p[1], p[2]], [c[0], c[1], c[2]], etu, [uv[0], uv[1], uv[2]] if not uv.is_empty() else [], ryhma)
	_kolmio(st, [p[0], p[2], p[3]], [c[0], c[2], c[3]], etu, [uv[0], uv[2], uv[3]] if not uv.is_empty() else [], ryhma)


static func _laatikko(st: SurfaceTool, mid: Vector3, koko: Vector3, col: Color) -> void:
	var cc := [col, col, col, col]
	for akseli in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[akseli] = s
			var u := Vector3.ZERO
			u[(akseli + 1) % 3] = 1.0
			var v := n.cross(u)
			var o: Vector3 = mid + n * koko / 2.0
			var hu: Vector3 = u * koko / 2.0
			var hv: Vector3 = v * koko / 2.0
			_nelio(st, [o - hu - hv, o + hu - hv, o + hu + hv, o - hu + hv], cc, true)


## Kate: ruosteinen aaltopelti vähän kallellaan ja kolme kiveä painona.
static func _kate(root: Node3D, rng: RandomNumberGenerator, pituus: float, y: float, syv: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lev := pituus + 0.2
	var syvyys := syv + 0.22
	var kalle := 0.03  # etureuna (-z) alempana: sadevesi valuu pois
	var n := int(lev / 0.0125)
	var piste := func(i: int, z: float) -> Vector3:
		var x := -lev / 2.0 + lev * i / n
		return Vector3(x, y + 0.018 + 0.011 * sin(x / 0.076 * TAU) + (z / syvyys + 0.5) * kalle, z)
	var vari := func(i: int, z: float) -> Color:
		var r := 0.5 + 0.5 * sin(i * 0.071 + z * 9.0) * sin(i * 0.023 + 1.3)
		return Color(0.5, 0.52, 0.52).lerp(Color(0.46, 0.27, 0.16), clampf(r * 1.5 - 0.55, 0.0, 0.85))
	for i in n:
		for k in 4:
			var za := -syvyys / 2.0 + syvyys * k / 4.0
			var zb := -syvyys / 2.0 + syvyys * (k + 1) / 4.0
			_nelio(st, [piste.call(i, zb), piste.call(i + 1, zb), piste.call(i + 1, za), piste.call(i, za)],
				[vari.call(i, zb), vari.call(i + 1, zb), vari.call(i + 1, za), vari.call(i, za)], true)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kate"
	mi.mesh = st.commit()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.35
	m.roughness = 0.55
	mi.material_override = m
	root.add_child(mi)
	for x in [-pituus * 0.36, pituus * 0.05, pituus * 0.38]:
		var r := rng.randf_range(0.075, 0.1)
		var z := rng.randf_range(-0.06, 0.06)
		B.kivi(root, rng.randi() % 7, r, Vector3(x, y + 0.025 + (z / syvyys + 0.5) * kalle + r * 0.5, z), Vector3(1.25, 0.68, 1.1), rng.randf_range(0.36, 0.45), 0.0)
