extends RefCounted
## Poliisin virkapaita: vaaleansininen lyhythihainen paitapusero 1990-luvulta (look "virkapuku": {"nimi", "arvo"}).
## Rintataskut palkeella ja kannella, nappilista, "POLIISI POLIS" -laatta oikealla ja nimilaatta vasemmalla rinnassa,
## tummansiniset olkalaatat virka-asemaa osoittavine raitoineen, miekkaleijonan hihamerkit ja musta vyö, jossa ovat
## käsirautakotelo ja radiopuhelin. "talvi": true = talvitakki: samat taskut ja merkit, etulista peittää
## vetoketjun (ei nappeja), ei vyötä.
##
## Esikuva: sisäasiainministeriön päätös 1057/1993 (hihamerkki 110 x 70 mm noin 55 mm olkapään alapuolella, laatat rintataskujen
## yläpuolella, vanhemmalla konstaapelilla yksi 5 mm:n raita, nimismiehellä 30 mm:n ja kaksi 10 mm:n kaluunaa ja leijona)
## sekä Poliisimuseon kuva lyhythihaisista virkapaidoista vuodelta 1995 (virkapukuhistoria.fi). Kesällä ylänappi sai olla
## auki ilman solmiota. Museon kuvia ei käytetä pelissä.
##
## Osat ovat yksi luutettu verkko paidan pinnalla: jokaisen pisteen luupainot tulevat siitä paidan kolmiosta, johon piste
## osuu, joten osa liikkuu ja taipuu paidan mukana. Verkon avaruus on paidan verkon lepoasento (+Z = eteen, +Y = ylös).

const Lukko := preload("res://scripts/lukko.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")

const LAIVASTO := Color(0.045, 0.055, 0.105)  # tummansininen virkapukukangas
const SINI := Color(0.03, 0.09, 0.34)  # merkkien kirkkaansininen pohja
const LANKA := Color(0.82, 0.85, 0.9)  # vaaleanharmaa silkkilanka
const NAPPI := Color(0.78, 0.8, 0.83)
const VYO := Color(0.035, 0.035, 0.04)
const KUVA := 512  # merkkien kuvan sivu

const TASKU_X := 0.079  # rintataskun keskikohta keskiviivasta
const TASKU_LEV := 0.104
const TASKU_KORK := 0.118
const KANSI := 0.036  # taskun kannen korkeus sivuilla; keskellä kärki on KARKI alempana
const KARKI := 0.012
const MERKKI := Vector2(0.066, 0.106)  # hihamerkin leveys ja korkeus
const OLKA_LEV := 0.047
const OLKA_PIT := 0.115  # olkalaatan suurin pituus; leveä kaula-aukko lyhentää laattaa kaulan puolelta
const VYO_LEV := 0.038

static var _verkot := {}
static var _kuvat := {}


## Pukee osat hahmon paitaan ja housuihin (character.gd setup on valmis, hahmo lepoasennon mitoissa).
static func pue(c: Node3D, o: Dictionary) -> void:
	var paita: MeshInstance3D = c.get("_top_mi")
	var body: MeshInstance3D = c.get("body_mi")
	var sk: Skeleton3D = c.get("skeleton")
	if paita == null or body == null or sk == null or paita.skin == null:
		return
	var nimi := String(o.get("nimi", ""))
	var arvo := String(o.get("arvo", "vanhempi"))
	var talvi: bool = o.get("talvi", false)
	var avain := "paita %s %s" % [ClothFit._id(paita.mesh), talvi]
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _tee(sk, paita, talvi))
	var d: Dictionary = _verkot[avain]
	if d.is_empty():
		return
	for osa: String in d:
		var mi := MeshInstance3D.new()
		mi.name = "Virkapuku_" + osa
		mi.mesh = d[osa]
		mi.skin = paita.skin
		if osa == "kangas":  # taskut ja nappilista samaa kangasta kuin paita (mpfb_cloth.gdshader lehti: tikkaus ja varjo)
			var sm: ShaderMaterial = (paita.material_override as ShaderMaterial).duplicate()
			sm.set_shader_parameter("lehti", 1.0)
			sm.set_shader_parameter("raita", Color(0, 0, 0, 0))
			mi.material_override = sm
		else:
			mi.material_override = _merkkimateriaali(nimi, arvo)
		paita.add_child(mi)  # paidan lapsena: piiloutuu paidan mukana
		mi.skeleton = mi.get_path_to(sk)
	if not talvi:
		_vyo(sk, paita)


# --- Pinta ja luupainot ---

## Paidan kolmiot säteitä varten ja pisteiden luut.
static func _pinta(mesh: Mesh) -> Dictionary:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tahko := PackedVector3Array()
	for i in ix:
		tahko.append(v[i] * 100.0)  # TriangleMesh hylkää millimetrien kolmiot (asento.gd kolmiot): senttimetreinä
	var tm := TriangleMesh.new()
	tm.create_from_faces(tahko)
	return {"tm": tm, "v": v, "ix": ix, "b": arr[Mesh.ARRAY_BONES], "w": arr[Mesh.ARRAY_WEIGHTS], "per": (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()}


## Pinnan piste suunnasta d (ulospäin) katsottuna kohdan o ylä- tai etupuolelta: {p, n, luut, painot} tai tyhjä.
static func _osu(s: Dictionary, o: Vector3, d: Vector3, matka := 0.3) -> Dictionary:
	var r: Dictionary = (s.tm as TriangleMesh).intersect_segment((o + d * matka) * 100.0, (o - d * matka) * 100.0)
	if r.is_empty():
		return {}
	var p: Vector3 = r.position / 100.0
	var f := int(r.face_index) * 3
	var ix: PackedInt32Array = s.ix
	var v: PackedVector3Array = s.v
	var i := [ix[f], ix[f + 1], ix[f + 2]]
	var bar := Geometry3D.get_triangle_barycentric_coords(p, v[i[0]], v[i[1]], v[i[2]])
	var per: int = s.per
	var summa := {}
	for k in 3:
		for j in per:
			var w: float = s.w[i[k] * per + j] * clampf(bar[k], 0.0, 1.0)
			if w > 0.0:
				var luu: int = s.b[i[k] * per + j]
				summa[luu] = float(summa.get(luu, 0.0)) + w
	var nn := (v[i[2]] - v[i[0]]).cross(v[i[1]] - v[i[0]]).normalized()
	return {"p": p, "n": nn if nn.dot(d) > 0.0 else -nn, "luut": summa}


static func _uusi() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}


