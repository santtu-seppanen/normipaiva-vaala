extends RefCounted
## Torin kioskit (Kajaanin kauppatori): kahvikoju (punamullattu lautakoju valkoisin nurkkalaudoin, harjakatto) ja grilli (valkoinen
## levykoju punaisin reunoin, tasakatto ja lippa). Kojut ovat onttoja: myyjä seisoo luukun takana ja sisällä näkyvät hyllyt, keitin ja
## parila. Kehys: luukku ja asiakkaat +Z:n puolella, origo lattian keskellä. Törmäys ja kyltit tehdään kaupungissa (kajaani.gd
## _tori_kiosk). Kuvat: tools/testit/mallikuvat.tscn --malli=kioski_kahvi,kioski_grilli.

const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")

const PUNAMULTA := Color(0.36, 0.085, 0.050)
const VALKO := Color(0.80, 0.79, 0.75)
const PUNA := Color(0.58, 0.045, 0.035)


static func _pala(m: Muoto, p: Vector3, k: Vector3, mat: Material) -> void:
	var r := []
	for y: float in [-0.5, 0.5]:
		r.append(PackedVector3Array([p + k * Vector3(0.5, y, -0.5), p + k * Vector3(-0.5, y, -0.5), p + k * Vector3(-0.5, y, 0.5), p + k * Vector3(0.5, y, 0.5)]))
	m.loft(r, mat, true, 30.0)


## Seinäpala x- tai z-suuntaan pystylaudoista: a..b seinän pituus, y0..y1 korkeus, c = pinnan paikka, ulos = +1 tai -1. Laudat ovat
## kiinni toisissaan ja joka toinen on 3 mm syvemmällä: avoin rako on kaukaa alle kuvapisteen ja näkyisi mustana
## katkoviivana. nousu > 0 = päätykolmio: seinä jatkuu räystään päälle, harjalla nousu ja kohdassa |s| = b vielä reuna metriä yli y1:n.
static func _laudat(m: Muoto, z_seina: bool, a: float, b: float, y0: float, y1: float, c: float, ulos: float, mats: Array, nousu := 0.0, reuna := 0.0) -> void:
	var n := maxi(1, roundi((b - a) / 0.115))
	var w := (b - a) / n
	var yla := func(s: float) -> float: return y1 + (lerpf(nousu, reuna, absf(s) / b) if nousu > 0.0 else 0.0)
	for i in n:
		_seinapala(m, z_seina, a + i * w, a + (i + 1) * w, y0, yla, c - ulos * 0.003 * float(i % 2), c - ulos * 0.026,
				mats[(i * 7 + int(absf(c) * 10.0)) % mats.size()])
	_seinapala(m, z_seina, a, b, y0, yla, c - ulos * 0.025, c - ulos * 0.043, Pikku._maali(Color(0.62, 0.58, 0.50), 0.8))  # sisäpinta


## Seinän osa s0..s1 pinnasta p0 pintaan p1; yla(s) = yläreunan korkeus (harja kohdassa s = 0).
static func _seinapala(m: Muoto, z_seina: bool, s0: float, s1: float, y0: float, yla: Callable, p0: float, p1: float, mat: Material) -> void:
	var k := [Vector2(s0, y0), Vector2(s1, y0), Vector2(s1, yla.call(s1))]
	if s0 < -0.001 and s1 > 0.001:
		k.append(Vector2(0, yla.call(0.0)))
	k.append(Vector2(s0, yla.call(s0)))
	var r := []
	for d: float in [p0, p1]:
		var rengas := PackedVector3Array()
		for v: Vector2 in k:
			rengas.append(Vector3(v.x, v.y, d) if z_seina else Vector3(d, v.y, v.x))
		r.append(rengas)
	m.loft(r, mat, true, 20.0)


