extends RefCounted
## Syötävät ruoat välikohtauksiin (#161 kuistin iltaruoka): grillimakkara ja lämminsavustettu ahven.
## Rakennettu umpinaisista paloista (CLAUDE.md: syötävä esine): jokainen pala on oma suljettu kappale, jolla on oma
## päätypinta (leikkauspinnassa lihan väri), joten haukku = pala piiloon (`palat`), eikä ontto sisus näy.
## Kehys: tarttumakohta origossa, ruoka jatkuu -Z:aan (kädestä suuta kohti), +Y ylös. Ensimmäinen haukattava pala on
## kauimpana kädestä (`palat[0]`).
## Esikuvat: 00-ideat-netista.md (lämminsavustettu kala: kupari-kullanruskea, kiiltävä nahka, evät; grillimakkara:
## ruskea, grilliraidat, sinappiraita kuten Hakan makkarakoju).

const B := preload("res://scripts/build.gd")

const SEG := 18  # poikkileikkauksen kärkiä


## Raa'an makkaran kuori päältä ja alta, ja nuotiolla paistetun sävy: raaka * NUOTIO_SAVY = paistettu kuori. Laavun
## välianimaatio (cutscene.gd makkara) tummentaa raakaa makkaraa materiaalin sävyllä kohti tätä ja vaihtaa sitten
## valmiiseen "nuotio"-makkaraan, jonka kuori on leivottu samoilla väreillä.
const MAKKARA_RAAKA := [Color(0.93, 0.6, 0.55), Color(0.8, 0.47, 0.43)]
const NUOTIO_SAVY := Color(0.66, 0.5, 0.3)


## Grillimakkara 15 x 2,8 cm kolmena palana (5 cm), päät pyöristetty. tila: "grilli" = vinot grilliraidat ja
## sinappiraita, "raaka" = vaaleanpunainen kuori ilman raitoja ja sinappia (paistetaan nuotiolla), "nuotio" = tikun
## nokassa paistettu: ruskea kuori, jossa tummempia kärähtäneitä läikkiä (ei grilliraitoja), ja sinappiraita.
## Palauttaa juuren; `palat` (meta) = [kärki, keski, kädenpuoleinen].
static func makkara(tila := "grilli") -> Node3D:
	var root := Node3D.new()
	root.name = "Makkara"
	var r := 0.014
	var skin_top := Color(0.66, 0.33, 0.15)
	var skin_bot := Color(0.38, 0.17, 0.07)
	if tila != "grilli":
		skin_top = MAKKARA_RAAKA[0]
		skin_bot = MAKKARA_RAAKA[1]
		if tila == "nuotio":
			skin_top *= NUOTIO_SAVY
			skin_bot *= NUOTIO_SAVY
	var meat := Color(0.92, 0.7, 0.62)
	var mustard := Color(0.96, 0.76, 0.1)
	var palat: Array = []
	for i in 3:
		var z0 := -0.15 + i * 0.05  # kärjen puoli
		var z1 := z0 + 0.05
		var prof: Array = []
		if i == 0:  # pyöreä kärki
			for k in 5:
				var a := PI * 0.5 * k / 4.0
				prof.append(Vector2(z0 + r * (1.0 - cos(a)), r * sin(a) + 0.0005))
		else:
			prof.append(Vector2(z0, r))
		if i == 2:  # pyöreä kädenpuoleinen pää
			for k in 5:
				var a := PI * 0.5 * k / 4.0
				prof.append(Vector2(z1 - r + r * sin(a), r * cos(a) + 0.0005))
		else:
			prof.append(Vector2(z1, r))
		var col := func(p: Vector3, ang: float) -> Color:
			var up := (sin(ang) + 1.0) * 0.5
			var c := skin_bot.lerp(skin_top, up)
			if tila == "grilli":
				# Grilliraidat: vinot tummat raidat ylä- ja kylkipinnalla 2,2 cm välein.
				var s := fposmod(p.z * 45.0 + cos(ang) * 0.6, 1.0)
				if up > 0.3 and s < 0.22:
					c = c.darkened(0.6)
			elif tila == "nuotio":
				# Liekin kärventämät läikät epäsäännöllisesti ympäri kuorta.
				var s := sin(p.z * 260.0 + ang * 2.0) * sin(p.z * 115.0 - ang * 3.0)
				if s > 0.45:
					c = c.darkened(0.45)
			return c
		var pala := Node3D.new()
		pala.name = "Pala%d" % i
		root.add_child(pala)
		# Leikkauspinta (lihan väri) kärjen puolella; kärkipalassa pää on kuorta.
		_lathe(pala, _tiheys(prof, 0.0025), 1.0, 1.0, col, meat if i > 0 else Color(), Color())
		if tila == "raaka":
			palat.append(pala)
			continue
		# Sinappiraita: siksak-nauha päällä, jokaisella palalla oma osuutensa (ei yli palan rajan).
		var za := z0 + (0.012 if i == 0 else 0.001)
		var zb := z1 - (0.012 if i == 2 else 0.001)
		var n := 6
		var prev := Vector3.ZERO
		for k in n + 1:
			var z := lerpf(za, zb, k / float(n))
			var x := 0.004 * (1.0 if (k + i * n) % 2 == 0 else -1.0)
			var ang := PI * 0.5 - x / r
			var q := Vector3(cos(ang) * (r + 0.0012), sin(ang) * (r + 0.0012), z)
			if k > 0:
				B.tube(pala, prev, q, 0.0021, mustard)
				B.mesh(pala, B.sphere(0.0021, 6), q, mustard)
			prev = q
		palat.append(pala)
	root.set_meta("palat", palat)
	return root