## Ruudukko: rivit[j][r] = [paikka, luut, väri, uv]. ulos = mihin pinta suunnilleen katsoo. Normaalit lasketaan pinnasta.
static func _hila(g: Dictionary, per: int, rivit: Array, ulos: Vector3) -> void:
	var a0: int = g.v.size()
	var m: int = rivit[0].size()
	var ln := PackedVector3Array()
	ln.resize(rivit.size() * m)
	var kolmiot := PackedInt32Array()
	for j in rivit.size() - 1:
		for r in m - 1:
			var q := j * m + r
			kolmiot.append_array([q, q + m, q + 1, q + 1, q + m, q + m + 1])
	var summa := 0.0
	for t in range(0, kolmiot.size(), 3):
		var p: Array[Vector3] = []
		for k in 3:
			p.append(rivit[kolmiot[t + k] / m][kolmiot[t + k] % m][0])
		var f := (p[1] - p[0]).cross(p[2] - p[0])
		summa += f.dot(ulos)
		for k in 3:
			ln[kolmiot[t + k]] += f
	var e := 1.0 if summa > 0.0 else -1.0
	for j in rivit.size():
		for r in m:
			var s: Array = rivit[j][r]
			g.v.append(s[0])
			g.n.append((ln[j * m + r] * e).normalized() if ln[j * m + r].length_squared() > 0.0 else ulos)
			g.c.append(s[2])
			g.uv.append(s[3])
			_luut(g, per, s[1])
	for t in range(0, kolmiot.size(), 3):  # Godotin etupuoli kiertää myötäpäivään
		g.i.append_array([a0 + kolmiot[t], a0 + kolmiot[t + 2], a0 + kolmiot[t + 1]] if e > 0.0 else [a0 + kolmiot[t], a0 + kolmiot[t + 1], a0 + kolmiot[t + 2]])


## Suurimmat painot (per kpl) verkkoon, summa 1.
static func _luut(g: Dictionary, per: int, summa: Dictionary) -> void:
	var luut := summa.keys()
	luut.sort_custom(func(a: int, b: int) -> bool: return summa[a] > summa[b])
	var yht := 0.0
	for k in mini(per, luut.size()):
		yht += summa[luut[k]]
	for k in per:
		g.b.append(luut[k] if k < luut.size() else 0)
		g.w.append(summa[luut[k]] / yht if k < luut.size() else 0.0)


static func _mesh(g: Dictionary, per: int) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = g.v
	a[Mesh.ARRAY_NORMAL] = g.n
	a[Mesh.ARRAY_COLOR] = g.c
	a[Mesh.ARRAY_TEX_UV] = g.uv
	a[Mesh.ARRAY_BONES] = g.b
	a[Mesh.ARRAY_WEIGHTS] = g.w
	a[Mesh.ARRAY_INDEX] = g.i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return am


## Lappu pinnalle: piste(i, j) antaa paikan tasossa (x, y; m) ja irti-etäisyyden, uv(i, j) kuvan kohdan tai matkan reunasta.
## o = keskikohta, u ja w = tason suunnat, d = ulospäin. Reunat laskeutuvat pintaan, joten lappu ei leiju sivulta.
static func _lappu(g: Dictionary, s: Dictionary, o: Vector3, u: Vector3, w: Vector3, d: Vector3, nx: int, ny: int, piste: Callable, uv: Callable, vari: Callable, reuna: Color, oikaisu := Callable()) -> bool:
	var ulko := []
	var ala := []
	for j in ny + 1:
		var r := []
		var a := []
		for i in nx + 1:
			var q: Vector3 = piste.call(float(i) / nx, float(j) / ny)
			var kohta := o + u * q.x + w * q.y
			var h := _osu(s, oikaisu.call(kohta) if oikaisu.is_valid() else kohta, d)
			if h.is_empty():
				return false
			r.append([(h.p as Vector3) + (h.n as Vector3) * q.z, h.luut, vari.call(float(i) / nx, float(j) / ny), uv.call(float(i) / nx, float(j) / ny)])
			a.append([(h.p as Vector3) - (h.n as Vector3) * 0.002, h.luut, reuna, uv.call(float(i) / nx, float(j) / ny)])
		ulko.append(r)
		ala.append(a)
	_hila(g, s.per, ulko, d)
	for sivu in 4:
		var y0 := []
		var y1 := []
		for k in (nx if sivu < 2 else ny) + 1:
			var i: int = k if sivu < 2 else (0 if sivu == 2 else nx)
			var j: int = (0 if sivu == 0 else ny) if sivu < 2 else k
			var e: Array = (ulko[j][i] as Array).duplicate()
			e[2] = reuna
			y0.append(e)
			y1.append(ala[j][i])
		_hila(g, s.per, [y0, y1], [-w, w, -u, u][sivu])
	return true


# --- Osat ---

