extends RefCounted
## Kajaanin muut muistomerkit verkoiksi (tools/patsaat/veista.gd tallentaa ne tiedostoihin assets/kajaani/patsaat/<nimi>.res):
## Suuri aika, Saattue, veteraanien lippukivi, Unkarilaisten ääni, vapaussodan paasi, jääkärien lohkare ja Louis Sparren kivi.
## Mitat ja muodot Visit Kajaanin ja Commonsin valokuvista (docs/tekijanoikeudet.md). Etupuoli on +Z, maan pinta y = 0.
## Materiaalit ovat vain nimiä: scripts/kajaani_patsaat.gd antaa niille pelin pinnat (pronssi, graniitti, puu).

const Muoto := preload("res://scripts/muoto.gd")

static var _mat := {}


static func mat(nimi: String, sav := Color(0.5, 0.5, 0.5)) -> StandardMaterial3D:
	if not _mat.has(nimi):
		var m := StandardMaterial3D.new()
		m.resource_name = nimi
		m.albedo_color = sav
		m.roughness = 0.6
		_mat[nimi] = m
	return _mat[nimi]


## Lohkottu kivi: tasot = [[y, puoli_x, puoli_z, siirto_x, siirto_z], ...] alhaalta ylös, eks = kulmikkuus, karheus = lohkopinnan
## epätasaisuus (m). Päällys on sileämpi (sahattu), jos paalla < 1.
static func lohkare(m: Muoto, tasot: Array, karheus: float, mt: Material, siemen: int, eks := 7.0, paalla := 1.0, n := 56, askel := 0.055, taite := 24.0) -> void:
	var iso := FastNoiseLite.new()
	iso.seed = siemen
	iso.frequency = 2.6
	iso.fractal_octaves = 2
	var pieni := FastNoiseLite.new()
	pieni.seed = siemen + 7
	pieni.noise_type = FastNoiseLite.TYPE_CELLULAR
	pieni.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	pieni.frequency = 7.0
	var siirra := func(p: Vector3, ulos: Vector3, k: float) -> Vector3:
		return p + ulos * karheus * k * (iso.get_noise_3dv(p) * 1.5 + pieni.get_noise_3dv(p) * 0.55)
	var g := []
	for i in tasot.size() - 1:
		var a: Array = tasot[i]
		var b: Array = tasot[i + 1]
		var kpl := maxi(1, roundi(absf(float(b[0]) - float(a[0])) / askel))
		for k in kpl + (1 if i == tasot.size() - 2 else 0):
			var t := float(k) / kpl
			var c := Vector3(lerpf(a[3] if a.size() > 3 else 0.0, b[3] if b.size() > 3 else 0.0, t), lerpf(a[0], b[0], t), lerpf(a[4] if a.size() > 4 else 0.0, b[4] if b.size() > 4 else 0.0, t))
			var r := _tasavali(Muoto.soikio(c, Vector3(lerpf(a[1], b[1], t), 0, 0), Vector3(0, 0, lerpf(a[2], b[2], t)), n * 6, eks), n)
			for j in n:
				r[j] = siirra.call(r[j], ((r[j] - c) * Vector3(1, 0, 1)).normalized(), 1.0)
			g.append(r)
	var yla: PackedVector3Array = g[-1]
	var kesk := Muoto._keski(yla)
	for s: float in [0.93, 0.7, 0.4, 0.0]:
		var r := PackedVector3Array()
		for p in yla:
			var q := kesk.lerp(p, s)
			q.y = lerpf(q.y, kesk.y, 0.5)
			r.append(siirra.call(q, Vector3.UP, paalla))
		g.append(r)
	m.hila(g, mt, false, taite)


## Kehä tasavälein: superellipsin omat pisteet kasautuvat kulmiin, ja suora etupinta jäisi ilman pisteitä.
static func _tasavali(r: PackedVector3Array, n: int) -> PackedVector3Array:
	var koko := 0.0
	for j in r.size():
		koko += r[j].distance_to(r[(j + 1) % r.size()])
	var out := PackedVector3Array()
	var j := 0
	var kulj := 0.0
	for k in n:
		var kohta := koko * k / n
		while kulj + r[j].distance_to(r[(j + 1) % r.size()]) < kohta:
			kulj += r[j].distance_to(r[(j + 1) % r.size()])
			j += 1
		out.append(r[j].lerp(r[(j + 1) % r.size()], (kohta - kulj) / r[j].distance_to(r[(j + 1) % r.size()])))
	return out