## Lämminsavustettu ahven 24 cm: pää ja pyrstö jäävät, runko syödään kolmena palana kyljestä (pyrstön puolelta alkaen),
## jolloin alta paljastuu ruoto (selkäranka ja ruodot): syöty kala on pää, ruoto ja pyrstö, ei irrallinen pala.
## Kupari-kullanruskea nahka, tummempi selkä ja vaaleampi vatsa, ahvenen tummat poikkijuovat, piikkinen etuselkäevä ja
## pehmeä takaselkäevä, rinta-, vatsa- ja peräevät, haarainen pyrstö, silmät, kiduskansi ja suu. Leikkauspinnoissa
## vaalea kalanliha. Palauttaa juuren; `palat` (meta) = [takarunko, keskirunko, eturunko], `paa` (meta) = pää,
## `palan_z` (meta) = palojen keskikohtien z (haukun kohta kyljessä).
static func savukala() -> Node3D:
	var root := Node3D.new()
	root.name = "Savukala"
	var back := Color(0.34, 0.19, 0.07)
	var side := Color(0.8, 0.5, 0.18)
	var belly := Color(0.94, 0.76, 0.44)
	var flesh := Color(0.97, 0.92, 0.8)
	var fin := Color(0.62, 0.34, 0.12)
	var bone := Color(0.93, 0.88, 0.74)
	var wx := 0.42  # kala on kapea: leveys suhteessa korkeuteen
	var col := func(p: Vector3, ang: float) -> Color:
		var up := (sin(ang) + 1.0) * 0.5
		var c := belly.lerp(side, smoothstep(0.0, 0.55, up)).lerp(back, smoothstep(0.55, 1.0, up))
		# Ahvenen poikkijuovat kyljissä (näkyvät savustettunakin tummina varjoina).
		if up > 0.45 and fposmod(-p.z * 30.0, 1.0) < 0.3 and p.z < -0.055 and p.z > -0.17:
			c = c.darkened(0.28)
		# Kiilto: nahka kiiltää kyljen yläosassa.
		if up > 0.62 and up < 0.7:
			c = c.lightened(0.16)
		return c
	# Rungon profiili (z, puolikorkeus); kärki (suu) z = 0, pyrstön kärki z = -0.238. Palojen rajat z = -0.108, -0.14, -0.172.
	var body := [Vector2(-0.05, 0.029), Vector2(-0.075, 0.031), Vector2(-0.108, 0.0282), Vector2(-0.125, 0.0255),
		Vector2(-0.14, 0.022), Vector2(-0.156, 0.0175), Vector2(-0.172, 0.0125), Vector2(-0.185, 0.009),
		Vector2(-0.196, 0.008)]
	var paa := Node3D.new()
	paa.name = "Paa"
	root.add_child(paa)
	_lathe(paa, _tiheys([Vector2(0.0, 0.004), Vector2(-0.008, 0.012), Vector2(-0.02, 0.02), Vector2(-0.035, 0.026),
		Vector2(-0.05, 0.029)], 0.004), wx, 1.0, col, Color(), flesh.darkened(0.15))
	# Silmät molemmin puolin, kiduskannen kaari ja suun rako.
	for s in [-1.0, 1.0]:
		B.mesh(paa, B.sphere(0.0046, 10), Vector3(s * 0.0083, 0.008, -0.016), Color(0.88, 0.8, 0.55))
		B.mesh(paa, B.sphere(0.0026, 8), Vector3(s * 0.0118, 0.008, -0.016), Color(0.05, 0.04, 0.03))
		var prev := Vector3.ZERO
		for k in 6:
			var t := k / 5.0
			var y := lerpf(0.02, -0.02, t)
			var z := -0.038 - 0.007 * sin(t * PI)
			var q := Vector3(s * (sqrt(maxf(0.0, 1.0 - pow(y / 0.0265, 2.0))) * 0.0265 * wx + 0.0004), y, z)
			if k > 0:
				B.tube(paa, prev, q, 0.0007, Color(0.28, 0.13, 0.05))
			prev = q
	B.mesh(paa, B.boxm(Vector3(0.0105, 0.0014, 0.009)), Vector3(0, -0.0015, -0.004), Color(0.2, 0.08, 0.03))
	# Ruoto rungon sisällä (näkyy vasta, kun runko on syöty): selkäranka päästä pyrstöön, nikamat ja vinot ruodot ylös ja
	# alas (taaksepäin kallellaan, 0,75 rungon puolikorkeudesta, jotta ne pysyvät nahan sisällä). Sarjakuvamaisen paksu,
	# jotta se erottuu kaukaakin.
	var ruoto := Node3D.new()
	ruoto.name = "Ruoto"
	root.add_child(ruoto)
	var spine_y := 0.002
	B.tube(ruoto, Vector3(0, spine_y, -0.046), Vector3(0, spine_y, -0.19), 0.0034, bone)
	var z := -0.058
	while z > -0.166:
		B.mesh(ruoto, B.sphere(0.0045, 8), Vector3(0, spine_y, z), bone.lightened(0.1))  # nikama
		for sy in [1.0, -1.0]:
			var tz := z - 0.011
			var h := _korkeus(body, tz) * 0.75
			B.tube(ruoto, Vector3(0, spine_y, z), Vector3(0, sy * h, tz), 0.0016, bone)
		z -= 0.0125
	var palat: Array = []
	var nimet := ["Eturunko", "Keskirunko", "Takarunko"]
	var rajat := [[0, 2], [2, 4], [4, 6]]  # body-indeksit: palan alku ja loppu
	for j in 3:
		var pala := Node3D.new()
		pala.name = nimet[j]
		root.add_child(pala)
		# Etupää liittyy päähän tai edelliseen palaan (ei paljastu: syödään pyrstön puolelta), takapäässä liha.
		_lathe(pala, _tiheys(body.slice(rajat[j][0], rajat[j][1] + 1), 0.004), wx, 1.0, col, Color(), flesh)
		palat.push_front(pala)
	# Evät: etuselkäevä (piikit ja tumma kalvo), rinta- ja vatsaevät eturungossa; takaselkäevä keskirungossa; peräevä
	# takarungossa (jokainen evä palansa rajojen sisällä, ettei se jää ilmaan palan lähdettyä).
	var front: Node3D = palat[2]
	_flat(front, [Vector2(-0.054, 0.028), Vector2(-0.058, 0.052), Vector2(-0.07, 0.054), Vector2(-0.085, 0.049),
		Vector2(-0.1, 0.042), Vector2(-0.106, 0.028)], 0.0, Color(0.42, 0.22, 0.08), Color(0.2, 0.1, 0.04), 0.028, 7)
	for s in [-1.0, 1.0]:
		_flat(front, [Vector2(-0.052, -0.004), Vector2(-0.07, 0.0), Vector2(-0.078, -0.012), Vector2(-0.062, -0.012)],
			s * 0.0118, fin.lightened(0.1), fin.darkened(0.1), -0.004, 0)  # rintaevä kyljessä
		_flat(front, [Vector2(-0.06, -0.026), Vector2(-0.078, -0.04), Vector2(-0.082, -0.032), Vector2(-0.075, -0.026)],
			s * 0.004, fin, fin.darkened(0.2), -0.026, 0)  # vatsaevä
	_flat(palat[1], [Vector2(-0.111, 0.027), Vector2(-0.115, 0.04), Vector2(-0.124, 0.042), Vector2(-0.134, 0.035),
		Vector2(-0.139, 0.021)], 0.0, fin, fin.darkened(0.25), 0.024, 0)
	_flat(palat[0], [Vector2(-0.142, -0.02), Vector2(-0.146, -0.031), Vector2(-0.161, -0.026), Vector2(-0.166, -0.013)],
		0.0, fin, fin.darkened(0.25), -0.017, 0)
	# Pyrstö jää ruodon jatkeeksi: pyrstönvarsi (etupäässä liha, paljastuu takarungon lähtiessä) ja haarainen evä.
	var tail := Node3D.new()
	tail.name = "Pyrsto"
	root.add_child(tail)
	_lathe(tail, _tiheys(body.slice(6), 0.004), wx, 1.0, col, flesh, Color())
	_flat(tail, [Vector2(-0.192, 0.0), Vector2(-0.193, 0.008), Vector2(-0.215, 0.028), Vector2(-0.238, 0.035),
		Vector2(-0.226, 0.0), Vector2(-0.238, -0.035), Vector2(-0.215, -0.028), Vector2(-0.193, -0.008)], 0.0, fin,
		fin.darkened(0.3), 0.0, 0)
	root.set_meta("palat", palat)
	root.set_meta("paa", paa)
	root.set_meta("palan_z", [-0.156, -0.124, -0.079])
	return root