static func _tee(sk: Skeleton3D, paita: MeshInstance3D, talvi: bool) -> Dictionary:
	var inv := paita.transform.affine_inverse()
	var luu := func(nm: String) -> Vector3:
		return inv * sk.get_bone_global_rest(sk.find_bone(nm)).origin
	var kaula: Vector3 = luu.call("neck_01")
	var s := _pinta(paita.mesh)
	var kangas := _uusi()
	var merkit := _uusi()
	var eteen := Vector3(0, 0, 1)
	# Käsien laskeutuessa sivuille rinnan ulkoreuna nousee: vaakasuora viiva kallistuu laatan korkeudella noin 10° ja taskun
	# pohjassa noin 1° (mitattu asennoissa Idle, Interact ja Walk). Osat tehdään lepoasentoon saman verran vinoon.
	var oikaisu := func(q: Vector3) -> Vector3:
		var k := clampf(0.02 + (q.y - (kaula.y - 0.24)) * 1.26, 0.0, 0.2)
		return q - Vector3(0, k * (absf(q.x - kaula.x) - TASKU_X), 0)
	# Rintataskut: korkeus kaulan juuresta. Oikea on hahmon oikea (-X).
	var ty := kaula.y - 0.125  # taskun kannen yläreuna
	for sv: float in [-1.0, 1.0]:
		_tasku(kangas, merkit, s, Vector3(kaula.x + sv * TASKU_X, ty, kaula.z), oikaisu)
	_nappilista(kangas, s, Vector3(kaula.x, 0, kaula.z), kaula.y - 0.125, not talvi)
	# Laatat taskujen yläpuolella: POLIISI POLIS oikealla, nimi vasemmalla.
	var laatta := func(x: float, y: float, lev: float, kork: float, alue: Rect2) -> void:
		_lappu(merkit, s, Vector3(kaula.x + x, y, kaula.z), Vector3.RIGHT, Vector3.UP, eteen, 6, 3,
			func(a: float, b: float) -> Vector3: return Vector3((a - 0.5) * lev, (b - 0.5) * kork, 0.0025),
			func(a: float, b: float) -> Vector2: return alue.position + alue.size * Vector2(a, 1.0 - b),
			func(_a: float, _b: float) -> Color: return Color.WHITE, SINI, oikaisu)
	laatta.call(-TASKU_X, ty + 0.021, 0.074, 0.031, Rect2(0.5, 0.0, 0.5, 0.21))
	laatta.call(TASKU_X, ty + 0.014, 0.072, 0.017, Rect2(0.5, 0.22, 0.5, 0.12))
	for nm: String in ["l", "r"]:
		_hihamerkki(merkit, s, luu.call("upperarm_" + nm), luu.call("lowerarm_" + nm))
		_olkalaatta(merkit, s, kaula, luu.call("upperarm_" + nm))
	return {"kangas": _mesh(kangas, s.per), "merkit": _mesh(merkit, s.per)}


## Rintatasku palkeella, kansi kärkineen ja hopeanapit.
static func _tasku(g: Dictionary, merkit: Dictionary, s: Dictionary, yla: Vector3, oikaisu: Callable) -> void:
	var h := TASKU_LEV / 2.0
	var eteen := Vector3(0, 0, 1)
	# Tasku: alakulmat viistetty, keskellä 3 cm:n palje hieman koholla.
	var x_rivi := [-1.0, -0.66, -0.31, -0.29, 0.0, 0.29, 0.31, 0.66, 1.0]
	var y_rivi := [0.012, 0.03, 0.05, 0.07, 0.09, TASKU_KORK - 0.016, TASKU_KORK]
	var puoli := func(b: float) -> float: return h - 0.013 * clampf((y_rivi[roundi(b * 6)] - (TASKU_KORK - 0.016)) / 0.016, 0.0, 1.0)
	var matka := func(a: float, b: float) -> Vector2:  # tikkaus kulkee reunan suuntaisena
		return Vector2(minf(1.0 - absf(x_rivi[roundi(a * 8)]), 1.0) * h, TASKU_KORK - y_rivi[roundi(b * 6)])
	_lappu(g, s, yla, Vector3.RIGHT, Vector3.DOWN, eteen, 8, 6,
		func(a: float, b: float) -> Vector3:
			var x: float = x_rivi[roundi(a * 8)]
			return Vector3(x * puoli.call(b), y_rivi[roundi(b * 6)], 0.0052 if absf(x) < 0.3 else 0.0034),
		matka,
		func(a: float, _b: float) -> Color:
			return Color(0.8 if absf(absf(x_rivi[roundi(a * 8)]) - 0.31) < 0.005 else 0.97, 1.0, 0.0), Color(0.6, 0, 0), oikaisu)
	# Kansi: alareuna kaartuu keskelle kärkeen (kuvassa kaksi loivaa kaarta).
	var karki := func(a: float) -> float:
		var x := absf(a * 2.0 - 1.0)
		return KANSI + KARKI * pow(1.0 - x, 1.6) + 0.003 * pow(x, 6.0)
	_lappu(g, s, yla, Vector3.RIGHT, Vector3.DOWN, eteen, 12, 4,
		func(a: float, b: float) -> Vector3: return Vector3((a - 0.5) * (TASKU_LEV + 0.006), b * float(karki.call(a)), 0.0075 if b > 0.05 else 0.003),
		func(a: float, b: float) -> Vector2: return Vector2((0.5 - absf(a - 0.5)) * TASKU_LEV, (1.0 - b) * float(karki.call(a))),
		func(_a: float, _b: float) -> Color: return Color(1.0, 1.0, 0.0), Color(0.55, 0, 0), oikaisu)
	_nappi(merkit, s, yla + Vector3(0, -(KANSI + KARKI - 0.013), 0), eteen, 0.0062, 0.0078, NAPPI)


## Pyöreä kupera nappi pinnalle.
static func _nappi(g: Dictionary, s: Dictionary, o: Vector3, d: Vector3, r: float, irti: float, vari: Color) -> void:
	var h := _osu(s, o, d)
	if h.is_empty():
		return
	var n: Vector3 = h.n
	var u := Vector3.UP.cross(n).normalized()
	var w := n.cross(u)
	var rivit := []
	for e: Array in [[0.02, 0.0022, 1.0], [0.6, 0.0018, 1.0], [0.92, 0.0006, 0.92], [1.0, -0.001, 0.6], [1.0, -0.006, 0.5]]:
		var rivi := []
		for k in 13:
			var a := TAU * k / 12.0
			rivi.append([(h.p as Vector3) + n * (irti + e[1]) + (u * cos(a) + w * sin(a)) * r * e[0], h.luut, Color(vari.r * e[2], vari.g * e[2], vari.b * e[2]), TYHJA_UV])
		rivit.append(rivi)
	_hila(g, s.per, rivit, n)