static func laatikko(m: Muoto, kesk: Vector3, koko: Vector3, mt: Material, pyor := 0.012, kierto := Basis.IDENTITY) -> void:
	var perus := m.tf
	m.tf = perus * Transform3D(kierto, kesk)
	var x := koko.z / 2.0
	var y := koko.y / 2.0
	m.levy(Muoto.pyorista([Vector2(-x, -y), Vector2(x, -y), Vector2(x, y), Vector2(-x, y)], pyor, 2), koko.x / 2.0, pyor, mt, 0.0, 2)
	m.tf = perus


# --- Suuri aika, Urho Kekkosen muistomerkki (Pekka Kauhanen 1990) ---------------------------------------------------------------

static func suuriaika() -> Muoto:
	var m := Muoto.new()
	var p := mat("pronssi_ruskea", Color(0.3, 0.24, 0.2))
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(1.28, 0.0), Vector2(1.0, 0.5), Vector2(0.72, 0.505)], p, 48, 30.0)
	# Kartio kapenee, putki kiertyy solmuun ja avautuu ylöspäin suppiloksi: yksi jatkuva pinta.
	var pol := [Vector3(0, 0.5, 0), Vector3(0, 1.5, 0), Vector3(0, 2.6, 0), Vector3(0, 3.35, 0), Vector3(0.03, 3.85, 0.0), Vector3(0.28, 4.17, 0.06), Vector3(0.68, 4.33, 0.02),
		Vector3(0.8, 4.66, -0.16), Vector3(0.58, 4.98, -0.34), Vector3(0.72, 5.2, -0.5), Vector3(1.08, 5.26, -0.34), Vector3(1.2, 5.24, 0.04), Vector3(0.95, 5.24, 0.36),
		Vector3(0.52, 5.34, 0.42), Vector3(0.17, 5.62, 0.24), Vector3(0.03, 6.05, 0.06), Vector3(0, 6.6, 0), Vector3(0, 7.3, 0), Vector3(0, 8.0, 0)]
	var kaari := Muoto.kaari(pol, 8)
	var sade := func(t: float) -> float:
		var q: Vector3 = kaari[clampi(roundi(t * (kaari.size() - 1)), 0, kaari.size() - 1)]
		var i := t * (pol.size() - 1)
		if i < 3.4:
			return lerpf(0.71, 0.265, pow(clampf((q.y - 0.5) / 2.9, 0.0, 1.0), 0.82))
		return lerpf(0.265, 0.43, smoothstep(6.0, 8.0, q.y)) if i > 14.0 else 0.265
	m.putki(pol, sade, p, 32, 8)
	# Suppilon suu on ontto.
	m.sorvi(Vector3(0, 8.002, 0), Vector3.DOWN, [Vector2(0.43, 0.0), Vector2(0.39, 0.0), Vector2(0.36, 0.5), Vector2(0.0, 0.5)], mat("tumma", Color(0.05, 0.05, 0.05)), 32, 30.0)
	return m


# --- Saattue (Armas Hutri) ------------------------------------------------------------------------------------------------------

