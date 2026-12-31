extends RefCounted
## Metsän lähipuiden ja pensaiden mallit (forest.gd): runko juurenniskoineen ja latvus oksakorteista. Oksat ovat valokuvista
## koottuja (assets/puut/oksat.png, tools/luonto/oksat.py), ja jokainen kortti lähtee rungosta tai oksasta kuten oikea oksa.
## Pisteväri: r = varjo (latvuksen sisus ja alaoksat tummempia), g = osuus oksan kärkeen (tuuli heiluttaa kärkiä).
## Normaalit osoittavat latvuksen keskeltä ulos, joten valo piirtää latvuksen muodon eikä yksittäisiä kortteja.
## Lisäksi pensasaidan pinta (hedge_texture), joka piirretään koodista.
const Lukko := preload("res://scripts/lukko.gd")

const OKSAT := "res://assets/puut/oksat.png"
## Oksakuvan ruudut: tyvi vasemmassa reunassa (mänty, kuusi), koivu riippuu yläreunasta, lehvä lähtee ruudun keskeltä.
const MANTY := Rect2(0.0, 0.0, 0.5, 0.5)
const KUUSI: Array[Rect2] = [Rect2(0.5, 0.0, 0.5, 0.25), Rect2(0.5, 0.25, 0.5, 0.25)]
const KOIVU := Rect2(0.0, 0.5, 0.5, 0.5)
const LEHVA := Rect2(0.5, 0.5, 0.5, 0.5)
const LAIKKU_OKSA := Vector2(0.4863, 0.9863)  # ohuen oksan kuori (yksivärinen kohta)

static var _tex := {}


## Pensasaidan pinta: lehtiä tasaisesti koko ruudulle, reunojen yli jatkuen (saumaton toisto).
static func hedge_texture() -> ImageTexture:
	if Lukko.on(_tex, "hedge"):
		return Lukko.hae(_tex, "hedge")
	var n := 256
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.18, 0.24, 0.14, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 1400:
		var c := Vector2(rng.randf() * n, rng.randf() * n)
		var a := rng.randf_range(5.0, 8.5)
		var b := rng.randf_range(2.8, 4.2)
		var rot := rng.randf() * TAU
		var col := Color(0.8, 0.95, 0.65).darkened(rng.randf_range(0.0, 0.45))
		for ox in [-n, 0, n]:
			for oy in [-n, 0, n]:
				if c.x + ox > -10 and c.x + ox < n + 10 and c.y + oy > -10 and c.y + oy < n + 10:
					_leaf(img, c + Vector2(ox, oy), a, b, rot, col)
	img.generate_mipmaps()
	Lukko.aseta(_tex, "hedge", ImageTexture.create_from_image(img))
	return Lukko.hae(_tex, "hedge")


static func _leaf(img: Image, c: Vector2, a: float, b: float, rot: float, col: Color) -> void:
	var cr := cos(rot)
	var sr := sin(rot)
	var ext := int(a) + 1
	for dy in range(-ext, ext + 1):
		for dx in range(-ext, ext + 1):
			var lx := dx * cr + dy * sr
			var ly := -dx * sr + dy * cr
			var e := (lx * lx) / (a * a) + (ly * ly) / (b * b)
			if e <= 1.0:
				var px := int(c.x) + dx
				var py := int(c.y) + dy
				if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
					var vein := 0.85 if absf(ly) < 0.6 else 1.0
					img.set_pixel(px, py, Color(col.r * vein * (1.0 - e * 0.2), col.g * vein * (1.0 - e * 0.15), col.b * vein, 1.0))



# --- Verkot --------------------------------------------------------------------

static func _piste(st: SurfaceTool, p: Vector3, uv: Vector2, keski: Vector3, varjo: float, karki: float) -> void:
	st.set_normal(((p - keski).normalized() + Vector3(0, 0.55, 0)).normalized())  # yläkomponentti: taivaan valo osuu oksiin ylhäältä
	st.set_uv(uv)
	st.set_uv2(Vector2(varjo, karki))
	st.add_vertex(p)