## Nappilista kaula-aukon kärjestä vyölle ja paidan väriset napit.
static func _nappilista(g: Dictionary, s: Dictionary, o: Vector3, y1: float, napit := true) -> void:
	var y0 := INF
	for v: Vector3 in s.v:
		if absf(v.x - o.x) < 0.03 and v.z > o.z:
			y0 = minf(y0, v.y)
	y0 += 0.008  # leikatun helman reuna on aaltoileva: lista loppuu vyön alle vähän ylempänä
	const LEV := 0.0165
	var ny := maxi(4, roundi((y1 - y0) / 0.02))
	_lappu(g, s, Vector3(o.x, y1, o.z), Vector3.RIGHT, Vector3.DOWN, Vector3(0, 0, 1), 4, ny,
		func(a: float, b: float) -> Vector3: return Vector3((a - 0.5) * 2.0 * LEV, b * (y1 - y0), 0.003),
		func(a: float, _b: float) -> Vector2: return Vector2((0.5 - absf(a - 0.5)) * 2.0 * LEV, 1.0),
		func(_a: float, _b: float) -> Color: return Color(0.98, 1.0, 0.0), Color(0.6, 0, 0))
	var y := y1 - 0.02
	while napit and y > y0 + 0.03:
		_nappi(g, s, Vector3(o.x, y, o.z), Vector3(0, 0, 1), 0.0052, 0.0036, Color(0.86, 0.0, 0.0))
		y -= 0.082


## Miekkaleijona hihan ulkosivulla. Lepoasennossa käsi on sivulla, ja hihan ulkosivu on ylöspäin.
static func _hihamerkki(g: Dictionary, s: Dictionary, olka: Vector3, kyynar: Vector3) -> void:
	var a := (kyynar - olka).normalized()
	var d := (Vector3.UP - a * a.y).normalized()
	var u := a.cross(d).normalized()  # merkin leveys: hahmon edestä taakse tai päinvastoin
	var k := 1.0
	# Hihansuu: merkki pienenee, jos hiha on sitä lyhyempi.
	var pituus := 0.0
	for t in 30:
		if not _osu(s, olka + a * (0.05 + t * 0.006), d, 0.12).is_empty():
			pituus = 0.05 + t * 0.006
	var alku := 0.035
	k = minf(1.0, (pituus - 0.012 - alku) / MERKKI.y)
	if k < 0.4:
		return
	var keski := olka + a * (alku + MERKKI.y * k / 2.0)
	const N := 32
	var rivit := []
	for e: Vector2 in [Vector2(0.0, 0.003), Vector2(0.35, 0.003), Vector2(0.7, 0.003), Vector2(0.96, 0.003), Vector2(1.0, 0.0022), Vector2(1.0, -0.002)]:
		var rivi := []
		for i in N + 1:
			var q := _soikio(TAU * i / N) * e.x
			var h := _osu(s, keski + u * q.x * MERKKI.x * k * 0.5 - a * q.y * MERKKI.y * k * 0.5, d, 0.12)
			if h.is_empty():
				return
			rivi.append([(h.p as Vector3) + (h.n as Vector3) * e.y, h.luut, Color.WHITE, Vector2(0.005 + 0.235 * (q.x * 0.5 + 0.5), 0.005 + 0.375 * (0.5 - q.y * 0.5))])
		rivit.append(rivi)
	_hila(g, s.per, rivit, d)


## Merkin reuna: korkea soikio, jossa on suorat kyljet (yksikköneliö -1..1).
static func _soikio(a: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(signf(c) * pow(absf(c), 0.78), signf(s) * pow(absf(s), 0.92))


## Olkalaatta kauluksen vierestä olkasaumaan: olkapäässä leveä ja suora, kaulan puolella kärki ja pieni vaakunanappi.
static func _olkalaatta(g: Dictionary, s: Dictionary, kaula: Vector3, olka: Vector3) -> void:
	var sv := signf(olka.x - kaula.x)
	var x1 := absf(olka.x - kaula.x) + 0.012
	# Olan harjalinja: z, jossa paita on korkeimmillaan. INF = kangasta ei ole koko laatan leveydeltä (kaula-aukko).
	var harja := func(x: float) -> float:
		var paras := -INF
		var z := INF
		for k in 15:
			var zz := olka.z - 0.06 + k * 0.007
			var h := _osu(s, Vector3(kaula.x + sv * x, olka.y, zz), Vector3.UP)
			if not h.is_empty() and (h.p as Vector3).y > paras:
				paras = (h.p as Vector3).y
				z = zz
		for r: float in [-0.5, 0.5]:
			if z < INF and _osu(s, Vector3(kaula.x + sv * x, olka.y, z + r * OLKA_LEV), Vector3.UP).is_empty():
				return INF
		return z
	var x0 := x1 - OLKA_PIT
	while x0 < x1 - 0.05 and float(harja.call(x0)) == INF:
		x0 += 0.004
	x0 += 0.003
	var z0: float = harja.call(x0 + 0.01)
	var z1: float = harja.call(x1 - 0.02)
	if z0 == INF or z1 == INF:
		return
	var puoli := func(a: float) -> float:  # a = 0 kärjessä
		return OLKA_LEV * 0.5 * lerpf(0.8, 1.0, a) * minf(1.0, 0.22 + a / 0.1 * 0.78)
	_lappu(g, s, Vector3(kaula.x, olka.y, 0.0), Vector3(sv, 0, 0), Vector3(0, 0, 1), Vector3.UP, 14, 4,
		func(a: float, b: float) -> Vector3: return Vector3(lerpf(x0, x1, a), lerpf(z0, z1, a) + (b * 2.0 - 1.0) * float(puoli.call(a)), 0.0062),
		func(a: float, b: float) -> Vector2: return Vector2(0.49 - 0.485 * (1.0 - a) * (x1 - x0) / OLKA_PIT, 0.41 + 0.2 * b),
		func(_a: float, _b: float) -> Color: return Color.WHITE, LAIVASTO)
	_nappi(g, s, Vector3(kaula.x + sv * (x0 + 0.014), olka.y, z0), Vector3.UP, 0.0056, 0.0066, NAPPI)


## Musta vyö housujen yläreunaan: rengas vyötärön ympäri ja metallisolki edessä. Luupainot vyötärön pinnasta.
static func _vyo(sk: Skeleton3D, paita: MeshInstance3D) -> void:
	var housut: MeshInstance3D = null
	for n in sk.get_children():
		if n is MeshInstance3D and n.visible and String(n.name).begins_with("Pants"):
			housut = n
	if housut == null or housut.skin == null:
		return
	var avain := "vyo " + ClothFit._id(housut.mesh) + ClothFit._id(paita.mesh)
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _tee_vyo(housut, paita))
	if _verkot[avain] == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Virkapuku_vyo"
	mi.mesh = _verkot[avain]
	mi.skin = housut.skin
	mi.material_override = _merkkimateriaali("", "vyo")
	housut.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)