## Kattila tai keitin: lieriö kannella ja hanalla.
static func _keitin(m: Muoto, p: Vector3, r: float, h: float) -> void:
	var kiilto := Pikku._metalli(Color(0.72, 0.73, 0.75), 0.22)
	var musta := Pikku._maali(Color(0.03, 0.03, 0.032), 0.5)
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(r, 0), Vector2(r, 0.02), Vector2(r * 0.96, 0.03), Vector2(r * 0.96, h * 0.82), Vector2(r, h * 0.83), Vector2(r, h * 0.86), Vector2(r * 0.7, h * 0.95), Vector2(r * 0.2, h * 0.98), Vector2(0, h * 0.98)], kiilto, 24, 40.0)
	m.sorvi(p + Vector3(0, h * 0.97, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.018, 0), Vector2(0.024, 0.018), Vector2(0.016, 0.032), Vector2(0, 0.034)], musta, 12)
	m.tanko(p + Vector3(0, 0.07, r * 0.94), p + Vector3(0, 0.07, r + 0.045), 0.010, kiilto, -1.0, 10)
	m.tanko(p + Vector3(0, 0.075, r + 0.035), p + Vector3(0, 0.035, r + 0.035), 0.009, kiilto, -1.0, 10)
	m.tanko(p + Vector3(0, 0.075, r + 0.035), p + Vector3(0, 0.115, r + 0.035), 0.007, musta, -1.0, 8)


static func _muki(m: Muoto, p: Vector3, mat: Material) -> void:
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.026, 0), Vector2(0.036, 0.082), Vector2(0.037, 0.085), Vector2(0.034, 0.085), Vector2(0.026, 0.012), Vector2(0, 0.012)], mat, 14, 40.0)


static func _pullo(m: Muoto, p: Vector3, mat: Material, korkki: Material) -> void:
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.030, 0), Vector2(0.032, 0.006), Vector2(0.032, 0.125), Vector2(0.024, 0.145), Vector2(0.015, 0.152), Vector2(0, 0.152)], mat, 16, 45.0)
	m.sorvi(p + Vector3(0, 0.150, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.017, 0), Vector2(0.015, 0.014), Vector2(0.005, 0.045), Vector2(0, 0.046)], korkki, 12, 45.0)