## Pystyssä seisova pitkäkaulainen lintu: kulmikas vartalo, kapeneva kaula, pää ja pitkä nokka etuviistoon ylös (+X).
static func _lintu(m: Muoto, k: Vector3, h: float, lev: float, mt: Material, nousu := 0.5, kaanto := 0.0) -> void:
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.UP, kaanto), k)
	var nk := Vector2(cos(nousu), sin(nousu))
	var paa := Vector2(0.12, h - 0.1)
	var r := []
	for o: Array in [[Vector2(0, 0), 0.21, 0.17, 6.0], [Vector2(0, h * 0.3), 0.2, 0.165, 6.0], [Vector2(-0.01, h * 0.55), 0.165, 0.14, 5.0], [Vector2(-0.02, h * 0.72), 0.125, 0.11, 4.0],
			[Vector2(-0.01, h * 0.84), 0.1, 0.088, 3.0], [Vector2(0.03, h - 0.24), 0.1, 0.088, 2.6], [paa, 0.118, 0.1, 2.5], [paa + nk * 0.12, 0.1, 0.088, 2.8], [paa + nk * 0.2, 0.076, 0.07, 3.5],
			[paa + nk * 0.4, 0.056, 0.052, 4.0], [paa + nk * 0.6, 0.03, 0.032, 4.0]]:
		r.append(o)
	var g := []
	for i in r.size():
		var a: Vector2 = r[maxi(i - 1, 0)][0]
		var b: Vector2 = r[mini(i + 1, r.size() - 1)][0]
		var t := (b - a).normalized() if i > 0 else Vector2.UP * -1.0
		if i > 5:
			t = t.lerp(nk, 0.6).normalized()
		var sivu := Vector2(t.y, -t.x)  # etupuolelle
		var c: Vector2 = r[i][0]
		g.append(Muoto.soikio(Vector3(c.x, c.y, 0), Vector3(sivu.x, sivu.y, 0) * float(r[i][1]) * lev, Vector3(0, 0, float(r[i][2]) * lev), 24, r[i][3]))
	m.loft(g, mt, true, 40.0)
	for sz: float in [-1.0, 1.0]:  # silmät koholla
		var e := paa + nk * 0.05 + Vector2(-nk.y, nk.x) * 0.035
		m.sorvi(Vector3(e.x, e.y, sz * 0.088 * lev), Vector3(0.1, 0.15, sz), [Vector2(0.05, -0.02), Vector2(0.046, 0.006), Vector2(0.036, 0.02), Vector2(0.02, 0.03), Vector2(0.0, 0.034)], mt, 16, 60.0)
	# Nokan rako.
	for sz: float in [-1.0, 1.0]:
		m.tanko(Vector3(paa.x + nk.x * 0.22, paa.y + nk.y * 0.22 - 0.012, sz * 0.052 * lev), Vector3(paa.x + nk.x * 0.58, paa.y + nk.y * 0.58 - 0.006, sz * 0.027 * lev), 0.006, mt)
	m.tf = perus


static func saattue() -> Muoto:
	var m := Muoto.new()
	var p := mat("pronssi_vihrea", Color(0.27, 0.35, 0.3))
	lohkare(m, [[-0.4, 1.5, 0.75], [0.1, 1.45, 0.7]], 0.02, mat("graniitti", Color(0.55, 0.54, 0.52)), 3, 9.0, 0.1)
	for o: Array in [[Vector3(0.66, 0, 0.12), 3.0, 1.35, 0.46, 0.0], [Vector3(0.38, 0, -0.2), 2.86, 1.2, 0.42, 0.06], [Vector3(0.1, 0, 0.12), 2.3, 1.15, 0.6, -0.08], [Vector3(-0.12, 0, -0.22), 2.1, 1.15, 0.62, 0.1],
			[Vector3(-0.42, 0, 0.14), 2.42, 1.4, 0.85, 0.0], [Vector3(-0.68, 0, -0.16), 2.02, 1.2, 0.7, 0.12], [Vector3(-0.94, 0, 0.1), 1.72, 1.2, 0.6, -0.05]]:
		_lintu(m, (o[0] as Vector3) + Vector3(0, 0.08, 0), o[1], o[2], p, o[3], o[4])
	# Kantamukset ja levyt lintujen välissä.
	laatikko(m, Vector3(1.02, 0.82, 0.12), Vector3(0.46, 0.74, 0.42), p, 0.02)
	laatikko(m, Vector3(0.14, 0.7, 0.0), Vector3(0.3, 1.25, 0.16), p, 0.02)
	laatikko(m, Vector3(-0.98, 0.72, 0.2), Vector3(0.3, 0.6, 0.3), p, 0.02)
	laatikko(m, Vector3(0.53, 0.95, 0.24), Vector3(0.05, 1.75, 0.13), p, 0.012)
	laatikko(m, Vector3(-0.3, 0.75, 0.22), Vector3(0.05, 1.35, 0.13), p, 0.012)
	return m


# --- Veteraanimuistomerkki (Erkki Vähämaa 1990) -----------------------------------------------------------------------------------