static func _tee_vyo(housut: MeshInstance3D, paita: MeshInstance3D) -> ArrayMesh:
	var s := _pinta(housut.mesh)
	var ps := _pinta(paita.mesh)
	var yla := -INF
	var keski := Vector3.ZERO
	var n := 0
	for v: Vector3 in s.v:
		yla = maxf(yla, v.y)
	for v: Vector3 in s.v:
		if v.y > yla - 0.05:
			keski += v
			n += 1
	keski /= maxf(n, 1.0)
	const LEV := VYO_LEV
	const N := 48
	var y := yla + 0.003  # housujen aaltoileva yläreuna jää kokonaan vyön taakse
	# Säteet vyön korkeudelta: vyö on kireä, joten notkot täyttyvät (kupera rengas).
	var sade := PackedFloat32Array()
	var sisa := PackedFloat32Array()  # paidan säde vyön yläreunassa: reuna taittuu paitaa vasten, ettei väliin jää rakoa
	var osat := []
	# Jokaisen rivin painot housuista rivin omalta korkeudelta: selkä taivuttaa yläreunaa ja reisi alareunaa.
	const RIVIT := [[0.06, INF, 0.5], [0.0, 0.0, 0.7], [0.0, 0.0045, 0.9], [0.08, 0.006, 1.25], [0.3, 0.0064, 1.1], [0.5, 0.0066, 1.0],
		[0.7, 0.0064, 1.03], [0.92, 0.006, 1.1], [1.0, 0.0045, 0.7], [1.0, -0.004, 0.5]]
	var osat_rivi := []  # [rivi][kulma]
	for e: Array in RIVIT:
		osat_rivi.append([])
	for i in N:
		var d := Vector3(sin(TAU * i / N), 0, cos(TAU * i / N))
		var r := 0.0
		var luut := {}
		for f: float in [0.1, 0.5, 0.9]:
			var h := _osu(s, Vector3(keski.x, y - LEV * f, keski.z) + d * 0.2, d, 0.2)
			if not h.is_empty():
				r = maxf(r, ((h.p as Vector3) - Vector3(keski.x, (h.p as Vector3).y, keski.z)).length())
				if luut.is_empty() or f == 0.5:
					luut = h.luut
		if luut.is_empty():
			return null
		sade.append(r)
		var ph := _osu(ps, Vector3(keski.x, y - 0.002, keski.z) + d * 0.2, d, 0.2)
		sisa.append(r - 0.004 if ph.is_empty() else minf(r, Vector2(ph.p.x - keski.x, ph.p.z - keski.z).length() - 0.002))
		osat.append(luut)
		for j in RIVIT.size():
			var h := _osu(s, Vector3(keski.x, y - LEV * clampf(RIVIT[j][0], 0.1, 0.98), keski.z) + d * 0.2, d, 0.2)
			(osat_rivi[j] as Array).append(luut if h.is_empty() else h.luut)
	for kerta in 3:
		var b := sade.duplicate()
		for i in N:
			sade[i] = maxf(b[i], (b[(i - 1 + N) % N] + b[(i + 1) % N]) / 2.0)
	var g := _uusi()
	var rivit := []
	for j in RIVIT.size():
		var e: Array = RIVIT[j]
		var rivi := []
		var painot: Array = osat_rivi[j]
		for i in N + 1:
			var d := Vector3(sin(TAU * i / N), 0, cos(TAU * i / N))
			rivi.append([Vector3(keski.x, y - LEV * e[0], keski.z) + d * (sisa[i % N] if e[1] == INF else sade[i % N] + float(e[1])), painot[i % N], VYO * float(e[2]), TYHJA_UV])
		rivit.append(rivi)
	# Rengas: normaalit poispäin keskeltä.
	_rengas(g, s.per, rivit, keski)
	# Solki: kehys, piikki ja vyön pää. Jäykkä: kaikilla pisteillä vatsan keskikohdan painot.
	var z := keski.z + sade[0]
	var luut0: Dictionary = osat[0]
	var ym := y - LEV * 0.5
	var laatikko := func(x: float, yy: float, w: float, h: float, z0: float, z1: float, vari: Color) -> void:
		var a := [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h), Vector2(-w, -h)]
		var r := []
		for e: Array in [[1.0, z0, 0.55], [1.0, z1 - 0.0008, 0.8], [0.82, z1, 1.0], [0.0, z1, 1.0]]:
			var rivi := []
			for q: Vector2 in a:
				rivi.append([Vector3(keski.x + x + q.x * 0.5 * e[0], ym + yy + q.y * 0.5 * e[0], z + e[1]), luut0, vari * float(e[2]), TYHJA_UV])
			r.append(rivi)
		_hila(g, s.per, r, Vector3(0, 0, 1))
	for k: Array in [[-0.021, 0.0, 0.005, 0.05], [0.021, 0.0, 0.005, 0.05], [0.0, 0.0225, 0.042, 0.005], [0.0, -0.0225, 0.042, 0.005], [0.004, 0.0, 0.036, 0.0035]]:
		laatikko.call(k[0], k[1], k[2], k[3], 0.004, 0.0115, NAPPI)
	# Käsirautakotelo vasemmalla edessä ja radiopuhelin kotelossaan oikealla takana.
	_kotelo(g, s, Vector3(keski.x, ym - 0.012, keski.z), sade, osat, 52.0, Vector3(0.062, 0.078, 0.03), true)
	_kotelo(g, s, Vector3(keski.x, ym - 0.034, keski.z), sade, osat, -128.0, Vector3(0.062, 0.125, 0.034), false)
	return _mesh(g, s.per)