static func _kahvi(m: Muoto) -> void:
	var pm := [Pikku._maali(PUNAMULTA, 0.92), Pikku._maali(PUNAMULTA.lightened(0.05), 0.92), Pikku._maali(PUNAMULTA.darkened(0.10), 0.92)]
	var valko := Pikku._maali(VALKO, 0.6)
	var huopa := Pikku._maali(Color(0.070, 0.070, 0.075), 0.95)
	var harmaa := Pikku._maali(Color(0.35, 0.34, 0.32), 0.9)
	var hx := 1.3
	var hz := 1.1
	var y1 := 2.3
	_laudat(m, true, -hx, hx, 0.12, y1, -hz, -1.0, pm)
	var nousu := hz * 0.7
	var reuna := nousu - (nousu + 0.30) * hz / 1.70  # katon alapinta seinän kohdalla
	_laudat(m, false, -hz, hz, 0.12, y1, -hx, -1.0, pm, nousu, reuna)
	_laudat(m, false, -hz, hz, 0.12, y1, hx, 1.0, pm, nousu, reuna)
	_laudat(m, true, -hx, -0.8, 0.12, y1, hz, 1.0, pm)
	_laudat(m, true, 0.8, hx, 0.12, y1, hz, 1.0, pm)
	_laudat(m, true, -0.8, 0.8, 0.12, 0.98, hz, 1.0, pm)
	_laudat(m, true, -0.8, 0.8, 1.92, y1, hz, 1.0, pm)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_pala(m, Vector3(x * (hx + 0.004), (y1 + 0.12) / 2.0, z * (hz - 0.042)), Vector3(0.026, y1 - 0.12, 0.10), valko)
			_pala(m, Vector3(x * (hx - 0.036), (y1 + 0.12) / 2.0, z * (hz + 0.004)), Vector3(0.10, y1 - 0.12, 0.026), valko)
			_pala(m, Vector3(x * (hx - 0.18), 0.06, z * (hz - 0.18)), Vector3(0.22, 0.12, 0.22), harmaa)  # harkot
	_pala(m, Vector3(0, 0.10, 0), Vector3(2.5, 0.05, 2.1), Pikku._maali(Color(0.40, 0.30, 0.20), 0.85))  # lattia
	# Luukun pielet, sivuille avatut luukut saranoineen ja tiski.
	for s: float in [-1.0, 1.0]:
		_pala(m, Vector3(s * 0.835, 1.45, hz + 0.010), Vector3(0.09, 1.02, 0.030), valko)
		for i in 4:
			_pala(m, Vector3(s * (0.94 + i * 0.098), 1.45, hz + 0.024 - 0.003 * float(i % 2)), Vector3(0.098, 0.92, 0.020), pm[(i + 1) % 3])
		for y: float in [1.15, 1.75]:
			_pala(m, Vector3(s * 1.085, y, hz + 0.040), Vector3(0.36, 0.07, 0.016), valko)
			_pala(m, Vector3(s * 0.90, y, hz + 0.050), Vector3(0.10, 0.035, 0.006), Pikku._maali(Color(0.03, 0.03, 0.03), 0.5))
		m.putki([Vector3(s * 0.55, 0.985, hz + 0.34), Vector3(s * 0.55, 0.92, hz + 0.18), Vector3(s * 0.55, 0.70, hz + 0.012)], 0.012, Pikku._maali(Color(0.05, 0.05, 0.05), 0.5), 8, 4)
	_pala(m, Vector3(0, 1.945, hz + 0.010), Vector3(1.76, 0.09, 0.030), valko)
	_pala(m, Vector3(0, 1.005, hz + 0.17), Vector3(1.80, 0.036, 0.46), Pikku._puu(Color(0.62, 0.47, 0.30), Vector3.RIGHT, 3.0, 0.45))
	# Katto: huopa ja räystäslaudat.
	for s: float in [-1.0, 1.0]:
		var a := Vector2(s * 1.70, y1 - 0.30)
		var b := Vector2(0.0, y1 + nousu)
		var d := (b - a).normalized()
		var nor := Vector2(-d.y, d.x) * (1.0 if s < 0.0 else -1.0)
		if nor.y < 0.0:
			nor = -nor
		for q: Array in [[0.0, 0.022, Pikku._puu(Color(0.50, 0.36, 0.22), Vector3.RIGHT, 5.0)], [0.022, 0.030, huopa]]:
			var r := []
			for x: float in [-1.9, 1.9]:
				var pr := PackedVector3Array()
				for v: Vector2 in [a + nor * float(q[0]), b + nor * float(q[0]), b + nor * float(q[1]), a + nor * float(q[1])]:
					pr.append(Vector3(x, v.y, v.x))
				r.append(pr)
			m.loft(r, q[2], true, 20.0)
		for k in 5:  # huopakaistojen limitys
			var c := a.lerp(b, k / 5.0 + 0.02) + nor * 0.032
			_pala(m, Vector3(0, c.y, c.x), Vector3(3.80, 0.006, 0.05), Pikku._maali(Color(0.045, 0.045, 0.050), 0.95))
		_pala(m, Vector3(0, a.y - 0.005, a.x + s * 0.012), Vector3(3.84, 0.13, 0.024), valko)
		for x: float in [-1.91, 1.91]:
			var r2 := []
			for dx: float in [-0.012, 0.012]:
				var pr2 := PackedVector3Array()
				for v: Vector2 in [a - nor * 0.09, b - nor * 0.09, b + nor * 0.045, a + nor * 0.045]:
					pr2.append(Vector3(x + dx, v.y, v.x))
				r2.append(pr2)
			m.loft(r2, valko, true, 20.0)
	_pala(m, Vector3(0, y1 + nousu + 0.022, 0), Vector3(3.82, 0.030, 0.20), Pikku._maali(Color(0.09, 0.09, 0.095), 0.6))
	# Sisällä: takahylly mukeineen, keittimet tiskin päässä, pullavadit ja liitutaulu.
	var hylly := Pikku._puu(Color(0.60, 0.48, 0.33), Vector3.RIGHT, 8.0, 0.6)
	for y: float in [1.30, 1.68]:
		_pala(m, Vector3(0, y, -0.94), Vector3(2.2, 0.026, 0.24), hylly)
	for i in 9:
		_muki(m, Vector3(-0.95 + i * 0.10, 1.314, -0.92), Pikku._maali([Color(0.85, 0.84, 0.80), Color(0.12, 0.25, 0.50)][i % 2], 0.25))
	for i in 5:
		m.sorvi(Vector3(0.25 + i * 0.17, 1.694, -0.93), Vector3.UP, [Vector2(0, 0), Vector2(0.058, 0), Vector2(0.060, 0.004), Vector2(0.060, 0.165), Vector2(0.056, 0.170), Vector2(0, 0.170)], Pikku._maali([Color(0.55, 0.05, 0.04), Color(0.55, 0.38, 0.05)][i % 2], 0.4), 18)
	_pala(m, Vector3(0, 1.005, 0.92), Vector3(2.4, 0.036, 0.25), hylly)  # sisätiski
	_keitin(m, Vector3(-0.58, 1.023, 0.925), 0.110, 0.40)
	_keitin(m, Vector3(-0.31, 1.023, 0.925), 0.095, 0.34)
	for i in 6:
		_muki(m, Vector3(-0.80, 1.023 + i * 0.016, 1.26), Pikku._maali(Color(0.85, 0.84, 0.80), 0.3))
	for q: Array in [[0.18, Color(0.46, 0.21, 0.065)], [0.56, Color(0.52, 0.26, 0.08)]]:  # pulla- ja munkkivati
		m.sorvi(Vector3(q[0], 1.023, 1.27), Vector3.UP, [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.155, 0.014), Vector2(0.158, 0.018), Vector2(0.12, 0.008), Vector2(0, 0.008)], Pikku._maali(Color(0.82, 0.81, 0.77), 0.2), 26)
		for k in 8:
			var a2 := k * TAU / 7.0
			var p := Vector3(q[0], 1.031, 1.27) + (Vector3(cos(a2) * 0.088, 0, sin(a2) * 0.088) if k < 7 else Vector3(0, 0.030, 0))
			m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.034, 0.002), Vector2(0.043, 0.014), Vector2(0.038, 0.030), Vector2(0.018, 0.040), Vector2(0, 0.041)], Pikku._maali(q[1], 0.45), 14, 80.0)