static func lippu() -> Muoto:
	var m := Muoto.new()
	var vaalea := mat("graniitti_vaalea", Color(0.64, 0.61, 0.6))
	var tumma := mat("graniitti_tumma", Color(0.36, 0.36, 0.38))
	lohkare(m, [[-0.4, 1.86, 1.0], [0.42, 1.82, 0.96]], 0.035, mat("graniitti", Color(0.55, 0.54, 0.52)), 11, 12.0, 0.08, 72)
	var y0 := 0.6
	var kork := 1.75
	var aalto := func(x: float) -> float: return 0.17 * sin((x + 1.15) / 2.3 * TAU * 0.98 + 0.5) - 0.04
	var normi := func(x: float) -> Vector3:
		var d: float = (aalto.call(x + 0.01) - aalto.call(x - 0.01)) / 0.02
		return Vector3(-d, 0, 1).normalized()
	var piste := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, aalto.call(x)) + (normi.call(x) as Vector3) * z
	var xs := [-1.15, -0.56, -0.14, 1.15]
	var ys := [y0, y0 + 0.68, y0 + 1.1, y0 + kork]
	for i in 3:
		for j in 3:
			var risti := i == 1 or j == 1
			var n := maxi(3, roundi((xs[i + 1] - xs[i]) / 0.07))
			for z: float in [0.08, -0.08]:
				var g := []
				for r in 3:
					var y := lerpf(ys[j], ys[j + 1], r / 2.0)
					var rivi := PackedVector3Array()
					for k in n + 1:
						rivi.append(piste.call(lerpf(xs[i], xs[i + 1], float(k) / n), y, z - (signf(z) * 0.006 if risti else 0.0)))
					g.append(rivi)
				m.avoin(g, tumma if risti else vaalea, Vector3(0, 0, signf(z)), 60.0)
	for o: Array in [[y0, Vector3.DOWN], [y0 + kork, Vector3.UP]]:  # ala- ja yläreuna
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for k in 34:
			var x := lerpf(-1.15, 1.15, k / 33.0)
			a.append(piste.call(x, o[0], 0.08))
			b.append(piste.call(x, o[0], -0.08))
		m.avoin([a, b], vaalea, o[1], 60.0)
	for x: float in [-1.15, 1.15]:
		m.avoin([PackedVector3Array([piste.call(x, y0, 0.08), piste.call(x, y0 + kork, 0.08)]), PackedVector3Array([piste.call(x, y0, -0.08), piste.call(x, y0 + kork, -0.08)])], vaalea, Vector3(signf(x), 0, 0))
	for x: float in [-0.75, 0.75]:
		laatikko(m, (piste.call(x, 0.5, 0.0) as Vector3), Vector3(0.2, 0.26, 0.11), vaalea, 0.008)
	return m


# --- Unkarilaisten ääni (Antal Krupiczer 1991) --------------------------------------------------------------------------------------