## Nelikulmio: kulmat järjestyksessä tyvi-ylä, kärki-ylä, kärki-ala, tyvi-ala. uv0/uv1 = ruudun kohta tyven ylä- ja kärjen
## alakulmassa. v = varjo tyvessä ja kärjessä, k = kärkiosuus tyvessä ja kärjessä.
static func _nelio(st: SurfaceTool, q: Array[Vector3], ruutu: Rect2, uv0: Vector2, uv1: Vector2, keski: Vector3, v: Vector2, k: Vector2) -> void:
	var uvs: Array[Vector2] = [Vector2(uv0.x, uv0.y), Vector2(uv1.x, uv0.y), Vector2(uv1.x, uv1.y), Vector2(uv0.x, uv1.y)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		var karki := i == 1 or i == 2
		_piste(st, q[i], ruutu.position + uvs[i] * ruutu.size, keski, v.y if karki else v.x, k.y if karki else k.x)


## Oksakortti rungosta: a = tyvi, d = oksa (pituus mukana), w = kortin leveyssuunta (sama pituusyksikkö), akseli = oksan varren
## kohta ruudussa (v), v0..v1 = käytettävä osa ruudusta.
static func _oksa(st: SurfaceTool, a: Vector3, d: Vector3, w: Vector3, ruutu: Rect2, akseli: float, v0: float, v1: float, keski: Vector3, varjo: Vector2) -> void:
	var ylos := w * (akseli - v0)
	var alas := w * (akseli - v1)
	_nelio(st, [a + ylos, a + d + ylos, a + d + alas, a + alas], ruutu, Vector2(0.0, v0), Vector2(1.0, v1), keski, varjo, Vector2(0.0, 1.0))


## Pystykortti, jonka ruutu on pystyssä: yla = yläreunan keskikohta, s = puolikas leveys, alas = matka alareunaan, uv = käytettävä osa.
static func _verho(st: SurfaceTool, yla: Vector3, s: Vector3, alas: Vector3, ruutu: Rect2, uv: Rect2, keski: Vector3, varjo: Vector2, karki: Vector2) -> void:
	var q: Array[Vector3] = [yla - s, yla + s, yla + s + alas, yla - s + alas]
	var u: Array[Vector2] = [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_piste(st, q[i], ruutu.position + u[i] * ruutu.size, keski, varjo.x if i < 2 else varjo.y, karki.x if i < 2 else karki.y)


## Ohut oksa: kolmisivuinen kartio.
static func _varpu(st: SurfaceTool, a: Vector3, b: Vector3, r: float, keski: Vector3, varjo: float) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := s.cross(d)
	for i in 3:
		var a0 := TAU * i / 3.0
		var a1 := TAU * (i + 1) / 3.0
		_piste(st, a + (s * cos(a0) + u * sin(a0)) * r, LAIKKU_OKSA, keski, varjo, 0.0)
		_piste(st, a + (s * cos(a1) + u * sin(a1)) * r, LAIKKU_OKSA, keski, varjo, 0.0)
		_piste(st, b, LAIKKU_OKSA, keski, varjo, 0.6)


## Runko: renkaat = [korkeus, säde], juuret = juurenniskan harjojen määrä (alle 0,7 m), toisto = kaarnakuvan korkeus (m).
## Alin rengas on maan sisällä: rinteessä tyvi ei jää ilmaan. Pisteväri r = varjo maanrajassa.
static func runko(renkaat: Array[Vector2], sivuja: int, juuret: int, toisto: float, siemen: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var vaihe := rng.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in renkaat.size():
		var y := renkaat[j].x
		var niska := clampf(1.0 - maxf(y, 0.0) / 0.7, 0.0, 1.0)
		niska *= niska
		for i in sivuja + 1:
			var a := TAU * i / sivuja
			var d := Vector3(cos(a), 0, sin(a))
			var r := renkaat[j].y * (1.0 + niska * 0.42 * cos(a * juuret + vaihe) + 0.05 * sin(a * 2.0 + y * 1.7 + vaihe))
			st.set_normal((d + Vector3(0, niska * 0.5, 0)).normalized())
			st.set_uv(Vector2(float(i) / sivuja, -y / toisto))
			st.add_vertex(d * r + Vector3(0, y, 0))
	for j in renkaat.size() - 1:
		for i in sivuja:
			var k := j * (sivuja + 1) + i
			for q: int in [k, k + 1, k + sivuja + 1, k + 1, k + sivuja + 2, k + sivuja + 1]:
				st.add_index(q)
	return st.commit()


# --- Latvat --------------------------------------------------------------------

## Mänty: paljas runko, muutama kuollut oksantynkä ja latvassa harvat oksat, joiden kärjissä neulastupsut. Alaoksat vaakaan,
## latvassa ylöspäin. Kukin oksa on kaksi korttia ristissä (näkyy sekä sivulta että alta).
static func pine_crown(seed_val: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keski := Vector3(0, 7.7, 0)
	var n := 20
	for i in n:
		var t := float(i) / (n - 1)
		var y := lerpf(6.0, 10.05, pow(t, 0.9)) + rng.randf_range(-0.15, 0.15)
		var a := i * 2.399 + rng.randf_range(-0.35, 0.35)
		var pituus := lerpf(1.75, 2.15, t / 0.3) if t < 0.3 else lerpf(2.15, 0.85, (t - 0.3) / 0.7)
		pituus *= rng.randf_range(0.72, 1.12)
		var nousu := lerpf(-0.12, 0.95, t * t) + rng.randf_range(-0.12, 0.12)
		var ulos := Vector3(cos(a), 0, sin(a))
		var d := (ulos + Vector3(0, nousu, 0)).normalized() * pituus
		var sivu := Vector3.UP.cross(ulos).rotated(d.normalized(), rng.randf_range(-0.45, 0.45)) * pituus
		var ylos := d.normalized().cross(sivu)
		if ylos.y < 0.0:
			ylos = -ylos
		var varjo := Vector2(0.5, lerpf(0.72, 1.0, t))
		_oksa(st, Vector3(0, y, 0), d, sivu, MANTY, 0.55, 0.13, 0.79, keski, varjo)
		_oksa(st, Vector3(0, y, 0), d, ylos, MANTY, 0.55, 0.13, 0.79, keski, varjo)
	for i in 4:  # kuolleet oksantyngät latvuksen alla
		var a := i * 2.1 + rng.randf_range(-0.4, 0.4)
		var o := Vector3(cos(a), rng.randf_range(-0.15, 0.25), sin(a))
		var y := rng.randf_range(2.6, 5.8)
		_varpu(st, Vector3(0, y, 0), Vector3(0, y, 0) + o * rng.randf_range(0.35, 0.8), 0.022, keski, 0.6)
	return st.commit()


## Kuusi: oksat maasta latvaan ilman selviä kerroksia. Oksa laskeutuu tyvestä ja kärki nousee; varresta riippuu pikkuoksia
## (pystykortti). Alaoksat ja sisus ovat varjossa.
static func spruce_crown(seed_val: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 76
	for i in n:
		var t := float(i) / (n - 1)
		var y := lerpf(0.55, 7.9, t) + rng.randf_range(-0.1, 0.1)
		var keski := Vector3(0, y - 0.9, 0)
		var a := i * 2.399 + rng.randf_range(-0.3, 0.3)
		var pituus := lerpf(2.3, 0.3, pow(t, 0.95)) * rng.randf_range(0.7, 1.12)
		var lasku := lerpf(-0.5, 0.42, pow(t, 1.3)) + rng.randf_range(-0.12, 0.12)
		var ulos := Vector3(cos(a), 0, sin(a))
		var ruutu := KUUSI[i % 2]
		var p0 := Vector3(0, y, 0)
		var p1 := p0 + (ulos + Vector3(0, lasku, 0)) * pituus * 0.6
		var p2 := p1 + (ulos + Vector3(0, lasku * 0.35 + 0.08, 0)) * pituus * 0.4
		var sivu := Vector3.UP.cross(ulos).rotated(ulos, rng.randf_range(0.2, 0.62) * (1.0 if i % 4 < 2 else -1.0)) * pituus * 0.66
		var varjo := lerpf(0.62, 1.0, t)
		var yy := sivu * 0.42
		var aa := sivu * -0.54
		_nelio(st, [p0 + yy, p1 + yy, p1 + aa, p0 + aa], ruutu, Vector2(0.0, 0.0), Vector2(0.6, 0.98), keski, Vector2(0.28, varjo * 0.8), Vector2(0.0, 0.5))
		_nelio(st, [p1 + yy, p2 + yy * 0.6, p2 + aa * 0.6, p1 + aa], ruutu, Vector2(0.6, 0.0), Vector2(1.0, 0.98), keski, Vector2(varjo * 0.8, varjo), Vector2(0.5, 1.0))
		var alas := Vector3(0, -pituus * lerpf(0.27, 0.4, t), 0)
		_nelio(st, [p0, p2, p2 + alas * 0.45, p0 + alas], ruutu, Vector2(0.0, 0.42), Vector2(1.0, 0.98), keski, Vector2(0.25, varjo * 0.85), Vector2(0.0, 0.8))
	for k in 2:  # latvakasvain
		var s := Vector3(1, 0, 0).rotated(Vector3.UP, k * PI / 2.0 + 0.4) * 0.5
		_nelio(st, [Vector3(0, 7.6, 0) - s * 0.42, Vector3(0, 8.6, 0) - s * 0.42, Vector3(0, 8.6, 0) + s * 0.54, Vector3(0, 7.6, 0) + s * 0.54], KUUSI[k],
			Vector2(0.45, 0.0), Vector2(1.0, 0.98), Vector3(0, 6.8, 0), Vector2(0.8, 1.0), Vector2(0.4, 1.0))
	return st.commit()


## Lehtipuu: jyrkästi nousevat oksat, joista koivulla (riippa = 1) valuvat ohuet lehtiversot; haavalla (riippa = 0) pyöreät lehvät.
static func birch_crown(seed_val: int, riippa := 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keski := Vector3(0, 5.2, 0)
	var n := 11
	for i in n:
		var t := float(i) / (n - 1)
		var y := lerpf(2.5, 6.6, t) + rng.randf_range(-0.35, 0.35)
		var a := i * 2.399 + rng.randf_range(-0.4, 0.4)
		var ulos := Vector3(cos(a), 0, sin(a))
		var leveys := (1.75 if t < 0.55 else lerpf(1.75, 0.55, (t - 0.55) / 0.45)) * rng.randf_range(0.72, 1.1)
		var karki := Vector3(0, y, 0) + ulos * leveys + Vector3(0, lerpf(1.5, 1.0, t) * rng.randf_range(0.8, 1.2), 0)
		_varpu(st, Vector3(0, y, 0), karki, lerpf(0.05, 0.028, t), keski, 0.75)
		for k in 3:
			var f: float = [0.3, 0.68, 1.0][k] * rng.randf_range(0.9, 1.05)
			var p := Vector3(0, y, 0).lerp(karki, f) + Vector3(rng.randf_range(-0.2, 0.2), 0.12, rng.randf_range(-0.2, 0.2))
			_lehvakortti(st, rng, p, a, rng.randf_range(0.62, 0.86) * lerpf(1.0, 0.8, t), riippa, keski, lerpf(0.62, 1.0, clampf(f * 0.6 + t * 0.5, 0.0, 1.0)))
	for i in 5:  # rungon vierus: ilman näitä latvuksen läpi näkee keskeltä
		var y := 4.1 + i * 0.62
		var b := i * 2.1
		_lehvakortti(st, rng, Vector3(cos(b) * 0.35, y + 0.6, sin(b) * 0.35), b, rng.randf_range(0.6, 0.78), riippa, keski, 0.55 + i * 0.06)
	for i in 4:  # latva
		var p := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(7.2, 8.15), rng.randf_range(-0.3, 0.3))
		_lehvakortti(st, rng, p, rng.randf() * TAU, rng.randf_range(0.45, 0.6), riippa, keski, 1.0)
	_katto(st, rng, 10, Vector3(0, 5.5, 0), Vector2(1.75, 1.8), 0.72, 0.85, riippa)
	return st.commit()


## Loivat lehväkortit latvuksen päällä: ilman niitä pystykortit näkyvät ylhäältä (kopteri, harju, torni) viivoina.
static func _katto(st: SurfaceTool, rng: RandomNumberGenerator, n: int, keski: Vector3, sade: Vector2, koko: float, varjo: float, riippa := 0.0) -> void:
	for i in n:
		var f := sqrt((i + 0.5) / n)
		var a := i * 2.399 + rng.randf_range(-0.3, 0.3)
		var ulos := Vector3(cos(a), 0, sin(a))
		var p := keski + ulos * sade.x * f * 0.8 + Vector3(0, sade.y * sqrt(1.0 - f * f * 0.85), 0)
		var pinta := (ulos * f * 0.9 + Vector3.UP).normalized()  # kortin normaali
		var s := pinta.cross(ulos.rotated(Vector3.UP, rng.randf_range(-0.8, 0.8))).normalized() * koko * rng.randf_range(0.85, 1.15)
		var alas := s.cross(pinta) * 2.0
		if riippa > 0.5:
			_verho(st, p - alas * 0.5, s, alas, KOIVU, Rect2(0.12, 0.08, 0.82, 0.8), keski, Vector2(varjo, varjo), Vector2(0.4, 0.8))
		else:
			_verho(st, p - alas * 0.6, s, alas, LEHVA, Rect2(0.08, 0.14, 0.84, 0.82), keski, Vector2(varjo, varjo), Vector2(0.6, 0.6))


static func _lehvakortti(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, suunta: float, koko: float, riippa: float, keski: Vector3, varjo: float) -> void:
	var a := suunta + rng.randf_range(-1.3, 1.3)
	var s := Vector3(cos(a), rng.randf_range(-0.12, 0.12), sin(a)) * koko * 1.05
	var ulos := Vector3(cos(suunta), 0, sin(suunta))
	if riippa > 0.5:
		var alas := Vector3(0, -koko * 2.15, 0) + ulos * koko * rng.randf_range(0.0, 0.35)
		_verho(st, p + Vector3(0, koko * 0.1, 0), s, alas, KOIVU, Rect2(0.12, 0.05, 0.82, 0.95), keski, Vector2(varjo, varjo * 0.86), Vector2(0.1, 1.0))
	else:
		var alas := (Vector3.DOWN + ulos * rng.randf_range(-0.5, 0.5)).normalized() * koko * 2.0
		_verho(st, p - alas * 0.6, s, alas, LEHVA, Rect2(0.08, 0.14, 0.84, 0.82), keski, Vector2(varjo, varjo * 0.75), Vector2(1.0, 0.4))


## Pensas: versot nousevat maasta viuhkana, ei runkoa. Mitat viitepuun mittakaavassa (forest.gd MITAT: 8,2 m = pensaan latva).
static func bush(seed_val: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keski := Vector3(0, 1.0, 0)
	for i in 14:
		var ylempi := i >= 8
		var a := i * 2.399 + rng.randf_range(-0.3, 0.3)
		var ulos := Vector3(cos(a), 0, sin(a))
		var kork := rng.randf_range(3.6, 5.2)
		var ala := ulos * rng.randf_range(0.1, 0.8) + Vector3(0, rng.randf_range(2.2, 3.4) if ylempi else -0.25, 0)
		var yla := ala + ulos * rng.randf_range(0.5, 1.1) + Vector3(0, kork, 0)
		var s := Vector3.UP.cross(ulos).rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)) * rng.randf_range(1.15, 1.6)
		_verho(st, yla, s, ala - yla, LEHVA, Rect2(0.08, 0.15, 0.84, 0.58), keski, Vector2(1.0, 0.45), Vector2(1.0, 0.0))
	_katto(st, rng, 5, Vector3(0, 4.6, 0), Vector2(1.5, 1.6), 1.0, 0.8)
	return st.commit()
