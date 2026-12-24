extends RefCounted
## Pentin (ja pelaajan nahkaliiviasun, look "asu": "pentti") bootsit ja vyö sekä Pentin korut (docs/nahkaliivi.md).
##
## Esikuva: ruskeat lännensaappaat (Wikimedia Commons, luokka Cowboy boots): suippo kärki, vino korko, siipikärki, varressa
## köynnöskuviot, sivusaumassa vetolenkki ja suussa lovi edessä ja takana. Lahkeet ovat varsien sisällä. Vyössä on sama
## painettu köynnös kuin liivissä ja edessä iso kultasolki. Korut: panssariketju ja tähtiriipus paljaalla rinnalla, kultakello,
## ranneketju ja kaksi sormusta.
##
## Osat mitataan hahmon omista verkoista lepoasennossa (rungon verkon avaruus: +Y ylös, +Z eteen, hahmon vasen +X, metrit) ja
## saavat luupainot lähimmistä pisteistä; kaikilla MPFB-osilla on sama Skin. Kuviot: tools/liivi/pentin_kuvio.py.
const Lukko := preload("res://scripts/lukko.gd")
const Rannekello := preload("res://scripts/rannekello.gd")

const KULTA := Color(1.0, 0.74, 0.3)
const ATLAS := Vector2(1280, 1024)
const MM := 3000.0
# Varsi (samat luvut kuin kuviokartassa).
const VX := 0.105
const YB := 0.395
const SUU := 0.388
const NOTKO := 0.042
const N_VARSI := 64
const M_VARSI := 22
# Vyö.
const VYO_LEV := 0.038
const VYO_ALLA := 0.037  # vyön keskikohta housujen yläreunasta alas: yläreuna jää liivin helman alapuolelle
const VYO_PALOJA := 9
const N_PALA := 12
const SOLKI := Vector2(0.047, 0.0355)

static var _cache := {}
static var _matit := {}