static func unkari() -> Muoto:
	var m := Muoto.new()
	var hirsi := mat("hirsi", Color(0.27, 0.21, 0.17))
	var tammi := mat("tammi", Color(0.27, 0.12, 0.11))
	# Porraskehikko: ristikkäin ladotut veistetyt hirret, joiden päät työntyvät ulos.
	for k in 4:
		var y := 0.13 + k * 0.5
		for sz: float in [-1.0, 1.0]:
			laatikko(m, Vector3(0.03 * sz, y, sz * (1.42 - k * 0.3)), Vector3(4.1 - k * 0.5, 0.27, 0.3), hirsi, 0.03, Basis(Vector3.UP, 0.012 * sz * (k - 1.5)))
			laatikko(m, Vector3(sz * (1.55 - k * 0.24), y + 0.25, 0.02 * sz), Vector3(0.28, 0.25, 3.5 - k * 0.62), hirsi, 0.03, Basis(Vector3.UP, 0.01 * sz * (k - 1.2)))
		laatikko(m, Vector3(0, y + 0.12, 0), Vector3(3.0 - k * 0.45, 0.5, 2.6 - k * 0.55), hirsi, 0.02)
	for sz: float in [-1.0, 1.0]:
		laatikko(m, Vector3(0, 2.14, sz * 0.33), Vector3(2.7, 0.27, 0.32), hirsi, 0.03)
	# Kaksi alaspäin levenevää veistettyä pylvästä: vaakaveisto, kyljessä pullistuma ja yläpään ulkoreunassa hammastus.
	for sx: float in [-1.0, 1.0]:
		var g := []
		var y := 2.2
		var kork := 10.0 if sx < 0.0 else 9.5
		while y <= kork + 0.001:
			var t := (y - 2.2) / (kork - 2.2)
			var hx := lerpf(0.13, 0.085, t) + 0.22 * pow(1.0 - t, 5.0) + 0.075 * exp(-pow((y - 6.5) / 0.32, 2.0))
			var hz := lerpf(0.19, 0.085, t) + 0.1 * pow(1.0 - t, 4.0)
			var x := sx * (0.56 + 0.12 * (1.0 - t) * (1.0 - t) + 0.05 * t)
			var hammas := 0.03 * absf(sin(y * 11.0)) * smoothstep(7.4, 7.9, y) * (1.0 - smoothstep(kork - 0.4, kork - 0.2, y))
			var ve := 0.006 * sin(y * 52.0)
			g.append(Muoto.soikio(Vector3(x + sx * (hammas + (0.045 * exp(-pow((y - 6.5) / 0.3, 2.0)))), y, 0), Vector3(hx + hammas + ve, 0, 0), Vector3(0, 0, hz + ve), 20, 5.0))
			y += 0.0605
		m.loft(g, tammi, true, 28.0)
	# Poikkipuu, pienoiskatto ja kello.
	laatikko(m, Vector3(0, 5.95, 0), Vector3(1.1, 0.2, 0.26), hirsi, 0.02)
	laatikko(m, Vector3(0, 6.1, 0.1), Vector3(0.95, 0.05, 0.3), hirsi, 0.01, Basis(Vector3.RIGHT, 0.35))
	laatikko(m, Vector3(0, 6.1, -0.1), Vector3(0.95, 0.05, 0.3), hirsi, 0.01, Basis(Vector3.RIGHT, -0.35))
	var kello := mat("pronssi_vihrea", Color(0.27, 0.35, 0.3))
	m.sorvi(Vector3(0, 5.66, 0), Vector3.DOWN, [Vector2(0, 0), Vector2(0.09, 0.01), Vector2(0.13, 0.06), Vector2(0.15, 0.2), Vector2(0.175, 0.34), Vector2(0.24, 0.47), Vector2(0.25, 0.5), Vector2(0.21, 0.5), Vector2(0.12, 0.2), Vector2(0, 0.12)], kello, 28, 60.0)
	m.tanko(Vector3(0, 5.4, 0), Vector3(0, 5.08, 0), 0.018, kello, 0.03)
	m.putki([Vector3(-0.42, 5.72, 0), Vector3(-0.2, 5.84, 0), Vector3(0, 5.8, 0), Vector3(0.2, 5.84, 0), Vector3(0.42, 5.72, 0)], 0.03, kello, 8, 4)
	m.tanko(Vector3(0, 5.86, 0), Vector3(0, 5.62, 0), 0.035, kello)
	return m


# --- Vapaussodan muistomerkki (Graniitti Oy 1921) --------------------------------------------------------------------------------------