## Nahkakotelo vyöllä: pyöristetty laatikko (leveys, korkeus, paksuus) kulmassa aste edestä hahmon vasemmalle.
## Yläosa on kiinni vyössä, ja vyön alla oleva osa saa painot housujen pinnasta: kotelo seuraa pakaraa ja reittä.
static func _kotelo(g: Dictionary, s: Dictionary, o: Vector3, sade: PackedFloat32Array, osat: Array, aste: float, k: Vector3, lappa: bool) -> void:
	var a := deg_to_rad(aste)
	var i := posmod(roundi(a / TAU * sade.size()), sade.size())
	var d := Vector3(sin(a), 0, cos(a))
	var u := Vector3.UP.cross(d)
	var p := o + d * (sade[i] + 0.004)
	var taso := []  # painot 1 cm:n välein vyön keskeltä alas
	for j in 14:
		var h := _osu(s, Vector3(o.x, o.y + 0.02 - j * 0.01, o.z) + d * 0.2, d, 0.2)
		var w: Dictionary = {} if h.is_empty() else (h.luut as Dictionary).duplicate()
		var t := 1.0 if w.is_empty() else 1.0 - smoothstep(1.0, 4.0, float(j))
		for luu: int in w:
			w[luu] *= 1.0 - t
		for luu: int in osat[i]:
			w[luu] = float(w.get(luu, 0.0)) + float(osat[i][luu]) * t
		taso.append(w)
	var muoto := func(koko: Vector2, syv0: float, syv1: float, keski: Vector2, vari: Color) -> void:
		var rivit := []
		for e: Array in [[1.0, syv0, 0.7], [1.0, syv1 - 0.005, 1.0], [0.95, syv1 - 0.0015, 1.5], [0.86, syv1, 1.15], [0.0, syv1 + 0.001, 1.0]]:
			var rivi := []
			for j in 17:
				var t := TAU * (j + 0.5) / 16.0
				var q := Vector2(signf(cos(t)) * pow(absf(cos(t)), 0.35), signf(sin(t)) * pow(absf(sin(t)), 0.35)) * koko * 0.5 * float(e[0]) + keski
				rivi.append([p + u * q.x + Vector3.UP * q.y + d * float(e[1]), taso[clampi(roundi((0.02 - q.y) / 0.01), 0, 13)], vari * float(e[2]), TYHJA_UV])
			rivit.append(rivi)
		_hila(g, s.per, rivit, d)
	muoto.call(Vector2(k.x, k.y), 0.0, k.z, Vector2.ZERO, VYO)
	if lappa:
		muoto.call(Vector2(k.x + 0.004, k.y * 0.55), 0.0, k.z + 0.003, Vector2(0, k.y * 0.24), VYO)
		muoto.call(Vector2(0.011, 0.011), k.z, k.z + 0.0055, Vector2(0, k.y * 0.06), NAPPI)
	else:  # radiopuhelin: kaiutin, valitsin ja lyhyt antenni kotelon suusta
		muoto.call(Vector2(k.x - 0.012, 0.03), 0.004, k.z - 0.006, Vector2(0, k.y * 0.5 + 0.008), Color(0.09, 0.09, 0.1))
		muoto.call(Vector2(k.x + 0.003, 0.014), 0.0, k.z + 0.003, Vector2(0, k.y * 0.18), VYO)
		muoto.call(Vector2(0.012, 0.012), k.z, k.z + 0.0045, Vector2(0, k.y * 0.18), NAPPI)
		muoto.call(Vector2(0.011, 0.05), 0.008, 0.019, Vector2(k.x * 0.28, k.y * 0.5 + 0.04), Color(0.05, 0.05, 0.055))


## Umpinainen rengas: kuten _hila, mutta ulospäin = poispäin akselista jokaisessa kohdassa.
static func _rengas(g: Dictionary, per: int, rivit: Array, keski: Vector3) -> void:
	var m: int = rivit[0].size()
	for r in m - 1:
		var kaista := []
		for j in rivit.size():
			kaista.append([rivit[j][r], rivit[j][r + 1]])
		var p: Vector3 = rivit[3][r][0]
		var a0: int = g.v.size()
		_hila(g, per, kaista, Vector3(p.x - keski.x, 0, p.z - keski.z).normalized())
		for q in range(a0, g.v.size()):  # pehmeä normaali saumojen yli
			var u := Vector3(g.v[q].x - keski.x, 0, g.v[q].z - keski.z).normalized()
			g.n[q] = Vector3(u.x, clampf(g.n[q].y, -1.0, 1.0), u.z).normalized()


# --- Merkkien kuva ---