static func _grilli(m: Muoto) -> void:
	var valko := Pikku._maali(VALKO, 0.45)
	var valko2 := Pikku._maali(VALKO.darkened(0.12), 0.55)
	var puna := Pikku._maali(PUNA, 0.35)
	var teras := Pikku._metalli(Color(0.66, 0.67, 0.69), 0.28)
	var musta := Pikku._maali(Color(0.03, 0.03, 0.032), 0.5)
	var hx := 1.8
	var hz := 1.2
	var y1 := 2.52
	# Levyseinät: jokainen levy omana kappaleenaan, saumoissa listat.
	var levy := func(p: Vector3, k: Vector3) -> void:
		_pala(m, p, k, valko)
	levy.call(Vector3(0, (0.3 + y1) / 2.0, -hz + 0.02), Vector3(hx * 2.0, y1 - 0.3, 0.04))
	for s: float in [-1.0, 1.0]:
		levy.call(Vector3(s * (hx - 0.02), (0.3 + y1) / 2.0, 0), Vector3(0.04, y1 - 0.3, hz * 2.0))
		levy.call(Vector3(s * 1.5, (0.3 + y1) / 2.0, hz - 0.02), Vector3(0.6, y1 - 0.3, 0.04))
	levy.call(Vector3(0, 0.64, hz - 0.02), Vector3(2.4, 0.68, 0.04))
	levy.call(Vector3(0, (1.92 + y1) / 2.0, hz - 0.02), Vector3(2.4, y1 - 1.92, 0.04))
	for x: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
		_pala(m, Vector3(x, 1.40, -hz - 0.006), Vector3(0.045, 2.2, 0.014), valko2)
		_pala(m, Vector3(x, 0.64, hz + 0.006), Vector3(0.045, 0.68, 0.014), valko2)
	for s: float in [-1.0, 1.0]:
		_pala(m, Vector3(s * (hx + 0.006), 1.40, 0.35), Vector3(0.014, 2.2, 0.045), valko2)
		for z: float in [-1.0, 1.0]:  # kulmalistat
			_pala(m, Vector3(s * (hx - 0.015), 1.40, z * (hz + 0.005)), Vector3(0.07, 2.24, 0.022), puna)
			_pala(m, Vector3(s * (hx + 0.005), 1.40, z * (hz - 0.015)), Vector3(0.022, 2.24, 0.07), puna)
	for q: Array in [[Vector3(0, 0.17, hz + 0.015), Vector3(3.68, 0.26, 0.05)], [Vector3(0, 0.17, -hz - 0.015), Vector3(3.68, 0.26, 0.05)], [Vector3(hx + 0.015, 0.17, 0), Vector3(0.05, 0.26, 2.42)], [Vector3(-hx - 0.015, 0.17, 0), Vector3(0.05, 0.26, 2.42)]]:
		_pala(m, q[0], q[1], puna)
	_pala(m, Vector3(0, 0.10, 0), Vector3(3.5, 0.05, 2.3), Pikku._maali(Color(0.30, 0.30, 0.30), 0.7))
	# Tasakatto: pelti, punainen otsalauta (yläpinta 2,675 kyltin alla) ja huippuimuri.
	_pala(m, Vector3(0, 2.60, 0.1), Vector3(3.86, 0.10, 2.76), Pikku._maali(Color(0.40, 0.41, 0.42), 0.6))
	for q: Array in [[Vector3(0, 2.60, 1.49), Vector3(3.92, 0.17, 0.03)], [Vector3(0, 2.60, -1.29), Vector3(3.92, 0.17, 0.03)], [Vector3(1.945, 2.60, 0.1), Vector3(0.03, 0.17, 2.80)], [Vector3(-1.945, 2.60, 0.1), Vector3(0.03, 0.17, 2.80)]]:
		_pala(m, q[0], q[1], puna)
	m.sorvi(Vector3(-0.95, 2.64, -0.45), Vector3.UP, [Vector2(0, 0), Vector2(0.13, 0), Vector2(0.13, 0.32), Vector2(0.25, 0.34), Vector2(0.25, 0.46), Vector2(0.12, 0.54), Vector2(0, 0.55)], Pikku._metalli(Color(0.42, 0.43, 0.44), 0.55), 22, 35.0)
	# Ovi oikeassa päädyssä ja kaasupullot takana.
	_pala(m, Vector3(hx + 0.012, 1.16, -0.55), Vector3(0.03, 1.94, 0.78), valko2)
	_pala(m, Vector3(hx + 0.022, 1.16, -0.55), Vector3(0.03, 1.86, 0.70), valko)
	m.tanko(Vector3(hx + 0.035, 1.10, -0.26), Vector3(hx + 0.075, 1.10, -0.26), 0.010, teras, -1.0, 8)
	m.tanko(Vector3(hx + 0.070, 1.10, -0.27), Vector3(hx + 0.070, 1.10, -0.37), 0.010, teras, -1.0, 8)
	for x: float in [-1.35, -0.98]:
		m.sorvi(Vector3(x, 0.0, -1.42), Vector3.UP, [Vector2(0, 0), Vector2(0.14, 0), Vector2(0.15, 0.03), Vector2(0.15, 0.40), Vector2(0.12, 0.49), Vector2(0.04, 0.53), Vector2(0.03, 0.60), Vector2(0, 0.60)], Pikku._maali(Color(0.36, 0.38, 0.40), 0.4), 22, 50.0)
		m.sorvi(Vector3(x, 0.50, -1.42), Vector3.UP, [Vector2(0.085, 0), Vector2(0.095, 0), Vector2(0.095, 0.13), Vector2(0.085, 0.13), Vector2(0.085, 0)], Pikku._maali(Color(0.36, 0.38, 0.40), 0.4), 18, 35.0)
	m.putki([Vector3(-1.35, 0.60, -1.42), Vector3(-1.30, 0.74, -1.40), Vector3(-1.16, 0.78, -1.32), Vector3(-1.16, 0.80, -1.19)], 0.009, musta, 7, 4)
	# Luukku: teräspielet, tiski, etulauta hintalappuineen ja ruokalista pielessä.
	for s: float in [-1.0, 1.0]:
		_pala(m, Vector3(s * 1.215, 1.45, hz + 0.004), Vector3(0.05, 0.98, 0.05), teras)
		m.tanko(Vector3(s * 1.15, 1.90, hz + 0.03), Vector3(s * 1.15, 1.92, hz + 0.60), 0.010, teras, -1.0, 8)  # lipan tuki
	_pala(m, Vector3(0, 1.00, hz + 0.20), Vector3(2.60, 0.035, 0.50), teras)
	_pala(m, Vector3(0, 0.970, hz + 0.435), Vector3(2.60, 0.075, 0.018), teras)
	for x: float in [-1.0, 0.0, 1.0]:
		m.putki([Vector3(x, 0.98, hz + 0.40), Vector3(x, 0.86, hz + 0.26), Vector3(x, 0.62, hz + 0.014)], 0.012, teras, 8, 4)
	Pikku.laatta(m, 1.50, 1.50, Vector2(0.44, 0.66), hz + 0.020, 0.02, musta, 0.012)
	var vaalea := Pikku._maali(Color(0.86, 0.84, 0.76), 0.6)
	Pikku.tasoteksti(m, "RUOKALISTA", 0.034, Vector3(1.50, 1.76, hz + 0.0215), Pikku._maali(Color(0.85, 0.60, 0.05), 0.5))
	var rivit := [["Makkaraperunat", "18,-"], ["Lihapiirakka", "9,-"], ["  kahdella nakilla", "14,-"], ["Hampurilainen", "15,-"], ["Höyrynakki", "8,-"], ["Kahvi", "5,-"], ["Limsa 0,33", "7,-"]]
	for i in rivit.size():
		var y := 1.68 - i * 0.066
		Pikku.tasoteksti(m, rivit[i][0], 0.021, Vector3(1.435, y, hz + 0.0215), vaalea)
		Pikku.tasoteksti(m, rivit[i][1], 0.021, Vector3(1.66, y, hz + 0.0215), vaalea)
	# Tiskillä: ketsuppi, sinappi, lautasliinat ja kulho; sisällä parila, rasvakeitin, nakkikattila ja hylly.
	_pullo(m, Vector3(-0.98, 1.018, hz + 0.26), Pikku._maali(Color(0.60, 0.03, 0.02), 0.3), Pikku._maali(Color(0.60, 0.03, 0.02), 0.3))
	_pullo(m, Vector3(-0.89, 1.018, hz + 0.29), Pikku._maali(Color(0.78, 0.50, 0.03), 0.3), Pikku._maali(Color(0.78, 0.50, 0.03), 0.3))
	_pullo(m, Vector3(-0.80, 1.018, hz + 0.26), Pikku._maali(Color(0.80, 0.78, 0.70), 0.3), Pikku._maali(Color(0.10, 0.20, 0.50), 0.3))
	_pala(m, Vector3(0.95, 1.075, hz + 0.27), Vector3(0.13, 0.115, 0.10), teras)
	_pala(m, Vector3(0.95, 1.120, hz + 0.27), Vector3(0.10, 0.060, 0.075), Pikku._maali(Color(0.86, 0.86, 0.84), 0.9))
	_pala(m, Vector3(0, 0.90, -0.82), Vector3(3.2, 0.05, 0.62), teras)
	_pala(m, Vector3(0, 0.50, -0.82), Vector3(3.2, 0.75, 0.56), Pikku._metalli(Color(0.46, 0.47, 0.49), 0.45))
	_pala(m, Vector3(-0.75, 0.955, -0.80), Vector3(0.90, 0.06, 0.50), musta)
	for i in 9:
		m.tanko(Vector3(-1.10 + i * 0.085, 1.000, -0.95), Vector3(-1.10 + i * 0.085, 1.000, -0.80), 0.014, Pikku._maali(Color(0.33, 0.075, 0.035), 0.3), -1.0, 10)
	for s: float in [0.25, 0.60]:
		_pala(m, Vector3(s, 0.98, -0.82), Vector3(0.28, 0.12, 0.46), teras)
		_pala(m, Vector3(s, 1.043, -0.82), Vector3(0.23, 0.006, 0.40), Pikku._maali(Color(0.30, 0.16, 0.025), 0.1))
	_keitin(m, Vector3(1.10, 0.925, -0.80), 0.15, 0.34)
	_pala(m, Vector3(-0.50, 1.95, -0.86), Vector3(1.7, 0.30, 0.55), teras)  # huuva
	_pala(m, Vector3(1.05, 1.62, -1.03), Vector3(1.1, 0.025, 0.26), teras)
	for i in 8:
		m.sorvi(Vector3(0.62 + i * 0.12, 1.635, -1.02), Vector3.UP, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.045, 0.004), Vector2(0.045, 0.105), Vector2(0, 0.108)], Pikku._maali([Color(0.55, 0.05, 0.04), Color(0.10, 0.25, 0.50), Color(0.15, 0.36, 0.10)][i % 3], 0.35), 16)


## Luukun lippa (punavalkoinen pelti) omana verkkonaan: kamera menee sen läpi (kajaani.gd kamerakatto_verkosta).
static func _lippa(m: Muoto) -> void:
	for i in 13:
		_pala(m, Vector3(-1.2 + i * 0.2, 0, 0), Vector3(0.2, 0.024, 0.70), Pikku._maali(PUNA if i % 2 == 0 else VALKO, 0.4))
	_pala(m, Vector3(0, -0.030, 0.345), Vector3(2.6, 0.06, 0.02), Pikku._maali(PUNA, 0.4))


static func kahvikoju() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "kioski_kahvi", _kahvi)
	return n


## Grilli; lipan verkko on lapsi "Lippa".
static func grilli() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "kioski_grilli", _grilli)
	var l := Pikku._osa(n, "kioski_lippa", _lippa)
	l.name = "Lippa"
	l.position = Vector3(0, 2.05, 1.55)
	l.rotation.x = deg_to_rad(15.0)
	return n