static func vapaus() -> Muoto:
	var m := Muoto.new()
	var g := mat("graniitti_vaalea", Color(0.64, 0.61, 0.6))
	lohkare(m, [[-0.4, 1.1, 0.62], [0.22, 1.05, 0.58]], 0.03, mat("graniitti", Color(0.55, 0.54, 0.52)), 21, 9.0, 0.2)
	# Paasi: karkea kylki, etupinta lähes tasainen, yläreuna porrastettu.
	lohkare(m, [[0.2, 0.8, 0.34], [2.36, 0.76, 0.31]], 0.012, g, 22, 14.0, 0.5, 72, 0.05)
	lohkare(m, [[2.34, 0.7, 0.27], [2.47, 0.69, 0.265]], 0.012, g, 23, 14.0, 0.5, 72, 0.05)
	var z := 0.335
	var ko := mat("kohokuva", Color(0.5, 0.48, 0.46))
	for sx: float in [-1.0, 1.0]:
		# Kivääri: piippu, tukki ja perä vinosti ristiin.
		var a := Vector3(sx * 0.5, 1.08, z)
		var b := Vector3(-sx * 0.36, 2.02, z)
		var s := (b - a).normalized()
		var n := Vector3(-s.y, s.x, 0)
		m.tanko(a.lerp(b, 0.4), b, 0.012, ko)
		m.loft([Muoto.soikio(a, n * 0.055, Vector3(0, 0, 0.018), 12), Muoto.soikio(a.lerp(b, 0.16), n * 0.036, Vector3(0, 0, 0.018), 12), Muoto.soikio(a.lerp(b, 0.24), n * 0.02, Vector3(0, 0, 0.018), 12), Muoto.soikio(a.lerp(b, 0.32), n * 0.026, Vector3(0, 0, 0.02), 12), Muoto.soikio(a.lerp(b, 0.78), n * 0.018, Vector3(0, 0, 0.016), 12)], ko)
		# Havunoksa kaartuu kiväärin sivulla.
		var ok := []
		for k in 7:
			var t := k / 6.0
			ok.append(Vector3(sx * (0.2 + 0.4 * sin(PI * (0.15 + t * 0.62))), 1.12 + t * 0.92, z))
		m.putki(ok, 0.009, ko, 6, 3)
		var kaari := Muoto.kaari(ok, 4)
		for k in range(1, kaari.size() - 1):
			var ta := (kaari[k + 1] - kaari[k - 1]).normalized()
			for p: float in [-1.0, 1.0]:
				var su := (ta * 0.75 + Vector3(-ta.y, ta.x, 0) * p * 0.7).normalized()
				m.tanko(kaari[k], kaari[k] + su * 0.085, 0.008, ko, 0.002, 6)
	# Kypärä ristin yläpuolella.
	m.loft([Muoto.soikio(Vector3(0, 1.98, z - 0.01), Vector3(0.17, 0, 0), Vector3(0, 0, 0.05), 20), Muoto.soikio(Vector3(0, 2.0, z - 0.01), Vector3(0.165, 0, 0), Vector3(0, 0, 0.05), 20), Muoto.soikio(Vector3(0, 2.015, z - 0.01), Vector3(0.115, 0, 0), Vector3(0, 0, 0.048), 20), Muoto.soikio(Vector3(0, 2.07, z - 0.01), Vector3(0.105, 0, 0), Vector3(0, 0, 0.045), 20), Muoto.soikio(Vector3(0, 2.115, z - 0.01), Vector3(0.06, 0, 0), Vector3(0, 0, 0.03), 20)], ko)
	return m


# --- Jääkärimuistomerkin lohkare (Ensio Seppänen 1983) -------------------------------------------------------------------------------------

static func jaakarikivi() -> Muoto:
	var m := Muoto.new()
	var puna := mat("graniitti_puna", Color(0.6, 0.36, 0.31))
	# Harmaa viistetty jalusta ja sen päällä yksi iso, karkeasti lohkottu punainen graniitti.
	lohkare(m, [[-0.4, 1.75, 1.1], [0.0, 1.72, 1.08], [0.5, 1.42, 0.9]], 0.0, mat("graniitti_harmaa", Color(0.47, 0.49, 0.51)), 31, 12.0, 0.0, 48, 0.25, 30.0)
	lohkare(m, [[0.48, 1.24, 0.74], [1.3, 1.18, 0.68], [2.3, 1.1, 0.6], [2.98, 1.05, 0.56]], 0.06, puna, 33, 9.0, 0.35, 88, 0.075)
	# Kolmiolaatta: yläreuna kiven etureunan tasalla, kärki jalustassa.
	var y1 := 3.04
	var kol := PackedVector2Array([Vector2(-0.02, y1), Vector2(-0.02, 0.46), Vector2(0.02, 0.46), Vector2(0.02, y1)])
	kol = PackedVector2Array()
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.RIGHT, -0.065) * Basis(Vector3.UP, -PI / 2.0), Vector3(0, 0, 0.79))
	for q: Vector2 in Muoto.pyorista([Vector2(-0.82, y1), Vector2(0.0, 0.46), Vector2(0.82, y1)], 0.02, 3):
		kol.append(q)
	m.levy(kol, 0.07, 0.008, mat("graniitti_harmaa"))
	m.tf = perus
	# Ketjut kiven etureunoissa.
	var ter := mat("teras", Color(0.6, 0.6, 0.62))
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			var c := Vector3(sx * 0.98, 2.4 - k * 0.105, 0.69 + k * 0.012)
			var u := Vector3(0.036, 0, 0) if k % 2 == 0 else Vector3(0, 0, 0.036)
			m.putki([c + Vector3(0, 0.07, 0), c + u + Vector3(0, 0.035, 0), c + u - Vector3(0, 0.035, 0), c - Vector3(0, 0.07, 0), c - u - Vector3(0, 0.035, 0), c - u + Vector3(0, 0.035, 0)], 0.011, ter, 6, 3, true)
	return m