## Profiilin puolikorkeus kohdassa z (lineaarisesti pisteiden välillä).
static func _korkeus(prof: Array, z: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if z <= a.x and z >= b.x:
			return lerpf(a.y, b.y, (a.x - z) / maxf(a.x - b.x, 1e-6))
	return (prof[-1] as Vector2).y


## Ohut kaksipuolinen evä YZ-tasossa kohdassa x: pts = ääriviiva (z, y) viuhkana ensimmäisestä pisteestä (kupera tai
## tähtimäinen). Väri tummuu tyvestä (base_y) kärkeen. spines > 0: piikit kalvon reunaan (ahvenen etuselkäevä).
static func _flat(parent: Node3D, pts: Array, x: float, base: Color, tip: Color, base_y: float, spines: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for p: Vector2 in pts:
		far = maxf(far, absf(p.y - base_y))
	var v := func(p: Vector2) -> Vector3: return Vector3(x, p.y, p.x)
	var c := func(p: Vector2) -> Color: return base.lerp(tip, absf(p.y - base_y) / maxf(far, 1e-4))
	for k in range(1, pts.size() - 1):
		var tri := [pts[0], pts[k], pts[k + 1]]
		for side in [1.0, -1.0]:
			_tri(st, v.call(tri[0]), v.call(tri[1]), v.call(tri[2]), Vector3(side, 0, 0),
				[c.call(tri[0]), c.call(tri[1]), c.call(tri[2])])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	parent.add_child(mi)
	# Piikit: tyvestä yläreunan yli (pts[1..-2] = yläreuna).
	for k in spines:
		var u := k / float(maxi(1, spines - 1))
		var top: Vector2 = _along(pts.slice(1, pts.size() - 1), u)
		var root := Vector2(top.x, base_y - 0.002)
		B.tube(parent, v.call(root), v.call(top + Vector2(0, 0.003)), 0.0006, tip.darkened(0.3))


## Murtoviivan piste osuudella u (0..1) pituudesta.
static func _along(line: Array, u: float) -> Vector2:
	var total := 0.0
	for i in line.size() - 1:
		total += (line[i] as Vector2).distance_to(line[i + 1])
	var want := u * total
	for i in line.size() - 1:
		var d: float = (line[i] as Vector2).distance_to(line[i + 1])
		if want <= d or i == line.size() - 2:
			return (line[i] as Vector2).lerp(line[i + 1], clampf(want / maxf(d, 1e-6), 0.0, 1.0))
		want -= d
	return line[-1]


## Profiilin tihennys: renkaita vähintään step välein (raidat ja juovat tarvitsevat pisteitä pituussuunnassa).
## Välit pehmennetään (Catmull-Rom), jotta kylki ei ole kulmikas.
static func _tiheys(prof: Array, step: float) -> Array:
	var out: Array = [prof[0]]
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var p0: Vector2 = prof[maxi(0, i - 1)]
		var p3: Vector2 = prof[mini(prof.size() - 1, i + 2)]
		var n := maxi(1, ceili(absf(b.x - a.x) / step))
		for k in range(1, n + 1):
			var t := k / float(n)
			var q := 0.5 * ((2.0 * a) + (-p0 + b) * t + (2.0 * p0 - 5.0 * a + 4.0 * b - p3) * t * t
				+ (-p0 + 3.0 * a - 3.0 * b + p3) * t * t * t)
			out.append(Vector2(lerpf(a.x, b.x, t), maxf(q.y, 0.0003)))
	return out


## Pyörähdyskappale Z-akselin suuntaan: prof = [(z, puolikorkeus)], poikkileikkaus ellipsi (leveys wx, korkeus hy).
## col(p, kulma) antaa pisteen värin (kulma 0 = sivu, PI/2 = selkä). cap0/cap1 = päätypintojen värit (prof alku/loppu);
## Color() (läpinäkyvä musta) = sama kuin nahka. Kolmioiden kiertosuunta valitaan normaalin mukaan.
static func _lathe(parent: Node3D, prof: Array, wx: float, hy: float, col: Callable, cap0: Color, cap1: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(i: int, k: int) -> Vector3:
		var a := TAU * k / SEG
		var pr: Vector2 = prof[i]
		return Vector3(cos(a) * pr.y * wx, sin(a) * pr.y * hy, pr.x)
	var nrm := func(i: int, k: int) -> Vector3:
		var a := TAU * k / SEG
		var i0 := maxi(0, i - 1)
		var i1 := mini(prof.size() - 1, i + 1)
		var dz: float = (prof[i1] as Vector2).x - (prof[i0] as Vector2).x
		var dr: float = (prof[i1] as Vector2).y - (prof[i0] as Vector2).y
		var slope := -dr / dz if absf(dz) > 1e-6 else 0.0
		return Vector3(cos(a) / wx, sin(a) / hy, slope).normalized()
	for i in prof.size() - 1:
		for k in SEG:
			var a0 := TAU * k / SEG
			var a1 := TAU * (k + 1) / SEG
			var p00: Vector3 = ring.call(i, k)
			var p01: Vector3 = ring.call(i, k + 1)
			var p10: Vector3 = ring.call(i + 1, k)
			var p11: Vector3 = ring.call(i + 1, k + 1)
			var n00: Vector3 = nrm.call(i, k)
			var n01: Vector3 = nrm.call(i, k + 1)
			var n10: Vector3 = nrm.call(i + 1, k)
			var n11: Vector3 = nrm.call(i + 1, k + 1)
			var n := (n00 + n11).normalized()
			_tri(st, p00, p10, p11, n, [col.call(p00, a0), col.call(p10, a0), col.call(p11, a1)], [n00, n10, n11])
			_tri(st, p00, p11, p01, n, [col.call(p00, a0), col.call(p11, a1), col.call(p01, a1)], [n00, n11, n01])
	# Päätypinnat: umpinainen pala.
	for e in [[0, cap0, 1.0], [prof.size() - 1, cap1, -1.0]]:
		var i: int = e[0]
		var pr: Vector2 = prof[i]
		if pr.y < 1e-4:
			continue
		var c: Color = e[1]
		var dz: float = (prof[1] as Vector2).x - (prof[0] as Vector2).x if i == 0 else \
			(prof[i] as Vector2).x - (prof[i - 1] as Vector2).x
		var n := Vector3(0, 0, -signf(dz)) if i == 0 else Vector3(0, 0, signf(dz))
		var ctr := Vector3(0, 0, pr.x)
		for k in SEG:
			var a0 := TAU * k / SEG
			var a1 := TAU * (k + 1) / SEG
			var p0: Vector3 = ring.call(i, k)
			var p1: Vector3 = ring.call(i, k + 1)
			if c.a > 0.0:
				var rim := c.darkened(0.12)
				_tri(st, ctr, p0, p1, n, [c, rim, rim])
			else:
				_tri(st, ctr, p0, p1, n, [col.call(ctr, PI * 0.5) * 0.9, col.call(p0, a0), col.call(p1, a1)])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	parent.add_child(mi)
	return mi


## Kolmio normaalilla ja väreillä; kiertosuunta käännetään niin, että etupuoli on normaalin puolella
## (Godot: etupuoli myötäpäivään).
## ns = pisteiden omat normaalit (pyöreä pinta), muuten n kaikille.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, cols: Array, ns: Array = []) -> void:
	var order := [0, 1, 2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		order = [0, 2, 1]
	var pts := [a, b, c]
	for j: int in order:
		st.set_color(cols[j])
		st.set_normal(ns[j] if ns.size() == 3 else n)
		st.add_vertex(pts[j])