const TYHJA_UV := Vector2(0.99, 0.99)  # valkoinen kohta kuvassa: pelkkä pisteväri


static func _merkkimateriaali(nimi: String, arvo: String) -> StandardMaterial3D:
	var avain := nimi + "|" + arvo
	if Lukko.on(_kuvat, avain):
		return _kuvat[avain]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.45 if arvo == "vyo" else 0.7
	if arvo != "vyo":
		var img := _piirra(nimi, arvo)
		img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	Lukko.aseta(_kuvat, avain, m)
	return m


## Merkit yhteen kuvaan: hihamerkki (0–0,24; 0–0,38), rintalaatat (0,5–1; 0–0,34), olkalaatta (0–0,49; 0,41–0,61).
static func _piirra(nimi: String, arvo: String) -> Image:
	var img := Image.create(KUVA, KUVA, false, Image.FORMAT_RGBA8)
	img.fill(LAIVASTO)
	img.fill_rect(Rect2i(KUVA - 24, KUVA - 24, 24, 24), Color.WHITE)
	# Hihamerkki: vaalea reunus, sininen pohja ja miekka, jonka kahvana on leijonan pää.
	var ko := Vector2(0.24, 0.38) * KUVA
	img.fill_rect(Rect2i(0, 0, int(ko.x) + 4, int(ko.y) + 4), LANKA)
	var mp := func(p: Vector2) -> Vector2: return Vector2((p.x * 0.5 + 0.5) * ko.x, (0.5 - p.y * 0.5) * ko.y)
	var kuvio := func(pts: Array, vari: Color) -> void:
		var q := PackedVector2Array()
		for p: Vector2 in pts:
			q.append(mp.call(p))
		_monikulmio(img, q, vari)
	var soikio := []
	for i in 48:
		soikio.append(_soikio(TAU * i / 48.0) * Vector2(0.88, 0.925))
	kuvio.call(soikio, SINI)
	kuvio.call([Vector2(-0.2, 0.12), Vector2(0.2, 0.12), Vector2(0.17, -0.62), Vector2(0.0, -0.78), Vector2(-0.17, -0.62)], LANKA)  # terä
	kuvio.call([Vector2(-0.02, 0.1), Vector2(0.02, 0.1), Vector2(0.015, -0.6), Vector2(-0.015, -0.6)], Color(0.5, 0.55, 0.68))  # veriura
	kuvio.call([Vector2(-0.44, 0.2), Vector2(-0.38, 0.12), Vector2(0.38, 0.12), Vector2(0.44, 0.2), Vector2(0.38, 0.24), Vector2(-0.38, 0.24)], LANKA)  # väistin
	kuvio.call(LEIJONA, LANKA)
	kuvio.call([Vector2(0.05, 0.5), Vector2(0.13, 0.525), Vector2(0.14, 0.495), Vector2(0.07, 0.475)], SINI)  # silmä
	for y: float in [0.33, 0.42]:  # harjan suortuvat
		kuvio.call([Vector2(-0.24, y), Vector2(-0.02, y + 0.05), Vector2(-0.02, y + 0.03), Vector2(-0.24, y - 0.025)], SINI)
	# Rintalaatat.
	var laatta := func(alue: Rect2, reuna: float) -> void:
		img.fill_rect(Rect2i(alue), LANKA if reuna > 0.0 else SINI)
		img.fill_rect(Rect2i(alue.grow(-reuna)), SINI)
	var pl := Rect2(0.5 * KUVA, 0, 0.5 * KUVA, 0.21 * KUVA)
	laatta.call(pl, 3.0)
	_teksti(img, Rect2(pl.position + pl.size * Vector2(0.09, 0.12), pl.size * Vector2(0.82, 0.46)), "POLIISI", LANKA)
	_teksti(img, Rect2(pl.position + pl.size * Vector2(0.24, 0.63), pl.size * Vector2(0.52, 0.25)), "POLIS", LANKA)
	var nl := Rect2(0.5 * KUVA, 0.22 * KUVA, 0.5 * KUVA, 0.12 * KUVA)
	laatta.call(nl, 2.0)
	_teksti(img, Rect2(nl.position + nl.size * Vector2(0.08, 0.24), nl.size * Vector2(0.84, 0.54)), nimi, LANKA)
	# Olkalaatta: u = kaulasta olkapäähän. Laatta 115 mm = 0,485 kuvasta.
	var mm := 0.485 * KUVA / 115.0
	var ol := Rect2(0.005 * KUVA, 0.41 * KUVA, 0.485 * KUVA, 0.2 * KUVA)
	var kaista := func(alku: float, lev: float, vari: Color) -> void:  # alku = mm olkapäästä
		img.fill_rect(Rect2i(Vector2i(int(ol.end.x - (alku + lev) * mm), int(ol.position.y) - 4), Vector2i(maxi(2, roundi(lev * mm)), int(ol.size.y) + 8)), vari)
	match arvo:
		"nimismies":  # leveä kaluuna, kaksi kapeaa ja leijona
			kaista.call(6.0, 22.0, Color(0.72, 0.74, 0.78))
			for k in 5:  # tammenlehväkuvio kaluunassa
				var y0 := ol.position.y + ol.size.y * (k + 0.5) / 5.0
				_monikulmio(img, _lehti(Vector2(ol.end.x - 17.0 * mm, y0), Vector2(8.0 * mm, ol.size.y * 0.075)), Color(0.32, 0.34, 0.4))
			kaista.call(32.0, 7.0, Color(0.72, 0.74, 0.78))
			kaista.call(43.0, 7.0, Color(0.72, 0.74, 0.78))
			var q := PackedVector2Array()
			for p: Vector2 in preload("res://scripts/lakit.gd").LEIJONA:  # leijona pystyssä kaulaan päin
				q.append(Vector2(ol.end.x - 64.0 * mm - p.y * 11.0 * mm, ol.get_center().y + p.x * ol.size.y * 0.3))
			_monikulmio(img, q, Color(0.78, 0.8, 0.84))
		"vanhempi":
			kaista.call(14.0, 5.0, LANKA)
	return img


