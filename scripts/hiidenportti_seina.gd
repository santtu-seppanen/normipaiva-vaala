extends Node3D
## Hiidenportin kiipeilyseinä: rotkon seinästä työntyvä kalliopilari, jossa on kaksi luonnonhyllyä ja otteet. Paikka
## (retki_hiidenportti.gd) rakentaa sen rotkon sisään, ja peli (rotko_game.gd) kiipeää samaa seinää.
## Paikallinen kehys: +X = kuvassa oikealle (rotkon perälle päin), +Y ylös, +Z = seinästä ulos (rotkoon).
## Seinä nousee portaittain: jaksossa k sen etupinta on tasolla z = -k * HYLLY_SYV, ja jaksojen välissä on hylly.
## Pinta on aina etupinnan tasolla tai sen takana (kolot ja raot menevät sisään päin), joten taso on kiipeäjälle varma raja.

const B := preload("res://scripts/build.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")

const JAKSOJA := 3
const JAKSO := 3.6  # hyllyjen väli (m)
const HUIPPU := JAKSO * JAKSOJA
const HYLLY_SYV := 0.6
const PUOLI := 1.75  # tasaisen etupinnan puolikas leveys
const KULMA_R := 0.7  # pilarin pyöristetty kulma
const SIVU := 2.6  # kyljen pituus kallioon päin
const KANSI := 3.0
const VARI := Color(0.53, 0.51, 0.49)

## Otteen laji: KAHVA = iso ja varma, LISTA = kapea reuna (kuluttaa voimia), IRTO = punertava, murtuu; REUNA = hyllyn reuna.
enum { KAHVA, LISTA, IRTO, REUNA }

## [x, korkeus jakson alusta, laji]. Jokaisessa jaksossa on ainakin yksi reitti ilman irtokiviä (testi: rotko_reitit).
const OTTEET := [
	[[-0.42, 1.5, KAHVA], [0.32, 1.72, KAHVA], [-0.3, 2.16, KAHVA], [0.42, 2.34, KAHVA], [0.98, 2.1, IRTO], [-0.86, 2.5, LISTA],
		[-0.14, 2.78, KAHVA], [0.52, 2.98, LISTA]],
	[[0.36, 1.48, KAHVA], [-0.3, 1.66, KAHVA], [0.2, 2.06, IRTO], [-0.78, 2.12, KAHVA], [0.84, 1.98, LISTA], [0.72, 2.52, KAHVA],
		[-0.36, 2.56, LISTA], [0.14, 2.86, LISTA], [-0.72, 2.96, IRTO], [0.6, 3.06, KAHVA]],
	[[-0.5, 1.46, KAHVA], [0.14, 1.6, LISTA], [-0.84, 1.98, LISTA], [-0.18, 2.1, IRTO], [0.52, 2.04, LISTA], [-0.44, 2.44, KAHVA],
		[0.34, 2.56, LISTA], [0.88, 2.5, KAHVA], [-0.04, 2.9, IRTO], [0.52, 3.02, LISTA], [-0.62, 2.98, LISTA]],
]
const REUNAT := [-0.75, -0.25, 0.25, 0.75]
const ULKONEMA := [0.075, 0.05, 0.075, 0.0]  # otteen etureuna seinän tasosta

var otteet: Array[Dictionary] = []  # {p: Vector3 (yläreunan etukulma), laji, jakso, kivi: MeshInstance3D}
var kohina := FastNoiseLite.new()
var _solut := {}  # Vector2i -> [keskikohta, syvyys, kallistus]


func _init() -> void:
	kohina.seed = 19
	kohina.frequency = 1.7
	for k in JAKSOJA:
		for o: Array in OTTEET[k]:
			otteet.append({"p": Vector3(o[0], k * JAKSO + o[1], taso(k) + ULKONEMA[o[2]]), "laji": o[2], "jakso": k, "kivi": null})
		for x: float in REUNAT:
			otteet.append({"p": Vector3(x, (k + 1) * JAKSO, taso(k)), "laji": REUNA, "jakso": k, "kivi": null})