# --- Louis Sparren muistokivi (1980) ---------------------------------------------------------------------------------------------------------

static func sparre() -> Muoto:
	var m := Muoto.new()
	# Litteä luonnonkivi: suora etupinta, vasemmalta oikealle vino yläreuna.
	lohkare(m, [[-0.3, 0.74, 0.25], [0.0, 0.72, 0.24], [0.45, 0.69, 0.22, 0.01], [0.78, 0.63, 0.19, 0.03], [0.9, 0.5, 0.17, 0.08], [0.98, 0.3, 0.13, 0.05], [1.02, 0.14, 0.08, 0.02]], 0.035, mat("luonnonkivi", Color(0.42, 0.41, 0.4)), 41, 4.5, 1.0, 64, 0.05, 26.0)
	var p := mat("pronssi_tumma", Color(0.16, 0.17, 0.18))
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0.06, 0.66, 0.235))
	laatikko(m, Vector3.ZERO, Vector3(0.44, 0.32, 0.06), p, 0.006)
	for sx: float in [-1.0, 1.0]:
		laatikko(m, Vector3(sx * 0.212, 0, 0.031), Vector3(0.012, 0.31, 0.006), p, 0.002)
		laatikko(m, Vector3(0, sx * 0.152, 0.031), Vector3(0.43, 0.012, 0.006), p, 0.002)
		for sy: float in [-1.0, 1.0]:
			m.sorvi(Vector3(sx * 0.185, sy * 0.125, 0.029), Vector3.BACK, [Vector2(0.016, 0.0), Vector2(0.014, 0.007), Vector2(0.0, 0.011)], mat("messinki", Color(0.45, 0.3, 0.2)), 12)
	m.tf = perus
	return m


# --- Hiljaiset päivät II (Harry Kivijärvi 1985) ja Evakkokivi (1991) ---------------------------------------------------------------------------

static func hiljaiset() -> Muoto:
	var m := Muoto.new()
	var musta := mat("graniitti_musta", Color(0.13, 0.13, 0.14))
	laatikko(m, Vector3(0, 0.06, 0), Vector3(2.2, 0.18, 1.4), musta, 0.008)
	# Kaksi lohkopintaista pylvästä: sivut sahattu suoriksi, etu- ja yläpinta lohkottu.
	lohkare(m, [[0.14, 0.27, 0.27, -0.45, 0.0], [1.1, 0.262, 0.255, -0.45, 0.01], [2.2, 0.25, 0.24, -0.46, 0.0]], 0.03, mat("lohkopinta", Color(0.2, 0.2, 0.21)), 51, 12.0, 0.8, 40, 0.06)
	lohkare(m, [[0.14, 0.26, 0.28, 0.45, 0.0], [1.3, 0.255, 0.26, 0.45, -0.01], [2.55, 0.24, 0.25, 0.44, 0.0]], 0.03, mat("lohkopinta"), 52, 12.0, 0.8, 40, 0.06)
	return m


static func evakko() -> Muoto:
	var m := Muoto.new()
	lohkare(m, [[-0.3, 0.86, 0.46], [0.0, 0.84, 0.45], [0.5, 0.8, 0.41, 0.0, -0.01], [0.95, 0.66, 0.34, -0.04, -0.03], [1.15, 0.48, 0.26, -0.08, -0.04], [1.24, 0.24, 0.14, -0.1, -0.04]], 0.045, mat("luonnonkivi_puna", Color(0.5, 0.34, 0.29)), 61, 3.6, 1.0, 64, 0.055, 28.0)
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, 0.6, 0.425))
	laatikko(m, Vector3.ZERO, Vector3(0.62, 0.34, 0.09), mat("pronssi_tumma", Color(0.16, 0.17, 0.18)), 0.006)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			m.sorvi(Vector3(sx * 0.28, sy * 0.14, 0.045), Vector3.BACK, [Vector2(0.014, 0.0), Vector2(0.012, 0.006), Vector2(0.0, 0.01)], mat("messinki", Color(0.45, 0.3, 0.2)), 12)
	m.tf = perus
	return m