## Leijonan pää sivulta (katsoo merkin oikealle), harja ja kruununkaltaiset karvat päälaella.
const LEIJONA := [Vector2(-0.2, 0.24), Vector2(-0.3, 0.36), Vector2(-0.24, 0.42), Vector2(-0.34, 0.52), Vector2(-0.24, 0.58), Vector2(-0.3, 0.7), Vector2(-0.16, 0.68), Vector2(-0.14, 0.82),
	Vector2(-0.02, 0.72), Vector2(0.06, 0.82), Vector2(0.1, 0.68), Vector2(0.2, 0.6), Vector2(0.36, 0.52), Vector2(0.4, 0.45), Vector2(0.3, 0.425), Vector2(0.22, 0.43), Vector2(0.34, 0.38),
	Vector2(0.28, 0.33), Vector2(0.16, 0.34), Vector2(0.2, 0.24)]


static func _lehti(o: Vector2, r: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		q.append(o + Vector2(cos(a) * r.x, sin(a) * r.y * (1.0 if i % 2 == 0 else 1.5)))
	return q


## Monikulmio kuvaan juova kerrallaan, reuna pehmennetty (3 x 3 näytettä kuvapisteessä).
static func _monikulmio(img: Image, p: PackedVector2Array, vari: Color) -> void:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	var x0 := maxi(0, int(r.position.x))
	var lev := mini(img.get_width(), int(r.end.x) + 1) - x0
	if lev <= 0:
		return
	for y in range(maxi(0, int(r.position.y)), mini(img.get_height(), int(r.end.y) + 1)):
		var osuu := PackedInt32Array()
		osuu.resize(lev)
		for k in 3:
			var yy := y + (k + 0.5) / 3.0
			var leikkaa := PackedFloat32Array()
			for i in p.size():
				var a := p[i]
				var b := p[(i + 1) % p.size()]
				if (a.y > yy) != (b.y > yy):
					leikkaa.append(a.x + (yy - a.y) / (b.y - a.y) * (b.x - a.x))
			leikkaa.sort()
			for j in range(0, leikkaa.size() - 1, 2):  # näytteet kohdissa x + 1/6, 3/6 ja 5/6
				var n0 := maxi(0, ceili((leikkaa[j] - x0) * 3.0 - 0.5))
				var n1 := mini(lev * 3 - 1, floori((leikkaa[j + 1] - x0) * 3.0 - 0.5))
				for n in range(n0, n1 + 1):
					osuu[n / 3] += 1
		for x in lev:
			if osuu[x] > 0:
				img.set_pixel(x0 + x, y, img.get_pixel(x0 + x, y).lerp(vari, osuu[x] / 9.0))


## Teksti kuvaan pelin oletusfontilla: kirjaimet venytetään alueen korkuisiksi, leveys enintään alueen leveys (keskelle).
static func _teksti(img: Image, alue: Rect2, teksti: String, vari: Color) -> void:
	if teksti == "":
		return
	const KOKO := 64
	var ts := TextServerManager.get_primary_interface()
	var f := ThemeDB.fallback_font.get_rids()[0]
	var koko := Vector2i(KOKO, 0)
	var maski := Image.create(KOKO * (teksti.length() + 1), KOKO * 2, false, Image.FORMAT_L8)
	var x := 4.0
	for ch in teksti:
		var gi := ts.font_get_glyph_index(f, KOKO, ch.unicode_at(0), 0)
		ts.font_render_glyph(f, koko, gi)
		var ti := ts.font_get_glyph_texture_idx(f, koko, gi)
		if ti >= 0:
			var lahde := ts.font_get_texture_image(f, koko, ti)
			var uv := ts.font_get_glyph_uv_rect(f, koko, gi)
			var at := Vector2i(int(x), KOKO + 20) + Vector2i(ts.font_get_glyph_offset(f, koko, gi))
			for yy in int(uv.size.y):
				for xx in int(uv.size.x):
					var a := lahde.get_pixel(int(uv.position.x) + xx, int(uv.position.y) + yy).a
					var kohta := at + Vector2i(xx, yy)
					if a > 0.0 and Rect2i(Vector2i.ZERO, maski.get_size()).has_point(kohta):
						maski.set_pixelv(kohta, Color(maxf(a, maski.get_pixelv(kohta).r), 0, 0))
		x += ts.font_get_glyph_advance(f, KOKO, gi).x
	var y0 := maski.get_height()  # kirjainten rajat
	var y1 := 0
	var x0 := maski.get_width()
	var x1 := 0
	for yy in maski.get_height():
		for xx in mini(int(x) + 8, maski.get_width()):
			if maski.get_pixel(xx, yy).r > 0.05:
				y0 = mini(y0, yy)
				y1 = maxi(y1, yy + 1)
				x0 = mini(x0, xx)
				x1 = maxi(x1, xx + 1)
	if x1 <= x0:
		return
	var kaytto := Rect2i(x0, y0, x1 - x0, y1 - y0)
	var pala := maski.get_region(kaytto)
	var kork := int(alue.size.y)
	var lev := mini(int(alue.size.x), int(float(kaytto.size.x) / kaytto.size.y * kork * 1.25))
	pala.resize(maxi(lev, 1), maxi(kork, 1), Image.INTERPOLATE_LANCZOS)
	var o := Vector2i(int(alue.get_center().x - lev / 2.0), int(alue.position.y))
	for yy in pala.get_height():
		for xx in pala.get_width():
			var a := pala.get_pixel(xx, yy).r
			if a > 0.02:
				var kohta := o + Vector2i(xx, yy)
				img.set_pixelv(kohta, img.get_pixelv(kohta).lerp(vari, clampf(a, 0.0, 1.0)))