func _ready() -> void:
	_pinta()
	for i in otteet.size():
		if otteet[i].laji != REUNA:
			_ote(i)
	_ankkuri()


## Etupinnan taso jaksossa k.
static func taso(k: int) -> float:
	return -HYLLY_SYV * k


static func jakso(y: float) -> int:
	return clampi(int(floorf((y + 0.001) / JAKSO)), 0, JAKSOJA - 1)


const RUUTU := Vector2(0.82, 0.5)  # lohkareen keskikoko: gneissi lohkeaa vaakaan


func _solu(i: int, j: int) -> Array:
	var a := Vector2i(i, j)
	if not _solut.has(a):
		var h := absi(hash(a * 7919 + Vector2i(13, 71)))
		var r := func(n: int) -> float: return float((h >> (n * 5)) & 31) / 31.0
		_solut[a] = [Vector2((i + 0.15 + 0.7 * r.call(0)) * RUUTU.x, (j + 0.15 + 0.7 * r.call(1)) * RUUTU.y), 0.03 + 0.1 * float(r.call(2)),
			Vector2((float(r.call(3)) - 0.5) * 0.26, (float(r.call(4)) - 0.5) * 0.34)]
	return _solut[a]


## Lohkopinta kohdassa (s, y): [syvyys, sauma 0..1]. Jokainen lohkare on oma kalteva tasonsa, joten särmät ovat teräviä.
func _lohkot(s: float, y: float) -> Array:
	var i0 := floori(s / RUUTU.x)
	var j0 := floori(y / RUUTU.y)
	var d1 := INF
	var d2 := INF
	var syv := 0.0
	for i in range(i0 - 1, i0 + 2):
		for j in range(j0 - 1, j0 + 2):
			var c := _solu(i, j)
			var e := Vector2(s, y) - (c[0] as Vector2)
			var d := absf(e.x) * 0.72 + absf(e.y) * 1.15 + e.length() * 0.35
			if d < d1:
				d2 = d1
				d1 = d
				syv = float(c[1]) + e.dot(c[2])
			elif d < d2:
				d2 = d
	return [maxf(syv, 0.0), smoothstep(0.075, 0.0, d2 - d1)]


## Pinnan syvyys etutasosta sisään päin (>= 0) keskialueella: lohkareet, saumat ja pieni rosoisuus.
func kolo(s: float, y: float) -> float:
	var l := _lohkot(s, y)
	var d := float(l[0]) + float(l[1]) * 0.05 + (kohina.get_noise_2d(s, y) * 0.5 + 0.5) * 0.02
	# Hyllyn reuna on ehjä: siihen tartutaan.
	var k := jakso(y)
	return d * smoothstep(0.06, 0.4, (k + 1) * JAKSO - y)


## Seinän pinta paikallisessa kehyksessä kohdassa (x, y), |x| <= PUOLI.
func pinta_z(x: float, y: float) -> float:
	return taso(jakso(y)) - kolo(x, y)


# --- Rakennus -------------------------------------------------------------------------------------------------------