## Luuranollinen verkko koottavaksi: pisteet, painot ja kartan paikat. Normaalit lasketaan ryhmittäin (sama paikka ja ryhmä = pehmeä).
class Verkko:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var y0 := PackedVector2Array()
	var osa := PackedFloat32Array()
	var ryhma := PackedInt32Array()
	var luut := PackedInt32Array()
	var painot := PackedFloat32Array()
	var idx := PackedInt32Array()

	func piste(p: Vector3, paino: Array, o := 0.0, u := Vector2.ZERO, r := 0, y := 1.0) -> int:
		v.append(p)
		uv.append(u)
		y0.append(Vector2(y, 0.0))
		osa.append(o)
		ryhma.append(r)
		for j in 4:
			luut.append(int(paino[j * 2]) if j * 2 < paino.size() else 0)
			painot.append(float(paino[j * 2 + 1]) if j * 2 < paino.size() else 0.0)
		return v.size() - 1

	## Kulmat ulkoa katsottuna vastapäivään (Godotin etupuoli on myötäpäivään).
	func nelio(a: int, b: int, c: int, d: int) -> void:
		idx.append_array([a, c, b, a, d, c])

	func lisaa(m: ArrayMesh, mat: Material) -> void:
		var summa := {}
		var avaimet: Array = []
		for i in v.size():
			avaimet.append([v[i].snapped(Vector3.ONE * 0.00005), ryhma[i]])
		for t in range(0, idx.size(), 3):
			var n := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
			for e in 3:
				var a: Array = avaimet[idx[t + e]]
				summa[a] = (summa.get(a, Vector3.ZERO) as Vector3) + n
		var nor := PackedVector3Array()
		var lepo := PackedFloat32Array()
		for i in v.size():
			nor.append((summa.get(avaimet[i], Vector3.UP) as Vector3).normalized())
			lepo.append_array([v[i].x, v[i].y, v[i].z, osa[i]])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = y0
		arr[Mesh.ARRAY_CUSTOM0] = lepo
		arr[Mesh.ARRAY_BONES] = luut
		arr[Mesh.ARRAY_WEIGHTS] = painot
		arr[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(m.get_surface_count() - 1, mat)


## Verkon pisteet rungon verkon avaruudessa ja niiden painot (nelikko [luu, paino, ...]).
class Lahde:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var per := 4
	var ehdokkaat := PackedInt32Array()
	var y0 := PackedFloat32Array()  # korkeus ennen muotoilua

	func _init(mi: MeshInstance3D, runko: MeshInstance3D) -> void:
		var a := mi.mesh.surface_get_arrays(0)
		var siirto := runko.transform.affine_inverse() * mi.transform
		for p in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			v.append(siirto * p)
		idx = a[Mesh.ARRAY_INDEX]
		bi = a[Mesh.ARRAY_BONES]
		bw = a[Mesh.ARRAY_WEIGHTS]
		per = bi.size() / v.size()

	## Pisteet laatikossa: paino() hakee lähimmät vain näistä (koko rungon läpikäynti jokaiselle pisteelle kestäisi satoja ms).
	func rajaa(alue: AABB) -> void:
		ehdokkaat.clear()
		for i in v.size():
			if alue.has_point(v[i]):
				ehdokkaat.append(i)

	## Lähimpien n pisteen painojen keskiarvo (etäisyydellä painotettu), enintään neljä luuta.
	func paino(p: Vector3, n := 4) -> Array:
		var lah: Array = []
		for i in ehdokkaat:
			var d := p.distance_squared_to(v[i])
			if lah.size() < n or d < float(lah[-1][0]):
				lah.append([d, i])
				lah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
				if lah.size() > n:
					lah.pop_back()
		var s := {}
		for l: Array in lah:
			var w := 1.0 / (sqrt(float(l[0])) + 0.004)
			for j in per:
				var pw := bw[int(l[1]) * per + j]
				if pw > 0.0:
					s[bi[int(l[1]) * per + j]] = float(s.get(bi[int(l[1]) * per + j], 0.0)) + pw * w
		return _tiivis(s)

	static func _tiivis(s: Dictionary) -> Array:
		var pr: Array = []
		for b in s:
			pr.append([s[b], b])
		pr.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		pr = pr.slice(0, 4)
		var yht := 0.0
		for q: Array in pr:
			yht += float(q[0])
		var out: Array = []
		for q: Array in pr:
			out.append_array([q[1], float(q[0]) / maxf(yht, 0.0001)])
		return out

	## Leikkaus vaakatasolla korkeudella y: leikkauspisteet (x, z). sivu = vain tämän puolen kolmiot.
	func leikkaus(y: float, sivu := 0.0) -> PackedVector2Array:
		var out := PackedVector2Array()
		for t in range(0, idx.size(), 3):
			var a := v[idx[t]]
			if sivu != 0.0 and a.x * sivu < 0.0:
				continue
			var b := v[idx[t + 1]]
			var c := v[idx[t + 2]]
			if maxf(a.y, maxf(b.y, c.y)) < y or minf(a.y, minf(b.y, c.y)) > y:
				continue
			for e: Array in [[a, b], [b, c], [c, a]]:
				var p: Vector3 = e[0]
				var q: Vector3 = e[1]
				if (p.y < y) != (q.y < y):
					var r := p.lerp(q, (y - p.y) / (q.y - p.y))
					out.append(Vector2(r.x, r.z))
		return out

	## Säteen ensimmäinen osuma ulkoa päin (suurin matka alusta): [paikka, normaali] tai tyhjä.
	func osuma(alku: Vector3, suunta: Vector3, kolmiot: PackedInt32Array) -> Array:
		var paras := -INF
		var out: Array = []
		for t in kolmiot:
			var a := v[idx[t]]
			var b := v[idx[t + 1]]
			var c := v[idx[t + 2]]
			var o: Variant = Geometry3D.ray_intersects_triangle(alku, suunta, a, b, c)
			if o != null and ((o as Vector3) - alku).dot(suunta) > paras:
				paras = ((o as Vector3) - alku).dot(suunta)
				var n := (b - a).cross(c - a).normalized()
				out = [o, n if n.dot(suunta) > 0.0 else -n]
		return out

	## Jättää vain ne erilliset kappaleet, joiden ylin piste on yli rajan (yli = true) tai enintään sen verran (kengän terä ja sukka).
	func kappaleet(raja: float, yli: bool) -> void:
		var isa := {}
		for p in v:
			var a := p.snapped(Vector3.ONE * 0.0001)
			isa[a] = a
		var juuri := func(a: Vector3) -> Vector3:
			while isa[a] != a:
				isa[a] = isa[isa[a]]
				a = isa[a]
			return a
		for t in range(0, idx.size(), 3):
			var a: Vector3 = juuri.call(v[idx[t]].snapped(Vector3.ONE * 0.0001))
			for e: int in [1, 2]:
				isa[juuri.call(v[idx[t + e]].snapped(Vector3.ONE * 0.0001))] = a
				a = juuri.call(a)
		var ylin := {}
		for p in v:
			var j: Vector3 = juuri.call(p.snapped(Vector3.ONE * 0.0001))
			ylin[j] = maxf(ylin.get(j, -INF), p.y)
		var jaa := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if (float(ylin[juuri.call(v[idx[t]].snapped(Vector3.ONE * 0.0001))]) > raja) == yli:
				jaa.append_array([idx[t], idx[t + 1], idx[t + 2]])
		idx = jaa

	## Lähin kohta pinnalla: [paikka, kolmion normaali ulospäin (suunnan puolelle), kolmio].
	func lahin(p: Vector3, suunta: Vector3, kolmiot: PackedInt32Array) -> Array:
		var pie := INF
		var out: Array = []
		for t in kolmiot:
			var a := v[idx[t]]
			if p.distance_squared_to(a) > 0.0016:
				continue
			var b := v[idx[t + 1]]
			var c := v[idx[t + 2]]
			var n := (b - a).cross(c - a).normalized()
			var l := p - n * (p - a).dot(n)
			var q := Geometry3D.get_triangle_barycentric_coords(l, a, b, c)
			if minf(q.x, minf(q.y, q.z)) < 0.0:
				var r := INF
				var k := l
				for e: Array in [[a, b], [b, c], [c, a]]:
					var s := Geometry3D.get_closest_point_to_segment(l, e[0], e[1])
					if s.distance_squared_to(l) < r:
						r = s.distance_squared_to(l)
						k = s
				l = k
			if p.distance_squared_to(l) < pie:
				pie = p.distance_squared_to(l)
				out = [l, n if n.dot(suunta) > 0.0 else -n, t]
		return out

	## Luupainot pinnan kohdassa (kolmion kulmista) sanakirjana.
	func pinnan_paino(p: Vector3, t: int) -> Dictionary:
		var q := Geometry3D.get_triangle_barycentric_coords(p, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
		var d := {}
		for e in 3:
			for j in per:
				var w := bw[idx[t + e] * per + j] * clampf(q[e], 0.0, 1.0)
				if w > 0.0:
					d[bi[idx[t + e] * per + j]] = float(d.get(bi[idx[t + e] * per + j], 0.0)) + w
		return d

	## Siirtää kolmioiden pisteet asentoon m (sidontaluu -> matriisi).
	func asentoon(kolmiot: PackedInt32Array, m: Array[Transform3D]) -> void:
		var tehty := {}
		for t in kolmiot:
			for e in 3:
				var i := idx[t + e]
				if tehty.has(i):
					continue
				tehty[i] = true
				var s := Vector3.ZERO
				for j in per:
					if bw[i * per + j] > 0.0:
						s += (m[bi[i * per + j]] * v[i]) * bw[i * per + j]
				v[i] = s

	func kolmiot(alue: AABB) -> PackedInt32Array:
		var out := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if alue.has_point(v[idx[t]]) or alue.has_point(v[idx[t + 1]]) or alue.has_point(v[idx[t + 2]]):
				out.append(t)
		return out


## Kuperan verhon säde keskipisteestä suuntaan (sin a, cos a) = (x, z).
static func _sateet(pts: PackedVector2Array, keski: Vector2, n: int) -> PackedFloat32Array:
	var hull := Geometry2D.convex_hull(pts)
	var out := PackedFloat32Array()
	for k in n:
		var d := Vector2(sin(TAU * k / n), cos(TAU * k / n))
		var r := 0.0
		for i in hull.size() - 1:
			var o: Variant = Geometry2D.segment_intersects_segment(keski, keski + d * 0.6, hull[i], hull[i + 1])
			if o != null:
				r = maxf(r, ((o as Vector2) - keski).length())
		out.append(r)
	return out


## Renkaan painot (sanakirjat luu -> paino) tasoitettuna naapureiden kanssa.
static func _tasoita(painot: Array, kierroksia: int) -> Array:
	var n := painot.size()
	for kierros in kierroksia:
		var uusi: Array = []
		for l in n:
			var d := {}
			for e: Array in [[posmod(l - 1, n), 0.25], [l, 0.5], [(l + 1) % n, 0.25]]:
				for b in painot[e[0]]:
					d[b] = float(d.get(b, 0.0)) + float(painot[e[0]][b]) * float(e[1])
			uusi.append(d)
		painot = uusi
	return painot


static func _nahkamat(vari: Color) -> ShaderMaterial:
	var avain := "nahka" + vari.to_html()
	if not Lukko.on(_matit, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pentin_nahka.gdshader")
		m.set_shader_parameter("nahka", vari)
		m.set_shader_parameter("tumma", Color(vari.r * 0.35, vari.g * 0.32, vari.b * 0.36))
		m.set_shader_parameter("kuvio", load("res://assets/characters/pentin_kuvio.png"))
		Lukko.aseta(_matit, avain, m)
	return Lukko.hae(_matit, avain)


static func kultamat() -> StandardMaterial3D:
	if not Lukko.on(_matit, "kulta"):
		var m := StandardMaterial3D.new()
		m.albedo_color = KULTA
		m.metallic = 0.95
		m.roughness = 0.2
		Lukko.aseta(_matit, "kulta", m)
	return Lukko.hae(_matit, "kulta")


static func _liita(c: Node3D, nimi: String, mesh: ArrayMesh) -> MeshInstance3D:
	var body: MeshInstance3D = c.body_mi
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = mesh
	mi.skin = body.skin
	mi.transform = body.transform
	c.skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(c.skeleton)
	return mi


## Vyö ja bootsit. housut ja kenka = näkyvät MPFB-osat (voivat olla null: silloin osa jää pois). Kutsu ennen kuin housujen
## verkko vaihtuu kopioon (asu.gd), jotta välimuistin avain pysyy samana.
static func pue(c: Node3D, housut: MeshInstance3D, kenka: MeshInstance3D, look: Dictionary) -> void:
	var body: MeshInstance3D = c.body_mi
	if body == null or body.mesh == null or housut == null or housut.mesh == null:
		return
	var nahka: Color = look.get("belt_col", Color(0.37, 0.205, 0.09))
	var saapas: Color = look.get("shoes", Color(0.37, 0.205, 0.09))
	var avain := "%s/%s" % [c.get("_mpfb_kind"), nahka.to_html()]
	if not Lukko.on(_cache, avain + "/vyo"):
		Lukko.aseta(_cache, avain + "/vyo", _vyo(Lahde.new(housut, body), Lahde.new(body, body), _nahkamat(nahka), look.get("pants", Color(0.2, 0.26, 0.4))))
	_liita(c, "PentinVyo", Lukko.hae(_cache, avain + "/vyo"))
	# Kumisaappaat (Looks.boots) tai paljaat jalat: ei bootseja.
	if kenka == null or look.get("shoe", "") != "saapas" or not String(kenka.name).ends_with("shoes01"):
		return
	avain = "%s/%s" % [c.get("_mpfb_kind"), saapas.to_html()]
	if not Lukko.on(_cache, avain + "/bootsit"):
		Lukko.aseta(_cache, avain + "/bootsit", _bootsit(Lahde.new(kenka, body), Lahde.new(housut, body), _nahkamat(saapas)))
	_liita(c, "PentinBootsit", Lukko.hae(_cache, avain + "/bootsit"))
	kenka.visible = false


# --- Bootsit ---

## Varren suun korkeus kulmassa th (0 = eteen): korkein sivusaumassa, lovi edessä ja takana (pentin_kuvio.py suu).
static func _suu(a: float) -> float:
	return SUU - NOTKO * pow(1.0 - a, 1.5)


## 0 = edessä tai takana keskellä, 1 = sivusauma.
static func _taite(th: float) -> float:
	return 1.0 - absf(absf(wrapf(th, -PI, PI)) - PI * 0.5) / (PI * 0.5)


static func _bootsit(kenka: Lahde, housut: Lahde, mat: Material) -> ArrayMesh:
	var k := Verkko.new()
	for i in kenka.v.size():
		kenka.y0.append(kenka.v[i].y)
		kenka.v[i] = _muoto(kenka.v[i])
	var kaikki := kenka.idx
	kenka.kappaleet(0.15, false)  # terä
	_tera(k, kenka)
	var tera := kenka.idx
	kenka.idx = kaikki
	kenka.kappaleet(0.15, true)  # sukka: bootsin varsi tehdään sen ympärille, joten terä jää varren päälle kuten oikeassa bootsissa
	for s: float in [1.0, -1.0]:
		_varsi(k, kenka, housut, s, tera)
		_korko(k, kenka, s)
	var m := ArrayMesh.new()
	k.lisaa(m, mat)
	return m


## Terän yläreuna nilkan ympäri: joka kulmassa keskikohdasta ke (x, z) katsottuna korkein kohta terän särmistä.
static func _teran_reuna(kenka: Lahde, tera: PackedInt32Array, s: float, ke: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N_VARSI)
	out.fill(Vector3(0, -INF, 0))
	for t in range(0, tera.size(), 3):
		for e in 3:
			var a := kenka.v[tera[t + e]]
			var b := kenka.v[tera[t + (e + 1) % 3]]
			if a.x * s < 0.0 or minf(a.y, b.y) < 0.055:
				continue
			var ka := Vector2(a.z - ke.y, a.x - ke.x).angle() / TAU * N_VARSI
			var kb := Vector2(b.z - ke.y, b.x - ke.x).angle() / TAU * N_VARSI
			if absf(kb - ka) > N_VARSI * 0.5:
				kb += N_VARSI * signf(ka - kb)
			if absf(kb - ka) < 0.0001:
				continue
			for i in range(ceili(minf(ka, kb)), floori(maxf(ka, kb)) + 1):
				var p := a.lerp(b, (i - ka) / (kb - ka))
				if p.y > out[posmod(i, N_VARSI)].y:
					out[posmod(i, N_VARSI)] = p
	return out


static func _varsi(k: Verkko, kenka: Lahde, housut: Lahde, s: float, tera: PackedInt32Array) -> void:
	# Säteet korkeuksittain: kengän varsi ja housut sisällä, sentin välein.
	const Y0 := 0.071
	const DY := 0.011
	var tasoja := 30
	var keskit: Array = []
	var sateet: Array = []
	for t in tasoja:
		var y := Y0 + DY * t
		var pts := kenka.leikkaus(y, s) if y < 0.212 else housut.leikkaus(y, s)
		if y > 0.19 and y < 0.235:
			pts.append_array(housut.leikkaus(0.235, s))
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		keskit.append((lo + hi) * 0.5)
		sateet.append(pts)
	# Keskiviiva suoristetaan (varsi on jäykkä putki), säteet mitataan siitä.
	var k0: Vector2 = keskit[2]
	var k1: Vector2 = keskit[tasoja - 3]
	var r: Array = []
	for t in tasoja:
		keskit[t] = k0.lerp(k1, clampf((t - 2.0) / (tasoja - 5.0), -0.1, 1.1))
		var rs := _sateet(sateet[t], keskit[t], N_VARSI)
		var y := Y0 + DY * t
		var vara := 0.0004 + 0.002 * smoothstep(0.1, 0.125, y) + 0.0051 * smoothstep(0.12, 0.34, y)
		for i in N_VARSI:
			rs[i] += vara
		r.append(rs)
	for kierros in 14:  # pystysuunnassa pehmeäksi, ei koskaan sisemmäs
		var uusi: Array = []
		for t in tasoja:
			var rs := PackedFloat32Array()
			for i in N_VARSI:
				var ka: float = ((r[maxi(t - 1, 0)] as PackedFloat32Array)[i] + (r[t] as PackedFloat32Array)[i] * 2.0 + (r[mini(t + 1, tasoja - 1)] as PackedFloat32Array)[i]) * 0.25
				rs.append(maxf(ka, (r[t] as PackedFloat32Array)[i]))
			uusi.append(rs)
		r = uusi
	var paikka := func(i: int, y: float, ulos: float) -> Vector3:
		var ty := clampf((y - Y0) / DY, 0.0, tasoja - 1.001)
		var t := int(ty)
		var f := ty - t
		var ke: Vector2 = (keskit[t] as Vector2).lerp(keskit[t + 1], f)
		var rr := lerpf((r[t] as PackedFloat32Array)[i % N_VARSI], (r[t + 1] as PackedFloat32Array)[i % N_VARSI], f) + ulos
		# Nilkan taipeessa nahka on poimuilla.
		var th := TAU * i / N_VARSI
		rr += 0.0011 * sin(y * 330.0 + 1.3 * cos(th)) * smoothstep(0.112, 0.128, y) * smoothstep(0.182, 0.16, y) * (0.5 + 0.5 * cos(th))
		return Vector3(ke.x + sin(th) * rr, y, ke.y + cos(th) * rr)
	# Luupainot: nilkassa kengän pisteistä (kahdeksassa suunnassa, välit liukuen), ylempänä pelkkä säären luu (jäykkä varsi).
	housut.rajaa(AABB(Vector3(-0.2 if s < 0.0 else 0.0, 0.2, -0.2), Vector3(0.2, 0.2, 0.4)))
	kenka.rajaa(AABB(Vector3(-0.2 if s < 0.0 else 0.0, 0.07, -0.2), Vector3(0.2, 0.05, 0.4)))
	var saari := housut.paino(Vector3(0.12 * s, 0.33, -0.02), 1)
	var nilkka: Array = []
	for q in 8:
		nilkka.append(kenka.paino(paikka.call(q * N_VARSI / 8, 0.095, 0.0), 5))
	var kaari := func(p: Vector3, i: int) -> Array:
		var w := smoothstep(0.2, 0.1, p.y)
		if w <= 0.0:
			return [saari[0], 1.0]
		var su := {saari[0]: 1.0 - w}
		var u := float(i) / N_VARSI * 8.0
		for e: Array in [[int(u) % 8, 1.0 - u + floorf(u)], [(int(u) + 1) % 8, u - floorf(u)]]:
			var q: Array = nilkka[e[0]]
			for j in range(0, q.size(), 2):
				su[q[j]] = float(su.get(q[j], 0.0)) + float(q[j + 1]) * w * float(e[1])
		return Lahde._tiivis(su)
	var ylin := func(i: int) -> float: return _suu(_taite(TAU * i / N_VARSI))
	var alin := func(i: int) -> float:
		var th := TAU * i / N_VARSI
		return 0.073 + 0.012 * maxf(cos(th), 0.0)  # terän sisällä
	var rivit: Array = []
	for j in M_VARSI + 1:
		var rv: Array = []
		for i in N_VARSI + 1:
			var y := lerpf(alin.call(i), ylin.call(i), float(j) / M_VARSI)
			var p: Vector3 = paikka.call(i, y, 0.0)
			var a := _taite(TAU * i / N_VARSI)
			rv.append(k.piste(p, kaari.call(p, i), 0.0, Vector2(8.0 + a * VX * MM, 8.0 + (YB - y) * MM) / ATLAS, 1))
		rivit.append(rv)
	for j in M_VARSI:
		for i in N_VARSI:
			k.nelio(rivit[j][i], rivit[j][i + 1], rivit[j + 1][i + 1], rivit[j + 1][i])
	# Suun reuna (pyöreä nahkakantti) ja vuori 5 cm alas; alareunassa taite kenkää vasten.
	var ed: Array = rivit[M_VARSI]
	for taso: Array in [[0.0008, 0.0012, 5.0, 2], [0.0016, -0.0011, 5.0, 2], [0.0008, -0.0032, 5.0, 2], [0.0, -0.0034, 5.0, 2], [0.0, -0.0034, 2.0, 3], [-0.05, -0.0030, 2.0, 3]]:
		var rv: Array = []
		for i in N_VARSI + 1:
			var p: Vector3 = paikka.call(i, float(ylin.call(i)) + minf(float(taso[0]), 0.0), float(taso[1]))
			p.y += maxf(float(taso[0]), 0.0)
			rv.append(k.piste(p, [saari[0], 1.0], taso[2], Vector2.ZERO, taso[3]))
		if int(k.ryhma[rv[0]]) == int(k.ryhma[ed[0]]) or ed == rivit[M_VARSI]:
			for i in N_VARSI:
				k.nelio(ed[i], ed[i + 1], rv[i + 1], rv[i])
		ed = rv
	# Terän suun reunus: kaistale terän yläreunasta ylöspäin varteen, ettei väliin jää aukkoa.
	var reuna := _teran_reuna(kenka, tera, s, keskit[1])
	var sis: Array = []
	for i in N_VARSI + 1:
		var re: Vector3 = reuna[i % N_VARSI]
		var ke: Vector3 = paikka.call(i, re.y + 0.0035, -0.0008)
		sis.append([k.piste(re, kaari.call(re, i), 6.0, Vector2.ZERO, 6), k.piste(ke, kaari.call(re, i), 6.0, Vector2.ZERO, 6)])
	for i in N_VARSI:
		k.nelio(sis[i][0], sis[i + 1][0], sis[i + 1][1], sis[i][1])
	var ala: Array = []
	for i in N_VARSI + 1:
		var p: Vector3 = paikka.call(i, alin.call(i), -0.0035)
		ala.append(k.piste(p, kaari.call(p, i), 5.0, Vector2.ZERO, 4))
	var ylareuna: Array = []
	for i in N_VARSI + 1:
		var p: Vector3 = paikka.call(i, alin.call(i), 0.0)
		ylareuna.append(k.piste(p, kaari.call(p, i), 5.0, Vector2.ZERO, 4))
	for i in N_VARSI:
		k.nelio(ala[i], ala[i + 1], ylareuna[i + 1], ylareuna[i])


## Kengän pisteen uusi paikka: suippo kärki, matala kärkiosa ja kannassa nouseva pohja (koron tila).
static func _muoto(p: Vector3) -> Vector3:
	var s := signf(p.x)
	var t := clampf((p.z - 0.09) / 0.117, 0.0, 1.0)
	var ax := lerpf(0.112, 0.103, smoothstep(0.05, 0.24, p.z + 0.034 * t * t))
	var dx := (absf(p.x) - 0.11) * (1.0 - 0.47 * pow(t, 1.3))
	var y := p.y * (1.0 - 0.28 * t) + 0.006 * t * t
	var nousu := 0.026 * smoothstep(0.075, -0.015, p.z)
	if p.y < 0.1:
		y += nousu * (1.0 - clampf((p.y + 0.0115) / 0.1115, 0.0, 1.0))
	return Vector3(s * (ax + dx), y, p.z + 0.034 * t * t)


static func _tera(k: Verkko, kenka: Lahde) -> void:
	var alku := k.v.size()
	for i in kenka.v.size():
		var w: Array = []
		for j in kenka.per:
			w.append_array([kenka.bi[i * kenka.per + j], kenka.bw[i * kenka.per + j]])
		k.piste(kenka.v[i], w, 1.0, Vector2.ZERO, 0, kenka.y0[i])
	for i in kenka.idx:
		k.idx.append(alku + i)


## Vino korko: D:n muotoinen, kapenee alaspäin ja etenee eteen.
static func _korko(k: Verkko, kenka: Lahde, s: float) -> void:
	var lahto: Array = []
	var n := 28
	for i in n:
		var f := float(i) / n
		var q := Vector2.ZERO
		if f < 0.72:  # takakaari sivulta sivulle
			var a := PI * (f / 0.72)
			q = Vector2(cos(a) * 0.0365, -0.032 - sin(a) * 0.0405)
		else:  # etureuna hieman kovera
			var u := (f - 0.72) / 0.28
			q = Vector2(lerpf(-0.0365, 0.0365, u), -0.032 + 0.034 * minf(1.0, minf(u, 1.0 - u) * 6.0) - 0.004 * sin(PI * u))
		lahto.append(q)
	kenka.rajaa(AABB(Vector3(-0.2 if s < 0.0 else 0.0, -0.05, -0.2), Vector3(0.2, 0.09, 0.2)))
	var paino := kenka.paino(Vector3(s * 0.1125, 0.01, -0.035), 8)  # korko on jäykkä
	# Pohja 3 mm loaferin pohjaa ylempänä: Idle-asennossa oikea kantapää on kallellaan, ja korko painuisi muuten lattiaan.
	var tasot := [[0.0185, 1.0, 0.0], [0.005, 0.93, 0.003], [-0.0065, 0.87, 0.006], [-0.0085, 0.85, 0.0062]]
	var ed: Array = []
	for tj in tasot.size():
		var ta: Array = tasot[tj]
		var rv: Array = []
		for i in n + 1:
			var q: Vector2 = lahto[i % n]
			var p := Vector3(s * 0.1125 + q.x * float(ta[1]), ta[0], -0.032 + (q.y + 0.032) * float(ta[1]) + float(ta[2]))
			rv.append(k.piste(p, paino, 3.0, Vector2.ZERO, 10))
		if tj > 0:
			for i in n:
				k.nelio(rv[i], rv[i + 1], ed[i + 1], ed[i])
		ed = rv
	var keski := k.piste(Vector3(s * 0.1125, -0.0085, -0.03), paino, 3.0, Vector2.ZERO, 11)
	for i in n:
		k.idx.append_array([keski, ed[i], ed[i + 1]])


# --- Vyö ---

## solki = oma soljen tekijä (porukan_asu.gd); ilman sitä edessä on Pentin iso soikea kultasolki.
static func _vyo(housut: Lahde, runko: Lahde, nahka: Material, farkku: Color, solki := Callable()) -> ArrayMesh:
	var yla := -INF
	for p in housut.v:
		yla = maxf(yla, p.y)
	var y0 := yla - VYO_ALLA
	var keski := Vector2(0.0, 0.045)
	var hs := [-VYO_LEV * 0.5, 0.0, VYO_LEV * 0.5]
	const NK := 180
	var r: Array = []
	for h: float in hs:
		var pts := housut.leikkaus(y0 + h)
		pts.append_array(housut.leikkaus(y0 + h * 0.6))
		r.append(_sateet(pts, keski, NK))
	var pinta := func(th: float, h: float, ulos: float) -> Vector3:
		var ki := fposmod(th / TAU, 1.0) * NK
		var i := int(ki) % NK
		var f := ki - floorf(ki)
		var hf := clampf((h / VYO_LEV + 0.5) * 2.0, 0.0, 2.0)
		var a := mini(int(hf), 1)
		var ra := lerpf((r[a] as PackedFloat32Array)[i], (r[a] as PackedFloat32Array)[(i + 1) % NK], f)
		var rb := lerpf((r[a + 1] as PackedFloat32Array)[i], (r[a + 1] as PackedFloat32Array)[(i + 1) % NK], f)
		var rr := lerpf(ra, rb, hf - a) + ulos
		return Vector3(keski.x + sin(th) * rr, y0 + h, keski.y + cos(th) * rr)
	# Pituussuunta kaaren pituuden mukaan: kuvio ei veny vatsan kohdalla.
	var matka := PackedFloat32Array([0.0])
	for i in NK:
		matka.append(matka[-1] + (pinta.call(TAU * (i + 1) / NK, 0.0, 0.0) as Vector3).distance_to(pinta.call(TAU * i / NK, 0.0, 0.0)))
	var kulma := func(u: float) -> float:
		var tavoite := u * matka[-1]
		for i in NK:
			if matka[i + 1] >= tavoite:
				return TAU * (i + (tavoite - matka[i]) / maxf(matka[i + 1] - matka[i], 0.00001)) / NK
		return TAU
	var k := Verkko.new()
	housut.rajaa(AABB(Vector3(-0.4, y0 - 0.06, -0.4), Vector3(0.8, 0.12, 0.9)))
	# Painot kehältä 60 kohdasta, tasoitettuna: vyö on yhtenäinen nahka eikä aaltoile housujen pisteiden mukana.
	const NP := 60
	var painot: Array = []  # ala- ja yläreuna erikseen: kyykyssä housujen vyötärö kiertyy
	for h: float in [-0.017, 0.017]:
		var rengas: Array = []
		for i in NP:
			var d := {}
			var q := housut.paino(pinta.call(TAU * i / NP, h, 0.0), 4)
			for e in range(0, q.size(), 2):
				d[q[e]] = q[e + 1]
			rengas.append(d)
		painot.append(_tasoita(rengas, 1))
	var paino := func(th: float, h: float) -> Array:
		var u := fposmod(th / TAU, 1.0) * NP
		var f := clampf(h / 0.034 + 0.5, 0.0, 1.0)
		var d := {}
		for e: Array in [[0, int(u) % NP, (1.0 - u + floorf(u)) * (1.0 - f)], [0, (int(u) + 1) % NP, (u - floorf(u)) * (1.0 - f)],
				[1, int(u) % NP, (1.0 - u + floorf(u)) * f], [1, (int(u) + 1) % NP, (u - floorf(u)) * f]]:
			var w: Dictionary = painot[e[0]][e[1]]
			for b in w:
				d[b] = float(d.get(b, 0.0)) + float(w[b]) * float(e[2])
		return Lahde._tiivis(d)
	const PAKS := 0.0034
	# Rivit ulkopinnassa alhaalta ylös (reunat pyöristetty) ja sisäreunat.
	var profiili := [[-0.5, 0.0006, 2], [-0.5, PAKS * 0.6, 1], [-0.47, PAKS, 1], [0.0, PAKS, 1], [0.47, PAKS, 1], [0.5, PAKS * 0.6, 1], [0.5, 0.0006, 2]]
	for pala in VYO_PALOJA:
		var ed: Array = []
		for i in N_PALA + 1:
			var u := (pala + float(i) / N_PALA) / VYO_PALOJA
			var th: float = kulma.call(u)
			var sar: Array = []
			for pr: Array in profiili:
				var h := float(pr[0]) * VYO_LEV
				var kv := Vector2(646.0 + 360.0 * i / N_PALA, 20.0 + (0.5 - float(pr[0])) * VYO_LEV * MM) / ATLAS
				sar.append(k.piste(pinta.call(th, h, pr[1]), paino.call(th, h), 0.0, kv, 1))
			if i > 0:
				for j in profiili.size() - 1:
					k.nelio(ed[j], sar[j], sar[j + 1], ed[j + 1])
			ed = sar
	# Vyölenkit farkkukankaasta. Vyön alapuolella lenkin pää on housujen pinnassa (vatsan alla kapeampi kuin vyön kohdalla).
	var kk := Verkko.new()
	var alla := _sateet(housut.leikkaus(y0 - 0.0275), keski, NK)
	for a: float in [38.0, 100.0, 180.0, 260.0, 322.0]:
		var th0 := deg_to_rad(a)
		var ed2: Array = []
		for e: Array in [[-0.0275, 0.0004], [-0.0262, 0.0013], [-0.0215, 0.0021], [-0.0188, PAKS + 0.0011], [-0.016, PAKS + 0.0018], [0.0, PAKS + 0.0021], [0.019, PAKS + 0.0019], [0.0215, PAKS * 0.5], [0.0225, 0.0004]]:
			var rv: Array = []
			for w: Array in [[-0.0072, 0.0], [-0.0068, 1.0], [0.0068, 1.0], [0.0072, 0.0]]:
				var h := float(e[0])
				var th := th0 + float(w[0]) / 0.17
				var p: Vector3 = pinta.call(th, clampf(h, -0.019, 0.019), float(e[1]) * float(w[1]) if absf(h) > 0.019 else lerpf(PAKS, float(e[1]), float(w[1])))
				p.y = y0 + h
				if h < -0.02:
					var ra := alla[posmod(roundi(th / TAU * NK), NK)] + float(e[1]) * float(w[1])
					var pa := Vector3(keski.x + sin(th) * ra, y0 + h, keski.y + cos(th) * ra)
					p = p.lerp(pa, clampf((-0.019 - h) / 0.005, 0.0, 1.0))
				rv.append(kk.piste(p, paino.call(th0, clampf(h, -0.019, 0.019)), 0.0, Vector2.ZERO, 1))
			if not ed2.is_empty():
				for i in 3:
					kk.nelio(ed2[i], ed2[i + 1], rv[i + 1], rv[i])
			ed2 = rv
	if solki.is_valid():
		solki.call(pinta, paino, y0, PAKS)
	else:
		_solki(k, pinta, paino, housut, runko, y0, PAKS)
	var m := ArrayMesh.new()
	k.lisaa(m, nahka)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(farkku.r * 0.92, farkku.g * 0.92, farkku.b * 0.92)
	fm.roughness = 0.95
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	kk.lisaa(m, fm)
	return m


## Solki vyön päällä edessä: kupera soikio, joka kaartuu vatsan mukaan ja kallistuu vyön pinnan suuntaan.
static func _solki(k: Verkko, pinta: Callable, paino: Callable, housut: Lahde, runko: Lahde, y0: float, paks: float) -> void:
	var ala: Vector3 = pinta.call(0.0, -VYO_LEV * 0.5, paks)
	var yla: Vector3 = pinta.call(0.0, VYO_LEV * 0.5, paks)
	var ylos := (yla - ala).normalized()
	var ulos := Vector3.RIGHT.cross(ylos).normalized()
	if ulos.z < 0.0:
		ulos = -ulos
	var o := (ala + yla) * 0.5
	var sivu: Vector3 = pinta.call(0.24, 0.0, paks)
	var kaare := (o.z - sivu.z) / maxf(sivu.x * sivu.x, 0.0001) * 0.8  # vatsan kaarevuus
	var kohta := func(q: Vector2, kork: float) -> Vector3:
		return o + Vector3.RIGHT * q.x + ylos * q.y + ulos * (kork - kaare * q.x * q.x)
	# Nosto: solki ei saa painua housuihin eikä vatsaan.
	var nosto := 0.0
	for l: Lahde in [housut, runko]:
		for p in l.v:
			var d := p - o
			var q := Vector2(d.x, d.dot(ylos))
			if d.z > -0.05 and (q / SOLKI).length() < 1.05:
				nosto = maxf(nosto, d.dot(ulos) + kaare * q.x * q.x)
	nosto += 0.0012
	var w: Array = paino.call(0.0, 0.0)
	var rivit: Array = []
	var prof := [[1.0, 0.0, 21], [1.0, 0.0026, 21], [0.985, 0.0036, 20], [0.93, 0.004, 20], [0.8, 0.0046, 20], [0.55, 0.0056, 20], [0.28, 0.0062, 20]]
	for pr: Array in prof:
		var rv: Array = []
		for i in 49:
			var a := TAU * i / 48.0
			var q := Vector2(sin(a), cos(a)) * SOLKI * float(pr[0])
			rv.append(k.piste(kohta.call(q, nosto + float(pr[1])), w, 4.0, Vector2(930.0 + q.x * MM * 2.0, 440.0 - q.y * MM * 2.0) / ATLAS, pr[2]))
		if not rivit.is_empty():
			var ed: Array = rivit[-1]
			for i in 48:
				k.nelio(rv[i], rv[i + 1], ed[i + 1], ed[i])
		rivit.append(rv)
	var keski := k.piste(kohta.call(Vector2.ZERO, nosto + 0.0064), w, 4.0, Vector2(930.0, 440.0) / ATLAS, 20)
	for i in 48:
		k.idx.append_array([keski, rivit[-1][i], rivit[-1][i + 1]])


# --- Korut (vain Pentti) ---

## Ketjun reitti (rungon verkon avaruus, hahmon vasen puoli): ensin edessä (x, y) rinnalta kaulalle, sitten kaulan ympäri
## (kulma eteenpäin katsoen, y) niskaan. Korkeudet on sovitettu liivin kaula-aukkoon (amatoori_asu.gd _avoliivi_f): ketju kulkee ihon
## päällä aukossa eikä käy liivin alla.
const KETJU_ETU := [Vector2(0.0, 1.350), Vector2(0.010, 1.353), Vector2(0.021, 1.368), Vector2(0.029, 1.390), Vector2(0.034, 1.415),
	Vector2(0.038, 1.440), Vector2(0.041, 1.462), Vector2(0.045, 1.482)]
const KETJU_TAKA := [Vector2(48, 1.501), Vector2(62, 1.516), Vector2(76, 1.529), Vector2(90, 1.536), Vector2(105, 1.539), Vector2(120, 1.535),
	Vector2(135, 1.527), Vector2(150, 1.518), Vector2(165, 1.511), Vector2(180, 1.509)]
const LENKKI := Vector2(0.0054, 0.0038)  # lenkin puolipituus ja -leveys
const LANKA := 0.00125
const LENKKI_VALI := 0.0066


static func korut(c: Node3D) -> void:
	var body: MeshInstance3D = c.body_mi
	if body == null or body.mesh == null:
		return
	var avain := "%s/ketju" % c.get("_mpfb_kind")
	if not Lukko.on(_cache, avain):
		Lukko.aseta(_cache, avain, _ketju(Lahde.new(body, body), _seisoo(c)))
	_liita(c, "PentinKetju", Lukko.hae(_cache, avain))
	for lr: String in ["_l", "_r"]:
		var pr: Dictionary = Rannekello.profiili(c, lr)
		if not pr.is_empty():
			var koru := Rannekello._attach(c, lr, _kello(pr.r) if lr == "_l" else _ranneketju(pr.r), pr.frame)
			koru.get_parent().name = "PentinKello" if lr == "_l" else "PentinRanneketju"
	_sormus(c, "ring", "_r", true)
	_sormus(c, "pinky", "_l", false)


## Soikea lenkki: lanka kiertää soikion; t = ketjun suunta, n = ihosta ulos, kierto = lenkin kallistus suunnan ympäri.
static func _lenkki(k: Verkko, o: Vector3, t: Vector3, n: Vector3, kierto: float, w: Array, mitta := 1.0, ryhma := 0) -> void:
	var sivu := n.cross(t).normalized()
	var taso := sivu.rotated(t, kierto)
	var ylos := t.cross(taso).normalized()
	const A := 14
	const P := 6
	var alku := k.v.size()
	for i in A:
		var a := TAU * i / A
		var suunta := (t * cos(a) * LENKKI.y + taso * sin(a) * LENKKI.x).normalized()  # soikion normaali
		var keski := o + (t * cos(a) * LENKKI.x + taso * sin(a) * LENKKI.y) * mitta
		for j in P:
			var b := TAU * j / P
			k.piste(keski + (suunta * cos(b) + ylos * sin(b)) * LANKA * mitta, w, 0.0, Vector2.ZERO, ryhma)
	for i in A:
		for j in P:
			var i1 := (i + 1) % A
			var j1 := (j + 1) % P
			k.nelio(alku + i * P + j, alku + i1 * P + j, alku + i1 * P + j1, alku + i * P + j1)


## Sidontaluiden matriisit seisoma-animaatiossa suoraan animaation raidoista (hahmon tilaan ei kosketa).
static func _seisoo(c: Node3D) -> Array[Transform3D]:
	var sk: Skeleton3D = c.skeleton
	var asennot: Array[Transform3D] = []
	for b in sk.get_bone_count():
		asennot.append(sk.get_bone_rest(b))
	if c.anim != null and c.anim.has_animation("Idle"):
		var a: Animation = c.anim.get_animation("Idle")
		for r in a.get_track_count():
			var b := sk.find_bone(a.track_get_path(r).get_concatenated_subnames())
			if b < 0 or a.track_get_key_count(r) == 0:
				continue
			if a.track_get_type(r) == Animation.TYPE_ROTATION_3D:
				asennot[b].basis = Basis(a.rotation_track_interpolate(r, 0.4)).scaled(asennot[b].basis.get_scale())
			elif a.track_get_type(r) == Animation.TYPE_POSITION_3D:
				asennot[b].origin = a.position_track_interpolate(r, 0.4)
	var maailma: Array[Transform3D] = []
	for b in sk.get_bone_count():
		var v := sk.get_bone_parent(b)
		maailma.append(asennot[b] if v < 0 else maailma[v] * asennot[b])
	var m: Array[Transform3D] = []
	var skin: Skin = c.body_mi.skin
	for b in skin.get_bind_count():
		var nimi := skin.get_bind_name(b)
		m.append(maailma[sk.find_bone(nimi) if nimi != &"" else skin.get_bind_bone(b)] * skin.get_bind_pose(b))
	return m


## Ketju ja riipus. Reitti määrätään lepoasennossa, mutta ketju lasketaan iholle seisoma-asennossa (m): kädet alhaalla hartian iho
## liikkuu lepoasennosta lähes sentin, ja lepoasentoon tehty ketju uppoaisi siihen. Valmiit lenkit viedään takaisin lepoasentoon.
static func _ketju(runko: Lahde, m: Array[Transform3D]) -> ArrayMesh:
	var ylarinta := runko.kolmiot(AABB(Vector3(-0.16, 1.28, -0.12), Vector3(0.32, 0.31, 0.4)))
	var iho := func(q: Vector2, edessa: bool) -> Array:
		if edessa:
			return runko.osuma(Vector3(q.x, q.y, 0.0), Vector3(0, 0, 1), ylarinta)
		var a := deg_to_rad(q.x)
		return runko.osuma(Vector3(0.0, q.y, 0.014), Vector3(sin(a), 0.0, cos(a)), ylarinta)
	# Vasen puoli edestä niskaan, sitten oikea peilikuvana takaisin.
	var pist: Array = []
	for q: Vector2 in KETJU_ETU:
		pist.append(iho.call(q, true))
	for q: Vector2 in KETJU_TAKA:
		pist.append(iho.call(q, false))
	var lepo: Array = []
	for q: Array in pist:
		if not q.is_empty():
			lepo.append(q)
	for i in range(lepo.size() - 2, 0, -1):
		var o: Vector3 = lepo[i][0]
		var n: Vector3 = lepo[i][1]
		lepo.append([Vector3(-o.x, o.y, o.z), Vector3(-n.x, n.y, n.z)])
	# Samat ihon kohdat seisoma-asennossa.
	var matriisi := func(d: Dictionary) -> Transform3D:
		var t := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
		var yht := 0.0
		for b in d:
			yht += float(d[b])
		for b in d:
			var w: float = d[b] / yht
			t = Transform3D(Basis(t.basis.x + m[b].basis.x * w, t.basis.y + m[b].basis.y * w, t.basis.z + m[b].basis.z * w), t.origin + m[b].origin * w)
		return t
	var rata: Array = []
	for q: Array in lepo:
		var lo: Array = runko.lahin(q[0], q[1], ylarinta)
		var t: Transform3D = matriisi.call(runko.pinnan_paino(lo[0], lo[2]))
		rata.append([t * (lo[0] as Vector3), (t.basis * (q[1] as Vector3)).normalized()])
	var riipus_lepo: Array = runko.osuma(Vector3(0.0, (lepo[0][0] as Vector3).y - 0.0245, 0.0), Vector3(0, 0, 1), ylarinta)
	runko.asentoon(ylarinta, m)
	# Tasavälein käyrää pitkin: lenkkien määrä pyöristetään parilliseksi, jotta vuorottelu sulkeutuu.
	var kpl := rata.size()
	var tih: Array = []
	for i in kpl:
		for e in 8:
			var f := e / 8.0
			var p: Vector3 = (rata[i][0] as Vector3).cubic_interpolate(rata[(i + 1) % kpl][0], rata[posmod(i - 1, kpl)][0], rata[(i + 2) % kpl][0], f)
			var n: Vector3 = (rata[i][1] as Vector3).lerp(rata[(i + 1) % kpl][1], f).normalized()
			# Käyrä oikaisee kaulan ja hartian taitteessa ihon läpi: siirto lähimpään ihon kohtaan.
			var lo: Array = runko.lahin(p, n, ylarinta)
			tih.append([lo[0], (n + (lo[1] as Vector3)).normalized()] if not lo.is_empty() else [p, n])
	var matka := PackedFloat32Array([0.0])
	for i in tih.size():
		matka.append(matka[-1] + (tih[(i + 1) % tih.size()][0] as Vector3).distance_to(tih[i][0]))
	var maara := roundi(matka[-1] / LENKKI_VALI / 2.0) * 2
	var paikat: Array = []
	var painot: Array = []
	var j := 0
	for l in maara:
		var s := matka[-1] * l / maara
		while matka[j + 1] < s:
			j += 1
		var f := (s - matka[j]) / maxf(matka[j + 1] - matka[j], 0.000001)
		var p: Vector3 = (tih[j][0] as Vector3).lerp(tih[(j + 1) % tih.size()][0], f)
		var n: Vector3 = (tih[j][1] as Vector3).lerp(tih[(j + 1) % tih.size()][1], f).normalized()
		var lo: Array = runko.lahin(p, n, ylarinta)
		paikat.append([lo[0], n])
		painot.append(runko.pinnan_paino(lo[0], lo[2]))
	# Painot tasoitetaan ketjua pitkin: kaulan ja solisluun rajalla vierekkäiset lenkit irtoaisivat muuten toisistaan.
	painot = _tasoita(painot, 6)
	var k := Verkko.new()
	for l in maara:
		var t: Vector3 = ((paikat[(l + 1) % maara][0] as Vector3) - (paikat[posmod(l - 1, maara)][0] as Vector3)).normalized()
		var n: Vector3 = paikat[l][1]
		n = (n - t * n.dot(t)).normalized()
		var o: Vector3 = (paikat[l][0] as Vector3) + n * (LANKA + LENKKI.y * 0.62 + 0.0008)
		var w := Lahde._tiivis(painot[l])
		var alku := k.v.size()
		_lenkki(k, o, t, n, deg_to_rad(38.0 if l % 2 == 0 else -38.0), w, 1.0, l)
		var takaisin: Transform3D = (matriisi.call(_sanakirja(w)) as Transform3D).affine_inverse()
		for i in range(alku, k.v.size()):
			k.v[i] = takaisin * k.v[i]
	# Riipus: tähtimitali (liivin napin verkko) alimman lenkin alla.
	var mesh := ArrayMesh.new()
	if riipus_lepo.is_empty():
		k.lisaa(mesh, kultamat())
		return mesh
	var w0 := Lahde._tiivis(painot[0])
	var t0: Transform3D = matriisi.call(_sanakirja(w0))
	var n0: Vector3 = (t0.basis * ((riipus_lepo[1] as Vector3) + (lepo[0][1] as Vector3) * 0.5) * Vector3(0, 1, 1)).normalized()
	var ylos := (Vector3.UP - n0 * n0.y).normalized()
	var o0: Vector3 = t0 * (riipus_lepo[0] as Vector3) + n0 * 0.0052
	var pois := t0.affine_inverse()
	var alku0 := k.v.size()
	_lenkki(k, o0 + ylos * 0.0185 + n0 * 0.0012, ylos, n0, PI * 0.5, w0, 1.0, 9001)
	for i in range(alku0, k.v.size()):
		k.v[i] = pois * k.v[i]
	k.lisaa(mesh, kultamat())
	var nappi: Array = load("res://scripts/amatoori_asu.gd")._nappi_verkko()
	var kanta := pois.basis * Basis(ylos.cross(n0), n0, -ylos) * Basis.from_scale(Vector3(1.42, 0.75, 1.42))
	var keski := pois * o0
	var r := Verkko.new()
	var nv: PackedVector3Array = nappi[0]
	var nor := PackedVector3Array()
	var normaalit := kanta.inverse().transposed()
	for i in nv.size():
		r.piste(keski + kanta * nv[i], w0)
		nor.append((normaalit * (nappi[1] as PackedVector3Array)[i]).normalized())
	for i in range(0, nv.size(), 3):  # kiertosuunta normaalin mukaan
		var ulkona := (r.v[i + 2] - r.v[i]).cross(r.v[i + 1] - r.v[i]).dot(nor[i] + nor[i + 1] + nor[i + 2]) > 0.0
		r.idx.append_array([i, i + 1, i + 2] if ulkona else [i, i + 2, i + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = r.v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = nappi[2]
	arr[Mesh.ARRAY_BONES] = r.luut
	arr[Mesh.ARRAY_WEIGHTS] = r.painot
	arr[Mesh.ARRAY_INDEX] = r.idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(1, load("res://scripts/amatoori_asu.gd")._kultamateriaali())
	return mesh


static func _sanakirja(w: Array) -> Dictionary:
	var d := {}
	for i in range(0, w.size(), 2):
		d[w[i]] = w[i + 1]
	return d


static func _sylinteri(sade: float, yla: float, korkeus: float, n := 40) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = sade
	m.top_radius = yla
	m.height = korkeus
	m.radial_segments = n
	m.rings = 1
	return m


## Kultainen rannekello: pyöreä kuori, uritettu kehä, samppanjanvärinen taulu, osoittimet 10:10 ja kolmirivinen ranneke.
## Kehys kuten rannekello.gd: Y = ranteen selkä, Z = kohti kättä, 12 on -X-suunnassa.
static func _kello(r: PackedFloat32Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Kello"
	var kulta := kultamat()
	var himmea := Rannekello._mat(Color(0.86, 0.6, 0.22), 0.42, 0.9)
	var y0 := r[0] + Rannekello.GAP + 0.0008
	var lug := PackedVector2Array([Vector2(0.0165, y0 + 0.0028), Vector2(-0.0165, y0 + 0.0028)])
	var nauha: PackedFloat32Array = Rannekello._hull_radii(r, lug)
	for b: Array in [[-0.0062, 0.0052, himmea, 0.0], [0.0, 0.0066, kulta, 0.0005], [0.0062, 0.0052, himmea, 0.0]]:
		var rad := PackedFloat32Array()
		for x in nauha:
			rad.append(x + float(b[3]))
		Rannekello._mi(root, Rannekello._band(rad, b[1], 0.0024, 0.0007, 34), b[2], "Ranneke").position.z = b[0]
	Rannekello._mi(root, _sylinteri(0.0178, 0.0186, 0.0062), himmea, "Kuori").position.y = y0 + 0.0031
	Rannekello._mi(root, _sylinteri(0.0186, 0.0158, 0.0022), kulta, "Keha").position.y = y0 + 0.0073
	for i in 36:  # uritettu kehä
		var a := TAU * i / 36.0
		var ura := Rannekello._mi(root, _laatikko(Vector3(0.0009, 0.0013, 0.0030)), kulta, "Ura")
		ura.position = Vector3(sin(a) * 0.0173, y0 + 0.0078, cos(a) * 0.0173)
		ura.rotation = Vector3(0.0, a, 0.0)
	var taulu := Rannekello._mat(Color(0.93, 0.83, 0.58), 0.35, 0.25)
	taulu.clearcoat_enabled = true
	Rannekello._mi(root, _sylinteri(0.0157, 0.0157, 0.0004), taulu, "Taulu").position.y = y0 + 0.00845
	var musta := Rannekello._mat(Color(0.08, 0.05, 0.03), 0.4)
	for i in 12:
		var a := TAU * i / 12.0
		var pit := 0.0036 if i % 3 == 0 else 0.0022
		var mk := Rannekello._mi(root, _laatikko(Vector3(pit, 0.0003, 0.0012 if i % 3 == 0 else 0.0007)), musta, "Merkki")
		mk.position = Vector3(-cos(a) * (0.0146 - pit * 0.5), y0 + 0.0088, -sin(a) * (0.0146 - pit * 0.5))
		mk.rotation.y = -a
	for o: Array in [[305.0, 0.0078, 0.0013, 0.0091], [60.0, 0.0118, 0.0009, 0.0094]]:  # tunti ja minuutti: 10:10
		var a := deg_to_rad(o[0])
		var os := Rannekello._mi(root, _laatikko(Vector3(o[1], 0.0003, o[2])), musta, "Osoitin")
		os.position = Vector3(-cos(a) * float(o[1]) * 0.45, y0 + float(o[3]), -sin(a) * float(o[1]) * 0.45)
		os.rotation.y = -a
	Rannekello._mi(root, _sylinteri(0.0011, 0.0009, 0.0008, 12), kulta, "Napa").position.y = y0 + 0.0096
	var nuppi := Rannekello._mi(root, _sylinteri(0.0022, 0.0022, 0.0026, 14), kulta, "Nuppi")
	nuppi.position = Vector3(0, y0 + 0.0034, 0.0195)
	nuppi.rotation.x = PI * 0.5
	return root


static func _laatikko(koko: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = koko
	return m


## Paksu kultainen ranneketju löysästi ranteen ympärillä, samat lenkit kuin kaulassa.
static func _ranneketju(r: PackedFloat32Array) -> Node3D:
	var rad: PackedFloat32Array = Rannekello._hull_radii(r, PackedVector2Array())
	var n := rad.size()
	var pist: Array = []
	for i in n:
		var th := TAU * i / n
		pist.append(Vector3(sin(th), cos(th), 0.0) * (rad[i] + 0.0052))
	var keha := 0.0
	for i in n:
		keha += (pist[i] as Vector3).distance_to(pist[(i + 1) % n])
	const MITTA := 1.3
	var maara := roundi(keha / (LENKKI_VALI * MITTA) / 2.0) * 2
	var k := Verkko.new()
	for l in maara:
		var u := float(l) / maara * n
		var i := int(u) % n
		var p: Vector3 = (pist[i] as Vector3).lerp(pist[(i + 1) % n], u - floorf(u))
		var t: Vector3 = ((pist[(i + 2) % n] as Vector3) - (pist[posmod(i - 1, n)] as Vector3)).normalized()
		_lenkki(k, p, t, p.normalized(), deg_to_rad(38.0 if l % 2 == 0 else -38.0), [0, 1.0], MITTA, l)
	var m := ArrayMesh.new()
	k.lisaa(m, kultamat())
	m = _ilman_luita(m)
	var root := Node3D.new()
	root.name = "Koru"
	Rannekello._mi(root, m, kultamat(), "Ketju").position.z = -0.004
	return root


static func _ilman_luita(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	a[Mesh.ARRAY_CUSTOM0] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## Sormus sormen tyviluun keskelle: poikkileikkaus mitataan sormen omista pisteistä. kivi = sinettisormus mustalla kivellä.
static func _sormus(c: Node3D, sormi: String, lr: String, kivi: bool) -> void:
	var body: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	var i1 := sk.find_bone(sormi + "_01" + lr)
	var i2 := sk.find_bone(sormi + "_02" + lr)
	if i1 < 0 or i2 < 0:
		return
	var a := body.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bi.size() / vs.size()
	var omat := {}
	for b in body.skin.get_bind_count():
		var nm := String(body.skin.get_bind_name(b))
		if nm.begins_with(sormi) and nm.ends_with(lr):
			omat[b] = true
	var p1 := sk.get_bone_global_rest(i1).origin
	var p2 := sk.get_bone_global_rest(i2).origin
	var akseli := (p2 - p1).normalized()
	var ylos := (Vector3.UP - akseli * akseli.y).normalized()
	var kehys := Transform3D(Basis(ylos.cross(akseli).normalized(), ylos, akseli), p1.lerp(p2, 0.52))
	var inv := kehys.affine_inverse() * body.transform
	var oma := PackedByteArray()
	oma.resize(vs.size())
	for i in vs.size():
		var paras := 0
		for j in per:
			if bw[i * per + j] > bw[i * per + paras]:
				paras = j
		oma[i] = 1 if omat.has(bi[i * per + paras]) else 0
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var pts := PackedVector2Array()
	for t in range(0, idx.size(), 3):
		if oma[idx[t]] == 0 or oma[idx[t + 1]] == 0 or oma[idx[t + 2]] == 0:
			continue
		var q := [inv * vs[idx[t]], inv * vs[idx[t + 1]], inv * vs[idx[t + 2]]]
		for z: float in [-0.0022, 0.0, 0.0022]:
			for e in 3:
				var u: Vector3 = q[e]
				var w: Vector3 = q[(e + 1) % 3]
				if (u.z < z) != (w.z < z):
					var x := u.lerp(w, (z - u.z) / (w.z - u.z))
					if Vector2(x.x, x.y).length() < 0.02:
						pts.append(Vector2(x.x, x.y))
	if pts.size() < 8:
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var keski := (lo + hi) * 0.5
	var rad := _sateet(pts, keski, Rannekello.N)
	for i in rad.size():
		rad[i] += 0.0003
	var ba := BoneAttachment3D.new()
	ba.bone_name = sormi + "_01" + lr
	ba.name = "PentinSormus" + lr
	sk.add_child(ba)
	var root := Node3D.new()
	root.transform = sk.get_bone_global_rest(i1).affine_inverse() * kehys * Transform3D(Basis(), Vector3(keski.x, keski.y, 0.0))
	ba.add_child(root)
	Rannekello._mi(root, Rannekello._band(rad, 0.0046 if kivi else 0.0038, 0.0013), kultamat(), "Vanne")
	if kivi:
		var y := rad[0] + 0.0010
		var kanta := Rannekello._mi(root, _sylinteri(0.0052, 0.0066, 0.0030, 28), kultamat(), "Kanta")
		kanta.position.y = y + 0.0010
		kanta.scale.z = 0.86
		var kv := Rannekello._mat(Color(0.012, 0.012, 0.016), 0.08)
		kv.clearcoat_enabled = true
		var ki := Rannekello._mi(root, _sylinteri(0.0055, 0.0046, 0.0009, 28), kv, "Kivi")
		ki.position.y = y + 0.0029
		ki.scale.z = 0.86