func _pinta() -> void:
	# Rivit alhaalta ylös: [y, z-taso, hylly?]
	var rivit := []
	for k in JAKSOJA:
		var y0 := k * JAKSO if k > 0 else -0.5
		var y1 := (k + 1) * JAKSO
		var n := int((y1 - 0.05 - y0) / 0.075)
		for i in n + 1:
			rivit.append([lerpf(y0, y1 - 0.05, float(i) / n), taso(k), false])
		rivit.append([y1 - 0.016, taso(k) - 0.012, false])
		rivit.append([y1, taso(k) - 0.05, true])
		if k < JAKSOJA - 1:
			for i in 5:
				rivit.append([y1, taso(k) - 0.05 - 0.11 * (i + 1), true])
		else:
			for i in 14:
				rivit.append([y1, taso(k) - 0.05 - KANSI * pow((i + 1) / 14.0, 1.3), true])
			rivit.append([y1 - 1.2, taso(k) - 0.05 - KANSI, true])
	# Pystyrivit vasemmalta oikealle: [x, z-siirto, normaali, matka, reunuus 0..1]
	var sarat := []
	var ns := 11
	for i in ns:
		sarat.append([-PUOLI - KULMA_R, -KULMA_R - SIVU * (1.0 - float(i) / ns), Vector2(-1, 0), -PUOLI - 1.1 - SIVU * (1.0 - float(i) / ns), 1.0])
	for i in 9:
		var a := PI / 2.0 * (1.0 - i / 9.0)
		sarat.append([-PUOLI - KULMA_R * sin(a), -KULMA_R * (1.0 - cos(a)), Vector2(-sin(a), cos(a)), -PUOLI - KULMA_R * a, 1.0])
	var nk := int(PUOLI * 2.0 / 0.075)
	for i in nk + 1:
		var x := lerpf(-PUOLI, PUOLI, float(i) / nk)
		sarat.append([x, 0.0, Vector2(0, 1), x, 0.0])
	for i in range(1, 10):
		var a := PI / 2.0 * i / 9.0
		sarat.append([PUOLI + KULMA_R * sin(a), -KULMA_R * (1.0 - cos(a)), Vector2(sin(a), cos(a)), PUOLI + KULMA_R * a, 1.0])
	for i in range(1, ns + 1):
		sarat.append([PUOLI + KULMA_R, -KULMA_R - SIVU * i / ns, Vector2(1, 0), PUOLI + 1.1 + SIVU * i / ns, 1.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in sarat:
		var nrm: Vector2 = c[2]
		var ulko := smoothstep(1.3, 2.2, absf(c[3]))
		for r: Array in rivit:
			var y: float = r[0]
			var d := 0.0
			if r[2]:
				# Kannen reuna seuraa seinän rosoa sivuilla, muuten siitä jää ohut lippa.
				d = ulko * (0.22 - 2.6 * float(_lohkot(c[3] * 0.5 + 9.0, (y - 0.05) * 0.5)[0]))
				y += (kohina.get_noise_2d(c[3] * 0.8, r[1] * 2.0 + 30.0) * 0.5 - 0.35) * 0.05 * smoothstep(0.0, 0.2, -(r[1] - taso(jakso(y - 0.1))))
				y += ulko * kohina.get_noise_2d(c[3] * 0.5, r[1] + 60.0) * 0.14
				if r[0] >= HUIPPU:
					y += 0.22 * smoothstep(-taso(2) + 0.5, 3.6, -r[1])
			else:
				d = -kolo(c[3], minf(y, HUIPPU - 0.02))
				d += ulko * (0.22 - 2.6 * float(_lohkot(c[3] * 0.5 + 9.0, y * 0.5)[0]))
			st.set_uv(Vector2(c[3], y))
			st.add_vertex(Vector3(float(c[0]) + nrm.x * d, y, float(r[1]) + float(c[1]) + nrm.y * d))
	var w := rivit.size()
	for i in sarat.size() - 1:
		for j in w - 1:
			var q := i * w + j
			for v: int in [q, q + w, q + 1, q + 1, q + w, q + w + 1]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Pilari"
	mi.mesh = st.commit()
	mi.material_override = RetkiMaasto.kivipinta(VARI, 0.42)
	add_child(mi)


## Kulmikas lohkare: pyöristetty särmiö, jonka pinta on lohkottu. Yläreuna on y = 0 ja etupinta z = 0.
static func _lohkare(koko: Vector3, siemen: int, rosoa := 0.12) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 71 + 5
	var tahkot := []  # leikkaustasot: lohkeamat
	for i in 5:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1.0, 0.25), rng.randf_range(0.1, 1)).normalized()
		tahkot.append([n, rng.randf_range(0.8, 0.98)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(a: float, b: float) -> Vector3:
		var v := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
		var m := pow(pow(absf(v.x), 5.0) + pow(absf(v.y), 5.0) + pow(absf(v.z), 5.0), 0.2)
		v /= m
		for t: Array in tahkot:
			var yli: float = v.dot(t[0]) - float(t[1]) * 1.05
			if yli > 0.0:
				v -= (t[0] as Vector3) * yli
		v += Vector3(sin(a * 5.0 + siemen), sin(b * 7.0 + siemen * 2.0) * 0.4, cos(a * 4.0 + b * 6.0 + siemen)) * rosoa * 0.35
		return Vector3(v.x * koko.x * 0.5, minf(v.y, 0.96) * koko.y * 0.5 - koko.y * 0.48, v.z * koko.z * 0.5 - koko.z * 0.5)
	for i in 20:
		for j in 12:
			var a0 := TAU * i / 20.0
			var a1 := TAU * (i + 1) / 20.0
			var b0 := lerpf(-PI / 2.0, PI / 2.0, j / 12.0)
			var b1 := lerpf(-PI / 2.0, PI / 2.0, (j + 1) / 12.0)
			var q := [pt.call(a0, b0), pt.call(a1, b0), pt.call(a1, b1), pt.call(a0, b1)]
			for t: int in [0, 3, 2, 0, 2, 1]:
				st.add_vertex(q[t])
	st.generate_normals()
	return st.commit()


func _ote(i: int) -> void:
	var o := otteet[i]
	var p: Vector3 = o.p
	var laji: int = o.laji
	var koko: Vector3 = [Vector3(0.3, 0.17, 0.3), Vector3(0.28, 0.065, 0.27), Vector3(0.27, 0.19, 0.28)][laji]
	var kivi := MeshInstance3D.new()
	kivi.name = "Ote%d" % i
	kivi.mesh = _lohkare(koko, i)
	kivi.position = p
	kivi.rotation.z = 0.09 * sin(i * 2.3)
	var c: Color = [Color(0.72, 0.69, 0.63), Color(0.7, 0.67, 0.61), Color(0.52, 0.33, 0.25)][laji]
	kivi.material_override = RetkiMaasto.kivipinta(c, 0.0)
	add_child(kivi)
	o.kivi = kivi
	# Magnesiumjälki otteen alla kertoo, että tästä on kiivetty; irtokiven ympärillä ruosteinen halkeama.
	var jalki := Roiskeet.tahra(Color(0.45, 0.24, 0.17, 0.3) if laji == IRTO else Color(1, 1, 1, 0.3))
	jalki.position = Vector3(p.x + 0.02, p.y - 0.1, taso(o.jakso) + 0.012)
	jalki.scale = Vector3.ONE * (0.66 if laji == IRTO else 0.62)
	add_child(jalki)


## Yläköyden ankkuri: nauhalenkki männyn ympärillä (puu: retki_hiidenportti.gd) ja sulkurengas reunan alla.
const PUU := Vector3(1.5, HUIPPU, -2.9)
const RENGAS := Vector3(0.12, HUIPPU - 0.2, -1.1)


func _ankkuri() -> void:
	var nauha := Color(0.2, 0.42, 0.75)
	var reuna := Vector3(0.14, HUIPPU + 0.02, taso(2) - 0.03)
	var puu := PUU + Vector3(0, 0.35, 0)
	B.tube(self, RENGAS + Vector3(0, 0.05, 0), reuna, 0.011, nauha)
	B.tube(self, reuna, puu + Vector3(-0.13, 0, 0.1), 0.011, nauha)
	var lenkki := B.mesh(self, TorusMesh.new(), puu, nauha)
	(lenkki.mesh as TorusMesh).inner_radius = 0.13
	(lenkki.mesh as TorusMesh).outer_radius = 0.155
	var rengas := B.mesh(self, TorusMesh.new(), RENGAS, Color(0.75, 0.77, 0.8), Vector3(90, 0, 0))
	(rengas.mesh as TorusMesh).inner_radius = 0.032
	(rengas.mesh as TorusMesh).outer_radius = 0.046
	rengas.scale = Vector3(0.75, 1.0, 1.25)


## Irtokivi pois tai takaisin (peli alkaa alusta).
func nayta_kivi(i: int, nakyy: bool) -> void:
	var k: MeshInstance3D = otteet[i].kivi
	if k != null:
		k.visible = nakyy
