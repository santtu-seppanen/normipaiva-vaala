extends RefCounted
## Kajaanin keskustan kaksi kujaa ja Seurahuoneen julkisivu (kajaani.gd _build_details):
## - Luotikuja Kauppakadulta Välikadulle Kauppakatu 13:n läpi: punaiset lasipaneelit, silta kujan yli, terassit kaiteineen.
## - City-käytävä Kauppakatu 26:n läpi Pohjolankadulle: pilarikäytävä, alempi piha, portaat ja ylempi piha, Club 96.
## Esikuvat (Commons): Bar_alley_in_the_city_center_on_Kajaani.jpg, City-passage_in_Kajaani.jpg,
## Discotheque_Club_96_in_Kajaani.jpg ja Kauppakatu_11_Kajaani_20210421.jpg. Mitat kantakartasta ja laserista 2016 ja 2020,
## talojen pohjat tools/kartta/kajaani_kujat.py:stä (samat kehykset).
##
## Korttelin kehys: u pitkin Kauppakatua, n kadulta pihaan (m). Solmun kehyksessä X = u ja Z = -n (oikeakätinen), joten
## +Z katsoo Kauppakadulle ja y on maaston korkeus (N2000).

const B := preload("res://scripts/build.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Terassi := preload("res://scripts/terassi.gd")
const Liikkeet := preload("res://scripts/vaala_liikkeet.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")

# origo, u-suunta, n-suunta (kajaani_kujat.py K6 ja K11)
const K6 := [Vector2(-360.67, -683.84), Vector2(0.6876, 0.7261), Vector2(0.7261, -0.6876)]
const K11 := [Vector2(-370.99, -666.86), Vector2(-0.6857, -0.7279), Vector2(-0.7279, 0.6857)]

## Kulkuaukot talon läpi: tunniste -> [kehys, u, n alku, n loppu, leveys, yläreuna (N2000)].
const AUKOT := {
	-131: [K6, 18.6, -1.0, 14.5, 4.4, 144.05],
	37896419: [K6, 17.9, 41.8, 55.0, 5.8, 143.75],
	37901712: [K11, 17.55, -1.4, 16.0, 12.1, 144.35],
	-262: [K11, 17.55, 52.0, 70.0, 12.1, 145.95],
}
## Seinänpätkät ilman rakentajan omia ikkunoita: [kehys, u0, n0, u1, n1, alin kerros, ylin kerros] (0 = katutaso). Niissä on
## omat ikkunat (tämä tiedosto) tai toinen talo kiinni.
const EI_IKKUNOITA := {
	-131: [[K6, 0.0, 13.5, 37.0, 13.5, 0, 0], [K6, 14.6, 13.5, 21.2, 13.5, 1, 1]],  # kujan kohdalla sileä valkoinen seinä
	37896419: [[K6, 0.0, 42.8, 37.3, 42.8, 0, 0]],
	37901712: [[K11, 0.0, 15.1, 34.6, 14.4, 0, 0]],
	-262: [[K11, 1.1, 53.0, 35.2, 53.0, 0, 1], [K11, 1.45, 68.7, 35.3, 68.0, 1, 1]],
	-261: [[K11, 23.6, 23.4, 23.6, 53.0, 0, 9]],
	231000628: [[K11, 11.5, 23.4, 11.5, 53.0, 0, 9]],
	37901713: [[K6, 37.0, 0.36, 69.5, 0.62, 1, 1], [K6, 37.0, 0.36, 43.2, 0.41, 2, 9]],
}
## Talon ovi, kun seinän keskellä on kulkuaukko: [kehys, u, n, suunta (+1 pihaan, -1 kadulle)].
const OVET := {
	-131: [K6, 9.25, 0.0, -1],
	37896419: [K6, 29.0, 53.73, 1],
	37901712: [K11, 30.0, -1.03, -1],
	-262: [K11, 29.6, 68.12, 1],
}

const ALUMIINI := Color(0.66, 0.65, 0.63)
const TUMMA := Color(0.15, 0.155, 0.16)
const PRONSSI := Color(0.17, 0.145, 0.125)
const MUSTA := Color(0.055, 0.055, 0.06)
const KERMA := Color(0.84, 0.81, 0.73)
const BETONI := Color(0.60, 0.57, 0.50, B.PINTA_BETONI)
const TERAS := Color(0.36, 0.37, 0.39)

const PIHA_ALA := 141.38  # City-käytävän alempi piha
const PIHA_YLA := 142.94
const MUURI_N := 23.4  # tukimuuri ja portaiden alin askelma
const PORTAAT_N := 25.8  # ylin askelma
const PORTAAT_U := [15.1, 19.9]
const PIHA_U := [11.5, 23.6]


static func piste(k: Array, u: float, n: float) -> Vector2:
	return (k[0] as Vector2) + (k[1] as Vector2) * u + (k[2] as Vector2) * n


## Talon kulkuaukot paikallisessa kehyksessä: [a, b, puolileveys, yläreuna].
static func aukot(id: int) -> Array:
	if not AUKOT.has(id):
		return []
	var s: Array = AUKOT[id]
	return [[piste(s[0], s[1], s[2]), piste(s[0], s[1], s[3]), float(s[4]) / 2.0, float(s[5])]]


static func ei_ikkunoita(id: int) -> Array:
	return EI_IKKUNOITA.get(id, []).map(func(s: Array) -> Array: return [piste(s[0], s[1], s[2]), piste(s[0], s[3], s[4]), s[5], s[6]])


## [paikka seinässä, ulkonormaali] tai tyhjä.
static func ovi(id: int) -> Array:
	if not OVET.has(id):
		return []
	var s: Array = OVET[id]
	return [piste(s[0], s[1], s[2]), (s[0][2] as Vector2) * float(s[3])]


## Kappaleet, joista seinä a -> b koostuu, kun aukot leikkaavat sen: [alku, loppu, alareuna]. Ilman aukkoja koko seinä.
static func seinan_osat(a: Vector2, b: Vector2, y0: float, y1: float, aukot_: Array) -> Array:
	for o: Array in aukot_:
		var x: Variant = Geometry2D.segment_intersects_segment(a, b, o[0], o[1])
		if x == null or float(o[3]) <= y0 or float(o[3]) >= y1:
			continue
		var d := (b - a).normalized()
		var vino := absf(d.cross(((o[1] as Vector2) - o[0]).normalized()))
		var hw := float(o[2]) / maxf(vino, 0.2)
		var p: Vector2 = (x as Vector2) - d * hw
		var q: Vector2 = (x as Vector2) + d * hw
		var out := [[p, q, o[3]]]
		if (p - a).dot(d) > 0.02:
			out.append([a, p, y0])
		if (b - q).dot(d) > 0.02:
			out.append([q, b, y0])
		return out
	return [[a, b, y0]]


## Onko seinän kohta q (puolileveys vara) kulkuaukossa, kun kohteen alareuna on ala.
static func aukossa(q: Vector2, vara: float, ala: float, aukot_: Array) -> bool:
	for o: Array in aukot_:
		if ala < float(o[3]) and Geometry2D.get_closest_point_to_segment(q, o[0], o[1]).distance_to(q) < float(o[2]) + vara:
			return true
	return false


## Kulkuaukon suu kadulla (A-telineet ja muut irtotavarat väistävät): aukon pää ja 5 m sen edessä.
static func suulla(p: Vector2) -> bool:
	for s: Array in AUKOT.values():
		for e: Array in [[s[2], -1.0], [s[3], 1.0]]:
			var a := piste(s[0], s[1], e[0])
			var b := piste(s[0], s[1], e[0] + e[1] * 5.0)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < float(s[4]) / 2.0 + 0.6:
				return true
	return false


## Onko paikka jossakin kulkuaukossa (talon pohjan sisällä, mutta ulkona).
static func kaytavassa(p: Vector2) -> bool:
	for id: int in AUKOT:
		if aukossa(p, 0.0, -INF, aukot(id)):
			return true
	return false


static func ikkunaton(q: Vector2, kerros: int, patkat: Array) -> bool:
	for s: Array in patkat:
		if kerros >= int(s[2]) and kerros <= int(s[3]) and Geometry2D.get_closest_point_to_segment(q, s[0], s[1]).distance_to(q) < 0.6:
			return true
	return false


## City-käytävän piha kahteen tasoon (kajaani.gd _init): korkeusmallissa pihan porras on tasoittunut loivaksi rinteeksi.
## Ruudukko on 4 m, joten alempi taso ulottuu tukimuurin taakse ja sen peittää ylemmän pihan laatta (_city).
static func maasto(k: Node3D) -> void:
	# Taulukot paikallisiksi muokkauksen ajaksi: jäsenen kautta jokainen sijoitus kopioisi koko ruudukon.
	var korkeus: PackedFloat32Array = k._h
	var koodit: PackedByteArray = k._codes
	k._h = PackedFloat32Array()
	k._codes = PackedByteArray()
	var x0: float = k._x0
	var z0: float = k._z0
	var ruutu: float = k._cell
	var nx: int = k._nx
	for j in range(int((-720.0 - z0) / ruutu), int((-600.0 - z0) / ruutu)):
		for i in range(int((-450.0 - x0) / ruutu), int((-360.0 - x0) / ruutu)):
			var r := Vector2(x0 + i * ruutu, z0 + j * ruutu) - (K11[0] as Vector2)
			var u := r.dot(K11[1])
			var n := r.dot(K11[2])
			if u < 6.5 or u > 28.6 or n < 11.0 or n > 66.0:
				continue
			korkeus[j * nx + i] = PIHA_ALA - 0.05 if n < 29.4 else PIHA_YLA - 0.04
			koodit[j * nx + i] = k.PAVED
	# Luotikuja päällystetty seinästä seinään (korkeus maastomallista sellaisenaan).
	for j in range(int((-740.0 - z0) / ruutu), int((-660.0 - z0) / ruutu)):
		for i in range(int((-350.0 - x0) / ruutu), int((-290.0 - x0) / ruutu)):
			var r := Vector2(x0 + i * ruutu, z0 + j * ruutu) - (K6[0] as Vector2)
			var u := r.dot(K6[1])
			var n := r.dot(K6[2])
			if u > 9.0 and u < 27.0 and n > 2.0 and n < 52.0:
				koodit[j * nx + i] = k.PAVED
	k._h = korkeus
	k._codes = koodit


static func rakenna(k: Node3D) -> void:
	_luotikuja(k)
	_city(k)
	_seurahuone(k)
	# Laserpuut pois kortteleiden sisältä: leivonta rajasi puut OSM:n pohjilla, joista puuttuivat matalat pihasiivet.
	for a: Array in [[K6, 0.0, 36.0, 14.0, 42.0], [K11, 2.0, 33.0, 16.0, 52.0]]:
		var u: float = a[1] + 4.0
		while u < float(a[2]) + 2.0:
			var n: float = a[3] + 4.0
			while n < float(a[4]) + 2.0:
				k._tree_clear_spots.append([piste(a[0], minf(u, float(a[2]) - 4.0), minf(n, float(a[4]) - 4.0)), 5.7])
				n += 8.0
			u += 8.0


static func _kehys(k: Node3D, kh: Array, nimi: String) -> Node3D:
	var n := Node3D.new()
	n.name = nimi
	var u: Vector2 = kh[1]
	var s: Vector2 = -(kh[2] as Vector2)
	n.transform = Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(s.x, 0, s.y)), Vector3(kh[0].x, 0, kh[0].y))
	k.add_child(n)
	return n


static func _maa(k: Node3D, kh: Array, u: float, n: float) -> float:
	var p := piste(kh, u, n)
	return k.h(p.x, p.y)


static func _verkko(r: Node3D, m: Mesh, aine: Material, nimi := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if nimi != "":
		mi.name = nimi
	mi.mesh = m
	mi.material_override = aine
	r.add_child(mi)
	return mi


static func _runko(r: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	r.add_child(b)
	return b


# --- Luotikuja ---------------------------------------------------------------------------------------------------

const KUJA_U := [15.0, 20.8]
const KUJA_N := [13.5, 42.8]
const SILTA_N := [28.2, 33.3]
const SILTA_U := [12.8, 23.3]
const SILTA_Y := [144.15, 148.1]
const SEINA_Y := 145.82
const PUNAINEN := Color(0.50, 0.055, 0.06)
## Kujan seinien ovet (n): vasen = Seurahuoneen puoli (u 20,8), oikea = Kirkkokadun puoli.
const KUJA_OVET := {0: [17.0, 31.0], 1: [20.6, 31.0]}
## Terassikaiteiden pätkät (n alku, n loppu); sillan alla kulku pöytiin ja oville.
const KAITEET := [[15.6, 27.8], [33.9, 40.0]]
const KAIDE_U := [16.75, 19.05]
const POYDAT := [[15.9, 24.3], [15.9, 26.6], [15.9, 35.3], [15.9, 37.7], [19.95, 17.2], [19.95, 22.6], [19.95, 25.4], [19.95, 35.3], [19.95, 37.9]]


static func _luotikuja(k: Node3D) -> void:
	var r := _kehys(k, K6, "Luotikuja")
	var maa := func(u: float, n: float) -> float: return _maa(k, K6, u, n)
	var bt := B.Batch.new()
	var la := B.Batch.new()
	var runko := _runko(r)
	_lasiseina(bt, la, KUJA_U[0], 1.0, KUJA_N[0], KUJA_N[1], maa, KUJA_OVET[1], 27.5)
	_lasiseina(bt, la, KUJA_U[1], -1.0, KUJA_N[0], KUJA_N[1], maa, KUJA_OVET[0], -1.0)
	_silta(r, bt, la)
	# Kauppakadun siiven pihaseinä on kujan päässä valkoinen; tikkaat katolle.
	var valko := Color(0.90, 0.90, 0.87, B.PINTA_RAPPAUS)
	var yk: float = AUKOT[-131][5]
	var ur: float = float(AUKOT[-131][1]) - float(AUKOT[-131][4]) / 2.0
	Liikkeet._l(bt, Vector3(5.8, 147.9 - yk, 0.06), Vector3(17.9, (147.9 + yk) / 2.0, -13.54), valko)
	var g0: float = maa.call(15.7, 13.8) - 0.1
	Liikkeet._l(bt, Vector3(ur - 15.0, yk - g0 + 0.02, 0.06), Vector3((ur + 15.0) / 2.0, (yk + g0) / 2.0, -13.54), valko)
	for dx: float in [-0.2, 0.2]:
		Liikkeet._putki(bt, Vector3(15.65 + dx, g0 + 2.1, -13.68), Vector3(15.65 + dx, 147.9, -13.68), 0.018, MUSTA)
	for i in 19:
		Liikkeet._putki(bt, Vector3(15.45, g0 + 2.25 + i * 0.3, -13.68), Vector3(15.85, g0 + 2.25 + i * 0.3, -13.68), 0.012, MUSTA)
	# Kulkuaukot: Kauppakadun puolella oranssi, Välikadun puolella vaalea.
	_lapikulku(r, bt, runko, maa, AUKOT[-131], -0.02, 13.5, Color(0.84, 0.50, 0.15, B.PINTA_RAPPAUS))
	_lapikulku(r, bt, runko, maa, AUKOT[37896419], 42.8, 53.8, Color(0.86, 0.80, 0.66, B.PINTA_RAPPAUS))
	_markiisi(r, KUJA_U[1], 19.0, 23.6, float(maa.call(20.5, 21.3)) + 2.35)
	# Kaiteet, pöydät ja rottinkituolit.
	var kx: Array[Transform3D] = []
	for u: float in KAIDE_U:
		for s: Array in KAITEET:
			var osia := maxi(1, roundi((s[1] - s[0]) / 2.05))
			var lev: float = (s[1] - s[0]) / osia
			for i in osia:
				var n: float = s[0] + lev * (i + 0.5)
				kx.append(Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(lev / 2.05, 1, 1)), Vector3(u, maa.call(u, n), -n)))
			var kes: float = (s[0] + s[1]) / 2.0
			runko.add_child(B.box_shape(Vector3(0.12, 1.3, s[1] - s[0]), Vector3(u, float(maa.call(u, kes)) + 0.6, -kes)))
	_monta(r, _kaide_elementti(), kx, B.talo_mat(), 130.0)
	var tx: Array[Transform3D] = []
	for p: Array in POYDAT:
		var y: float = maa.call(p[0], p[1])
		_poyta(bt, Vector3(p[0], y, -p[1]))
		runko.add_child(B.box_shape(Vector3(0.66, 0.75, 0.66), Vector3(p[0], y + 0.375, -p[1])))
		for s: float in [-1.0, 1.0]:
			tx.append(_tuolipaikka(Vector3(p[0], y, -p[1]), s))
	_monta(r, rottinkituoli(), tx, _rottinki(), 130.0)
	# Valomainokset: ulokekyltti oikealla seinällä kuvan vihreän paikalla, toinen vasemman seinän oven yllä. Nimettömät,
	# koska kuvan ravintolat (2010-luku) ovat pelin aikaa uudempia.
	var gy: float = maa.call(15.0, 26.0)
	var v := Kyltit.valolaatikko(r, "GRILLI", Color(0.05, 0.16, 0.08), Color(0.72, 0.95, 0.5), {"font": 66, "kaksi": true, "lev": 1.15, "kork": 0.62})
	v.position = Vector3(KUJA_U[0] + 0.24 + float(v.get_meta("width")) / 2.0, gy + 3.12, -26.9)
	Liikkeet._putki(bt, Vector3(KUJA_U[0] + 0.05, gy + 3.5, -26.9), Vector3(KUJA_U[0] + 1.3, gy + 3.5, -26.9), 0.02, MUSTA)
	var w := Kyltit.valolaatikko(r, "RAVINTOLA", Color(0.96, 0.95, 0.9), Color(0.55, 0.05, 0.06), {"font": 70, "lev": 2.3})
	w.position = Vector3(KUJA_U[1] - 0.1, float(maa.call(20.8, 36.5)) + 3.28, -36.5)
	w.rotation.y = -PI / 2.0
	_verkko(r, bt.commit(), B.talo_mat(), "Rakenteet")
	_verkko(r, la.commit(), _punalasi(), "Lasipaneelit")
	_istujat(k, maa)


## Kujan seinä: sileät lasipaneelit alumiinilistoin, alla ikkunat pronssinvärisissä puitteissa. s = +1 katsoo +X, -1 -X.
## n alle harmaa: paneelien tilalla harmaa pystypelti (kuvassa sillan takana oikealla).
static func _lasiseina(bt: B.Batch, la: B.Batch, x: float, s: float, n0: float, n1: float, maa: Callable, ovet: Array, harmaa: float) -> void:
	var osia := roundi((n1 - n0) / 3.66)
	var jako := (n1 - n0) / osia
	for i in osia:
		var a := n0 + jako * i
		var b := a + jako
		var c := (a + b) / 2.0
		var g := maxf(maa.call(x + s * 0.4, a), maa.call(x + s * 0.4, b))
		var ala := minf(maa.call(x + s * 0.4, a), maa.call(x + s * 0.4, b)) - 0.15
		var pelti := b < harmaa + 0.5
		var kork := SEINA_Y - ala
		var kohde := bt if pelti else la
		Liikkeet._l(kohde, Vector3(0.06, kork, jako), Vector3(x + s * 0.03, ala + kork / 2.0, -c), Color(0.56, 0.56, 0.55, B.PINTA_PYSTY) if pelti else PUNAINEN)
		# Listat: saumat ikkunoiden yllä kolmen paneelin välein, koko korkeudelta jaon reunassa.
		var yla := g + 2.84
		if not pelti:
			for t in 3:
				Liikkeet._l(bt, Vector3(0.045, SEINA_Y - yla, 0.05), Vector3(x + s * 0.08, (SEINA_Y + yla) / 2.0, -(a + jako * t / 3.0)), ALUMIINI)
			Liikkeet._l(bt, Vector3(0.045, yla - ala, 0.05), Vector3(x + s * 0.08, (ala + yla) / 2.0, -(a + 0.02)), ALUMIINI)
		Liikkeet._l(bt, Vector3(0.11, 0.13, jako), Vector3(x + s * 0.075, yla, -c), PRONSSI)
		Liikkeet._l(bt, Vector3(0.07, 0.3, jako), Vector3(x + s * 0.06, g, -c), PRONSSI)
		# Ikkunat kahtena ruutuna, tai ovi ja yksi ruutu.
		var bas := Basis(Vector3.UP, s * PI / 2.0)
		var oven := -1.0
		for o: float in ovet:
			if o >= a and o < b:
				oven = o
		var lev := (jako - 0.62) / 2.0
		for j in 2:
			var nc := a + 0.5 + lev * (j + 0.5)
			var arpa := fposmod(nc * 0.37 + x, 1.0)
			if oven > 0.0 and (oven < c) == (j == 0):
				bt.add_verkko(Ikkunat.verkko(lev, 2.5, PRONSSI, 2, 1, -0.55, 0.0, snappedf(arpa, 0.125), false, 0.07, true), Transform3D(bas, Vector3(x + s * 0.06, g + 1.35, -nc)))
				Liikkeet._l(bt, Vector3(0.03, 0.36, 0.03), Vector3(x + s * 0.19, g + 1.1, -(nc + 0.12)), ALUMIINI)
				Liikkeet._l(bt, Vector3(0.5, 0.05, lev), Vector3(x + s * 0.3, g + 0.02, -nc), TUMMA)  # rappuritilä
			else:
				bt.add_verkko(Ikkunat.verkko(lev, 2.18, PRONSSI, 1, 1, 0.0, 0.0, snappedf(arpa, 0.125), false, 0.06, true), Transform3D(bas, Vector3(x + s * 0.06, g + 1.66, -nc)))
	Liikkeet._l(bt, Vector3(0.42, 0.09, n1 - n0), Vector3(x + s * 0.0, SEINA_Y + 0.03, -(n0 + n1) / 2.0), TUMMA)


## Toisen kerroksen silta kujan yli: samat punaiset lasit, tumma lautakatto alapinnassa ja pyöreät valaisimet.
static func _silta(r: Node3D, bt: B.Batch, la: B.Batch) -> void:
	var y0: float = SILTA_Y[0]
	var y1: float = SILTA_Y[1]
	var c: float = (SILTA_N[0] + SILTA_N[1]) / 2.0
	var syv: float = SILTA_N[1] - SILTA_N[0]
	var lev: float = SILTA_U[1] - SILTA_U[0]
	var kesk: float = (SILTA_U[0] + SILTA_U[1]) / 2.0
	Liikkeet._l(bt, Vector3(lev - 0.1, y1 - 145.3, syv - 0.1), Vector3(kesk, (y1 + 145.3) / 2.0, -c), Color(0.3, 0.3, 0.31))
	Liikkeet._l(bt, Vector3(5.8, 145.4 - y0 - 0.06, syv - 0.1), Vector3(17.9, (145.4 + y0 + 0.06) / 2.0, -c), Color(0.3, 0.3, 0.31))
	Liikkeet._l(bt, Vector3(lev + 0.16, 0.1, syv + 0.16), Vector3(kesk, y1 + 0.03, -c), TUMMA)
	for s: float in [-1.0, 1.0]:
		var z := -c + s * syv / 2.0
		# Kujan kohdalla paneelit alas asti, sivuilla matalien siipien katosta ylös.
		Liikkeet._l(la, Vector3(5.8, y1 - y0 - 0.16, 0.05), Vector3(17.9, (y1 + y0 + 0.16) / 2.0, z), PUNAINEN)
		for w: Array in [[SILTA_U[0], KUJA_U[0]], [KUJA_U[1], SILTA_U[1]]]:
			Liikkeet._l(la, Vector3(w[1] - w[0], y1 - 145.1, 0.05), Vector3((w[0] + w[1]) / 2.0, (y1 + 145.1) / 2.0, z), PUNAINEN)
		for i in 7:
			var u: float = SILTA_U[0] + lev * i / 6.0
			var a := y0 if u > KUJA_U[0] and u < KUJA_U[1] else 145.1
			Liikkeet._l(bt, Vector3(0.05, y1 - a, 0.05), Vector3(u, (y1 + a) / 2.0, z + s * 0.045), ALUMIINI)
		Liikkeet._l(bt, Vector3(5.8, 0.17, 0.1), Vector3(17.9, y0 + 0.08, z), PRONSSI)
	for w: float in [SILTA_U[0], SILTA_U[1]]:
		Liikkeet._l(la, Vector3(0.05, y1 - 145.1, syv), Vector3(w, (y1 + 145.1) / 2.0, -c), PUNAINEN)
	var lautoja := 34
	for i in lautoja:
		var n: float = SILTA_N[0] + 0.08 + (syv - 0.16) * (i + 0.5) / lautoja
		Liikkeet._l(bt, Vector3(5.8, 0.025, (syv - 0.16) / lautoja - 0.014), Vector3(17.9, y0 + 0.03, -n), Color(0.30, 0.235, 0.20).darkened(0.12 * fposmod(i * 0.618, 1.0)))
	for u: float in [16.5, 19.3]:
		for dn: float in [-1.3, 1.3]:
			_kattovalo(bt, Vector3(u, y0 + 0.015, -c + dn))
	B.kamerakatto(r, Vector3(5.8, 0.4, syv), Vector3(17.9, y0 + 0.2, -c))


static func _kattovalo(bt: B.Batch, p: Vector3) -> void:
	bt.add(B.cyl(0.15, 0.15, 0.05, 20), Transform3D(Basis(), p - Vector3(0, 0.02, 0)), Color(0.5, 0.5, 0.49))
	bt.add(B.cyl(0.12, 0.10, 0.05, 20), Transform3D(Basis(), p - Vector3(0, 0.055, 0)), Color(1.0, 0.96, 0.86))


## Kulkuaukon sisäseinät, katto ja valaisimet. Seinät törmäävät; talon ulkoseinät tekee kajaani.gd _prism.
static func _lapikulku(r: Node3D, bt: B.Batch, runko: StaticBody3D, maa: Callable, a: Array, n0: float, n1: float, seina: Color) -> void:
	var c := (n0 + n1) / 2.0
	var l := n1 - n0
	var yk: float = a[5]
	var hw: float = float(a[4]) / 2.0
	var g := minf(maa.call(a[1], n0), maa.call(a[1], n1)) - 0.2
	for s: float in [-1.0, 1.0]:
		var x: float = a[1] + s * (hw + 0.1)
		Liikkeet._l(bt, Vector3(0.2, yk - g, l - 0.02), Vector3(x, (yk + g) / 2.0, -c), seina)
		Liikkeet._l(bt, Vector3(0.03, 0.22, l), Vector3(a[1] + s * (hw - 0.015), float(maa.call(a[1], c)) + 0.1, -c), TUMMA)
		runko.add_child(B.box_shape(Vector3(0.3, yk - g, l), Vector3(x + s * 0.05, (yk + g) / 2.0, -c)))
	_verkko(r, B.boxm(Vector3(hw * 2.0 + 0.1, 0.1, l - 0.02)), _kattoaine(), "Katto").position = Vector3(a[1], yk + 0.05, -c)
	for i in maxi(2, roundi(l / 4.0)):
		_kattovalo(bt, Vector3(a[1], yk - 0.005, -(n0 + l * (i + 0.5) / maxi(2, roundi(l / 4.0)))))
	B.kamerakatto(r, Vector3(hw * 2.0, 0.4, l), Vector3(a[1], yk + 0.2, -c))


## Punainen kaarimarkiisi vasemmalla seinällä sillan takana: neljänneslieriö n0..n1, alareuna y.
static func _markiisi(r: Node3D, x: float, n0: float, n1: float, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const OSIA := 10
	const ULOS := 1.05
	const KORK := 0.95
	var kaari := func(t: float, n: float) -> Vector3:
		var k := t * PI / 2.0
		return Vector3(x - 0.07 - ULOS * sin(k), y + KORK * cos(k), -n)
	for i in OSIA:
		var t0 := float(i) / OSIA
		var t1 := float(i + 1) / OSIA
		for j in 4:  # kangas kaarien välissä
			var a := lerpf(n0, n1, j / 4.0)
			var b := lerpf(n0, n1, (j + 1) / 4.0)
			st.set_color(Terassi.KANGAS.darkened(0.05 * (j % 2)))
			for v: Vector3 in [kaari.call(t0, a), kaari.call(t1, a), kaari.call(t1, b), kaari.call(t0, a), kaari.call(t1, b), kaari.call(t0, b)]:
				st.add_vertex(v)
		for n: float in [n0, n1]:
			st.set_color(Terassi.KANGAS.darkened(0.1))
			for v: Vector3 in [Vector3(x - 0.07, y, -n), kaari.call(t0, n), kaari.call(t1, n)]:
				st.add_vertex(v)
	for s: Array in [[n0, n1, x - 0.07 - ULOS, x - 0.07 - ULOS]]:  # helma
		st.set_color(Terassi.KANGAS.darkened(0.12))
		for v: Vector3 in [Vector3(s[2], y, -s[0]), Vector3(s[2], y - 0.18, -s[0]), Vector3(s[2], y - 0.18, -s[1]), Vector3(s[2], y, -s[0]), Vector3(s[2], y - 0.18, -s[1]), Vector3(s[2], y, -s[1])]:
			st.add_vertex(v)
	st.generate_normals()
	_verkko(r, st.commit(), Terassi._kangasaine(), "Markiisi")


## Mellakka-aidan mallinen terassikaide, 2,05 m: musta putkikehä, pystypinnat ja jalat (kuvassa kujan kummallakin reunalla).
static var _kaide: ArrayMesh


static func _kaide_elementti() -> ArrayMesh:
	if _kaide != null:
		return _kaide
	var bt := B.Batch.new()
	for s: float in [-1.0, 1.0]:
		Liikkeet._l(bt, Vector3(0.05, 1.02, 0.05), Vector3(s * 1.0, 0.56, 0), MUSTA)
		Liikkeet._l(bt, Vector3(0.035, 0.02, 0.5), Vector3(s * 0.8, 0.012, 0), MUSTA)
		Liikkeet._putki(bt, Vector3(s * 0.8, 0.02, 0.22), Vector3(s * 0.8, 0.16, 0), 0.012, MUSTA)
		Liikkeet._putki(bt, Vector3(s * 0.8, 0.02, -0.22), Vector3(s * 0.8, 0.16, 0), 0.012, MUSTA)
	Liikkeet._putki(bt, Vector3(-1.025, 1.07, 0), Vector3(1.025, 1.07, 0), 0.032, Color(0.11, 0.10, 0.095), 8)
	Liikkeet._l(bt, Vector3(2.0, 0.035, 0.03), Vector3(0, 0.16, 0), MUSTA)
	Liikkeet._l(bt, Vector3(2.0, 0.03, 0.03), Vector3(0, 0.97, 0), MUSTA)
	for i in 17:
		Liikkeet._l(bt, Vector3(0.016, 0.8, 0.016), Vector3(-0.96 + 0.12 * i, 0.565, 0), MUSTA)
	_kaide = bt.commit()
	return _kaide


## Terassipöytä: puukansi 70 x 70 cm, teräsjalka ja ristikkojalusta, tuhkakuppi.
static func _poyta(bt: B.Batch, p: Vector3) -> void:
	for i in 5:
		Terassi.lauta(bt, Vector3(0.136, 0.03, 0.7), Transform3D(Basis(), p + Vector3(-0.28 + 0.14 * i, 0.735, 0)), Color(0.40, 0.235, 0.125, B.PINTA_LANKKU).darkened(0.1 * fposmod(i * 0.618, 1.0)))
	bt.add(B.cyl(0.03, 0.03, 0.7, 10), Transform3D(Basis(), p + Vector3(0, 0.36, 0)), MUSTA)
	for s: float in [0.0, PI / 2.0]:
		Liikkeet._l(bt, Vector3(0.5, 0.025, 0.05), p + Vector3(0, 0.015, 0), MUSTA, Vector3(0, s, 0))
	bt.add(B.cyl(0.035, 0.05, 0.05, 12), Transform3D(Basis(), p + Vector3(0.2, 0.775, 0.22)), Color(0.62, 0.62, 0.6))


## Tuoli pöydän p päässä s (kujan suunnassa), etureuna (+Z) pöytään päin.
static func _tuolipaikka(p: Vector3, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI if s > 0.0 else 0.0), p + Vector3(0.03 * sin(p.z * 3.0), 0, s * 0.62))


const TUOLI_Y := 0.46
static var _tuoli: ArrayMesh


## Korkeaselkäinen rottinkituoli (terassien punostuoli): istuja katsoo +Z:aan, istuimen pinta TUOLI_Y.
static func rottinkituoli() -> ArrayMesh:
	if _tuoli != null:
		return _tuoli
	var bt := B.Batch.new()
	for sx: float in [-0.2, 0.2]:
		for sz: float in [-0.2, 0.2]:
			Liikkeet._l(bt, Vector3(0.035, 0.2, 0.035), Vector3(sx, 0.1, sz), Color(0.35, 0.3, 0.27))
	Liikkeet._l(bt, Vector3(0.48, 0.27, 0.47), Vector3(0, TUOLI_Y - 0.155, 0), Color.WHITE)
	Liikkeet._l(bt, Vector3(0.44, 0.03, 0.42), Vector3(0, TUOLI_Y - 0.015, 0.01), Color(0.95, 0.92, 0.88))
	# Selkänoja hieman kaarella kolmena palana ja kallellaan taakse.
	for j in 3:
		for i in 5:
			var t := (i - 2) / 2.0
			Liikkeet._l(bt, Vector3(0.105, 0.2, 0.045), Vector3(0.095 * (i - 2), TUOLI_Y + 0.06 + 0.17 * j - 0.02 * t * t * (1.0 if j == 2 else 0.0), -0.215 - 0.03 * j + 0.03 * t * t),
				Color.WHITE.darkened(0.04 * (j % 2)), Vector3(-0.17, -0.22 * t, 0))
	_tuoli = bt.commit()
	return _tuoli


static var _rottinkiaine: StandardMaterial3D


## Punos: 8 x 8 nauhaa ristiin, kolmen suunnan projektio, joten tuolin palat eivät tarvitse omia UV:itä.
static func _rottinki() -> StandardMaterial3D:
	if _rottinkiaine != null:
		return _rottinkiaine
	const N := 64
	var im := Image.create(N, N, true, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var vaaka := (x / 8 + y / 8) % 2 == 0
			var t := (fposmod(y, 8.0) if vaaka else fposmod(x, 8.0)) / 7.0
			var pit := (fposmod(x, 8.0) if vaaka else fposmod(y, 8.0)) / 7.0
			var v := (0.45 + 0.55 * sin(t * PI)) * (0.72 + 0.28 * sin(pit * PI))
			var c := Color(0.62, 0.42, 0.26).lerp(Color(0.42, 0.27, 0.17), fposmod((x / 8) * 0.37 + (y / 8) * 0.61, 1.0))
			im.set_pixel(x, y, Color(c.r * v, c.g * v, c.b * v))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(8, 8, 8)
	m.roughness = 0.65
	_rottinkiaine = m
	return m


static var _lasiaine: StandardMaterial3D


## Punaiseksi värjätty peililasi: heijastus saa lasin värin (metallinen pinta), kuten kuvassa vastapäinen talo näkyy punaisena.
static func _punalasi() -> StandardMaterial3D:
	if _lasiaine == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.06
		m.metallic = 0.85
		_lasiaine = m
	return _lasiaine


static var _kattoaine_: StandardMaterial3D


## Kulkuaukon vaalea katto: pihan ja kadun pinnasta heijastuva valo omana hehkuna, koska taivaan valo ei yllä alapintaan.
static func _kattoaine() -> StandardMaterial3D:
	if _kattoaine_ == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.8
		m.emission_enabled = true
		m.emission = Color(0.47, 0.455, 0.42)
		m.emission_energy_multiplier = 0.75
		_kattoaine_ = m
	return _kattoaine_


static func _monta(r: Node3D, m: Mesh, xf: Array[Transform3D], aine: Material, nakyy := 0.0) -> void:
	if xf.is_empty():
		return
	var kes := Vector3.ZERO
	for t in xf:
		kes += t.origin
	kes /= xf.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, Transform3D(xf[i].basis, xf[i].origin - kes))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = aine
	mi.position = kes
	mi.visibility_range_end = nakyy
	r.add_child(mi)


## Terassin väki: kolme istujaa (kuvan kaksi miestä oikealla ja yksi vasemmalla). Hahmot kajaani.gd:n _crowd-listaan (piiloon kaukana).
static func _istujat(k: Node3D, maa: Callable) -> void:
	var kuja := k.get_node("Luotikuja") as Node3D
	for d: Array in [[2, -1.0, {"shirt": Color(0.13, 0.13, 0.15), "pants": Color(0.16, 0.2, 0.32), "hair": "Hair_Buzzed", "hair_color": Color(0.25, 0.17, 0.1), "height": 1.8, "belly": 0.1}, "Sitting_Talking"],
			[3, 1.0, {"shirt": Color(0.62, 0.62, 0.6), "pants": Color(0.15, 0.15, 0.18), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.55, 0.54), "height": 1.76, "belly": 0.5}, "Sitting_Idle"],
			[7, 1.0, {"model": "female", "shirt": Color(0.66, 0.2, 0.24), "pants": Color(0.18, 0.24, 0.4), "hair": "Hair_Long", "hair_color": Color(0.5, 0.32, 0.16), "height": 1.66}, "Sitting_Idle"]]:
		var p: Array = POYDAT[d[0]]
		var y: float = maa.call(p[0], p[1])
		var t := kuja.transform * _tuolipaikka(Vector3(p[0], y, -p[1]), d[1])
		var c := Looks.make(k, d[2])
		c.play(d[3], 0.0)
		var eteen := t.basis.z.normalized()
		Pose.seat(c, eteen, t.origin + Vector3(0, TUOLI_Y + 0.005, 0) + eteen * 0.03)
		Pose.feet_to_floor(c, y + 0.062, eteen)
		Pose.hands_on_thighs(c, k)
		k._crowd.append(c)


# --- City-käytävä ------------------------------------------------------------------------------------------------

static func _city(k: Node3D) -> void:
	var r := _kehys(k, K11, "City-käytävä")
	var maa := func(u: float, n: float) -> float: return _maa(k, K11, u, n)
	var bt := B.Batch.new()
	var runko := _runko(r)
	var u0: float = PIHA_U[0]
	var u1: float = PIHA_U[1]
	var kes := (u0 + u1) / 2.0
	# Asfaltti: alempi piha ja pilarikäytävä maastoa pitkin, ylempi piha laattana (peittää maaston portaan).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for a: Array in [[-1.1, MUURI_N + 0.1], [33.0, 68.9]]:
		var poly := PackedVector2Array([piste(K11, u0, a[0]), piste(K11, u1, a[0]), piste(K11, u1, a[1]), piste(K11, u0, a[1])])
		k._poly_surface(st, poly, 0.055)
	var asf := MeshInstance3D.new()
	asf.mesh = st.commit()
	asf.material_override = k._surf_mat("asphalt")
	asf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(asf)
	var pu0: float = PORTAAT_U[0]
	var pu1: float = PORTAAT_U[1]
	var laatat := B.Batch.new()
	for l: Array in [[u0, pu0, MUURI_N, PORTAAT_N], [pu1, u1, MUURI_N, PORTAAT_N], [u0, u1, PORTAAT_N, 36.0]]:
		var koko := Vector3(l[1] - l[0], 1.9, l[3] - l[2])
		var p := Vector3((l[0] + l[1]) / 2.0, PIHA_YLA - 0.95 + 0.015, -(l[2] + l[3]) / 2.0)
		Liikkeet._l(laatat, koko, p, Color.WHITE)
		runko.add_child(B.box_shape(koko, p))
	var lm := _verkko(r, laatat.commit(), k._surf_mat("asphalt"), "Ylempi piha")
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_portaat(r, bt, runko)
	# Tukimuuri laatan edessä, päällä betonireunus ja kaiteet.
	for l: Array in [[u0, pu0], [pu1, u1]]:
		var w: float = l[1] - l[0]
		Liikkeet._l(bt, Vector3(w, PIHA_YLA - PIHA_ALA + 0.3, 0.16), Vector3((l[0] + l[1]) / 2.0, (PIHA_YLA + PIHA_ALA) / 2.0 - 0.1, -MUURI_N + 0.06), BETONI)
		Liikkeet._l(bt, Vector3(w, 0.09, 0.3), Vector3((l[0] + l[1]) / 2.0, PIHA_YLA + 0.055, -MUURI_N), BETONI.lightened(0.06))
		_kaidejakso(bt, runko, Vector3(l[0], PIHA_YLA, -MUURI_N), Vector3(l[1], PIHA_YLA, -MUURI_N))
	for u: float in PORTAAT_U:
		Liikkeet._l(bt, Vector3(0.14, PIHA_YLA - PIHA_ALA + 0.3, PORTAAT_N - MUURI_N), Vector3(u + (-0.05 if u < kes else 0.05), (PIHA_YLA + PIHA_ALA) / 2.0 - 0.08, -(MUURI_N + PORTAAT_N) / 2.0), BETONI)
		_kaidejakso(bt, runko, Vector3(u, PIHA_YLA, -MUURI_N), Vector3(u, PIHA_YLA, -PORTAAT_N))
	_pilarikaytava(r, bt, runko, maa)
	_ylasiipi(r, bt, runko)
	# Pihan seinät: alhaalla ja ylhäällä näyteikkunat tummissa puitteissa, yllä vaalea rappaus (talojen pinta).
	_nayteseina(bt, u0, 1.0, 15.2, MUURI_N - 0.1, PIHA_ALA, [16.4], 0.4)
	_nayteseina(bt, u1, -1.0, 18.1, MUURI_N - 0.1, PIHA_ALA, [22.4], 0.4)
	_nayteseina(bt, u0, 1.0, MUURI_N + 0.6, 52.4, PIHA_YLA, [34.0, 45.0], 0.35)
	_nayteseina(bt, u1, -1.0, MUURI_N + 0.6, 52.4, PIHA_YLA, [31.0, 42.0], 0.35)
	_cityn_kyltit(r, bt)
	# Terassi muurin päällä oikealla: sininen aurinkovarjo, pöytä ja rottinkituolit.
	var tx: Array[Transform3D] = []
	for p: Array in [[21.9, 25.2], [21.9, 28.2], [20.9, 30.9]]:
		var v := Vector3(p[0], PIHA_YLA + 0.015, -p[1])
		_poyta(bt, v)
		runko.add_child(B.box_shape(Vector3(0.66, 0.75, 0.66), v + Vector3(0, 0.375, 0)))
		for s: float in [-1.0, 1.0]:
			tx.append(_tuolipaikka(v, s))
	_monta(r, rottinkituoli(), tx, _rottinki(), 130.0)
	var kst := SurfaceTool.new()
	kst.begin(Mesh.PRIMITIVE_TRIANGLES)
	Terassi._varjo(bt, kst, Vector3(21.0, PIHA_YLA + 0.015, -26.7), 0.3, Color(0.03, 0.09, 0.42))
	kst.generate_normals()
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.roughness = 0.95
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.backlight_enabled = true
	sm.backlight = Color(0.03, 0.08, 0.3)
	_verkko(r, kst.commit(), sm, "Aurinkovarjo")
	# Pihavalaisin muurin takana (Club 96:n kuva): ohut tolppa ja alaspäin kapeneva kupu.
	var vp := Vector3(20.3, PIHA_YLA, -24.3)
	bt.add(B.cyl(0.04, 0.055, 4.2, 10), Transform3D(Basis(), vp + Vector3(0, 2.1, 0)), Color(0.33, 0.27, 0.22))
	bt.add(B.cyl(0.24, 0.09, 0.3, 16), Transform3D(Basis(), vp + Vector3(0, 4.35, 0)), Color(0.86, 0.85, 0.8))
	bt.add(B.cyl(0.25, 0.26, 0.05, 16), Transform3D(Basis(), vp + Vector3(0, 4.52, 0)), Color(0.33, 0.27, 0.22))
	# Katon konehuoneet ja savupiippu näkyvät laserissa siipien katoilla (9–10 m kadusta).
	for m: Array in [[1.6, 9.4, 22.6, 27.0, 150.0], [27.2, 32.6, 23.6, 31.4, 151.0]]:
		Liikkeet._l(bt, Vector3(m[1] - m[0], m[4] - 146.0, m[3] - m[2]), Vector3((m[0] + m[1]) / 2.0, (m[4] + 146.0) / 2.0, -(m[2] + m[3]) / 2.0), Color(KERMA, B.PINTA_RAPPAUS))
		Liikkeet._l(bt, Vector3(m[1] - m[0] + 0.2, 0.12, m[3] - m[2] + 0.2), Vector3((m[0] + m[1]) / 2.0, m[4], -(m[2] + m[3]) / 2.0), TUMMA)
	_verkko(r, bt.commit(), B.talo_mat(), "Rakenteet")


## Yhdeksän betoniaskelmaa (kuva: leveys 4,8 m, nousu 17 cm) ja vaaleansiniset käsijohteet. Törmäyksessä luiska.
static func _portaat(r: Node3D, bt: B.Batch, runko: StaticBody3D) -> void:
	var u0: float = PORTAAT_U[0]
	var u1: float = PORTAAT_U[1]
	var c := (u0 + u1) / 2.0
	var ala := PIHA_ALA + 0.005
	var yla := PIHA_YLA + 0.015
	const ASKELMIA := 9
	var nousu := (yla - ala) / ASKELMIA
	var et := (PORTAAT_N - MUURI_N) / (ASKELMIA - 1)
	for i in ASKELMIA - 1:
		var y := ala + nousu * (i + 1)
		var n := MUURI_N + et * i
		var syv := PORTAAT_N - n + 0.02
		Liikkeet._l(bt, Vector3(u1 - u0, nousu - 0.045, syv), Vector3(c, y - nousu / 2.0 - 0.0225, -(n + syv / 2.0)), BETONI.darkened(0.1))
		Liikkeet._l(bt, Vector3(u1 - u0, 0.045, syv + 0.03), Vector3(c, y - 0.0225, -(n - 0.03 + (syv + 0.03) / 2.0)), BETONI.lightened(0.05))
	var d := Vector2(PORTAAT_N - MUURI_N + 0.28, yla - ala)
	var luiska := B.box_shape(Vector3(u1 - u0, 0.2, d.length()), Vector3.ZERO)
	var kulma := atan2(d.y, d.x)
	luiska.transform = Transform3D(Basis(Vector3.RIGHT, kulma), Vector3(c, (ala + yla) / 2.0, -(MUURI_N - 0.28 + PORTAAT_N) / 2.0) - Basis(Vector3.RIGHT, kulma) * Vector3(0, 0.1, 0))
	runko.add_child(luiska)
	var sini := Color(0.50, 0.62, 0.72)
	for u: float in [u0 + 0.12, u1 - 0.12]:
		var a := Vector3(u, ala + 0.92, -(MUURI_N - 0.25))
		var b := Vector3(u, yla + 0.92, -(PORTAAT_N + 0.1))
		Liikkeet._putki(bt, a, b, 0.024, sini, 8)
		Liikkeet._putki(bt, a - Vector3(0, 0.45, 0), b - Vector3(0, 0.45, 0), 0.016, sini, 8)
		for t: float in [0.02, 0.5, 0.98]:
			var p := a.lerp(b, t)
			Liikkeet._putki(bt, Vector3(p.x, p.y - 0.92 - 0.05, p.z), p, 0.02, sini, 8)


## Teräskaide a -> b: tolpat, ylä- ja alajuoksu ja pystypinnat.
static func _kaidejakso(bt: B.Batch, runko: StaticBody3D, a: Vector3, b: Vector3) -> void:
	const KORK := 1.02
	var l := a.distance_to(b)
	var kierto := Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x))
	var tolppia := maxi(1, roundi(l / 1.5))
	for i in tolppia + 1:
		bt.add(B.boxm(Vector3(0.045, KORK, 0.045)), Transform3D(kierto, a.lerp(b, clampf(float(i) / tolppia, 0.012, 0.988)) + Vector3(0, KORK / 2.0 + 0.05, 0)), TERAS)
	for y: Array in [[KORK + 0.05, 0.05], [0.2, 0.03]]:
		bt.add(B.boxm(Vector3(l, y[1], 0.05)), Transform3D(kierto, (a + b) / 2.0 + Vector3(0, y[0], 0)), TERAS)
	var pinnoja := roundi(l / 0.11)
	for i in pinnoja:
		bt.add(B.boxm(Vector3(0.014, KORK - 0.17, 0.014)), Transform3D(kierto, a.lerp(b, (i + 0.5) / pinnoja) + Vector3(0, KORK / 2.0 + 0.11, 0)), TERAS)
	var cs := B.box_shape(Vector3(l, 1.3, 0.1), Vector3.ZERO)
	cs.transform = Transform3D(kierto, (a + b) / 2.0 + Vector3(0, 0.65, 0))
	runko.add_child(cs)


## Kauppakadun siiven alla: vaalea lautakatto, kaksi riviä tummia pyöreitä pilareita ja liikkeiden ikkunat sivuilla.
static func _pilarikaytava(r: Node3D, bt: B.Batch, runko: StaticBody3D, maa: Callable) -> void:
	var a: Array = AUKOT[37901712]
	var u0: float = PIHA_U[0]
	var u1: float = PIHA_U[1]
	var yk: float = a[5]
	const N0 := -0.75
	const N1 := 14.75
	var c := (N0 + N1) / 2.0
	for s: float in [-1.0, 1.0]:
		var x := (u0 if s < 0.0 else u1) + s * 0.1
		Liikkeet._l(bt, Vector3(0.2, yk - 140.9, N1 - N0), Vector3(x, (yk + 140.9) / 2.0, -c), Color(KERMA, B.PINTA_RAPPAUS))
		runko.add_child(B.box_shape(Vector3(0.3, yk - 140.9, N1 - N0), Vector3(x + s * 0.05, (yk + 140.9) / 2.0, -c)))
		_nayteseina(bt, u0 if s < 0.0 else u1, -s, 0.4, 14.3, float(maa.call(17.5, 7.0)) + 0.055, [3.2] if s < 0.0 else [9.8], 0.4)
	var ka := B.Batch.new()
	var lautoja := 60
	for i in lautoja:
		var x := u0 + (u1 - u0) * (i + 0.5) / lautoja
		Liikkeet._l(ka, Vector3((u1 - u0) / lautoja, 0.03, N1 - N0), Vector3(x, yk - 0.015, -c), Color(0.76, 0.70, 0.60).darkened(0.05 * fposmod(i * 0.618, 1.0)))
		Liikkeet._l(bt, Vector3(0.016, 0.004, N1 - N0 - 0.02), Vector3(x + (u1 - u0) / lautoja / 2.0, yk - 0.031, -c), Color(0.13, 0.115, 0.1))  # sauma
	_verkko(r, ka.commit(), _kattoaine(), "Lautakatto")
	Liikkeet._l(bt, Vector3(u1 - u0, 0.04, N1 - N0), Vector3((u0 + u1) / 2.0, yk + 0.02, -c), Color(0.3, 0.27, 0.23))
	for n: float in [N0, N1]:  # otsalauta
		Liikkeet._l(bt, Vector3(u1 - u0, 0.16, 0.06), Vector3((u0 + u1) / 2.0, yk + 0.05, -n), Color(0.80, 0.77, 0.70))
	for u: float in [14.6, 20.5]:
		for n: float in [2.2, 11.4]:
			var g: float = float(maa.call(u, n)) - 0.1
			bt.add(B.cyl(0.24, 0.24, yk - g, 24), Transform3D(Basis(), Vector3(u, (yk + g) / 2.0, -n)), Color(0.13, 0.095, 0.08))
			bt.add(B.cyl(0.255, 0.255, 0.16, 24), Transform3D(Basis(), Vector3(u, g + 0.2, -n)), Color(0.09, 0.07, 0.06))
			var sy := CylinderShape3D.new()
			sy.radius = 0.25
			sy.height = yk - g
			var cs := CollisionShape3D.new()
			cs.shape = sy
			cs.position = Vector3(u, (yk + g) / 2.0, -n)
			runko.add_child(cs)
	for n: float in [4.8, 9.0]:
		_kattovalo(bt, Vector3(17.55, yk - 0.03, -n))
	B.kamerakatto(r, Vector3(u1 - u0, 0.4, N1 - N0), Vector3((u0 + u1) / 2.0, yk + 0.2, -c))


## Pohjolankadun siipi pihan yli: harmaanvalkoinen toinen kerros nauhaikkunoineen, alla tummat pilarit.
static func _ylasiipi(r: Node3D, bt: B.Batch, runko: StaticBody3D) -> void:
	var a: Array = AUKOT[-262]
	var u0: float = PIHA_U[0]
	var u1: float = PIHA_U[1]
	var yk: float = a[5]
	const N0 := 53.0
	const N1 := 68.2
	var c := (N0 + N1) / 2.0
	for s: float in [-1.0, 1.0]:
		var x := (u0 if s < 0.0 else u1) + s * 0.1
		Liikkeet._l(bt, Vector3(0.2, yk - 142.6, N1 - N0), Vector3(x, (yk + 142.6) / 2.0, -c), Color(0.80, 0.80, 0.77, B.PINTA_RAPPAUS))
		runko.add_child(B.box_shape(Vector3(0.3, yk - 142.6, N1 - N0), Vector3(x + s * 0.05, (yk + 142.6) / 2.0, -c)))
		_nayteseina(bt, u0 if s < 0.0 else u1, -s, N0 + 0.8, N1 - 0.8, PIHA_YLA, [60.0], 0.35)
	_verkko(r, B.boxm(Vector3(u1 - u0, 0.1, N1 - N0)), _kattoaine(), "Katto").position = Vector3((u0 + u1) / 2.0, yk + 0.04, -c)
	for n: float in [N0, N1]:
		Liikkeet._l(bt, Vector3(u1 - u0, 0.24, 0.08), Vector3((u0 + u1) / 2.0, yk + 0.1, -n), Color(0.70, 0.70, 0.68))
	for u: float in [15.2, 19.9]:
		for n: float in [54.6, 60.6, 66.6]:
			Liikkeet._l(bt, Vector3(0.3, yk - PIHA_YLA + 0.1, 0.3), Vector3(u, (yk + PIHA_YLA) / 2.0, -n), Color(0.10, 0.10, 0.105))
			runko.add_child(B.box_shape(Vector3(0.3, yk - PIHA_YLA, 0.3), Vector3(u, (yk + PIHA_YLA) / 2.0, -n)))
	for n: float in [57.6, 63.6]:
		_kattovalo(bt, Vector3(17.55, yk - 0.01, -n))
	B.kamerakatto(r, Vector3(u1 - u0, 0.4, N1 - N0), Vector3((u0 + u1) / 2.0, yk + 0.2, -c))
	# Nauhaikkunat pihan ja kadun puolella (kuvassa ikkunanauha koko siiven mitalla).
	nauha(bt, Vector3(12.0, 147.55, -52.98), Vector3(23.2, 147.55, -52.98), 1.35, 8, PI, Color(0.28, 0.27, 0.26))
	nauha(bt, Vector3(2.4, 147.55, -68.69), Vector3(34.6, 147.55, -68.01), 1.35, 23, PI, Color(0.28, 0.27, 0.26))


## Yhtenäinen ikkunanauha a -> b (keskikorkeus), ruutuja vieri vieressä; yaw = mihin lasi katsoo solmun kehyksessä (0 = +Z).
static func nauha(bt: B.Batch, a: Vector3, b: Vector3, kork: float, ruutuja: int, yaw: float, puite: Color, tausta := 0.02) -> void:
	var l := a.distance_to(b) / ruutuja
	var d := (b - a).normalized()
	var kier := Basis(Vector3.UP, yaw + atan2(-d.z, d.x))
	var ulos := kier.z
	for i in ruutuja:
		var p := a.lerp(b, (i + 0.5) / ruutuja) + ulos * tausta
		bt.add_verkko(Ikkunat.verkko(l, kork, puite, 1, 1, 0.0, 0.0, snappedf(fposmod(i * 0.618, 1.0), 0.125), false, 0.05, true), Transform3D(kier, p))


## Liikkeen seinä: tumma jalkalista, näyteikkunat vieri vieressä ja ovet (n-kohdat). s = +1 katsoo +X.
static func _nayteseina(bt: B.Batch, x: float, s: float, n0: float, n1: float, g: float, ovet: Array, jalka: float) -> void:
	const KORK := 2.35
	var osia := maxi(1, roundi((n1 - n0) / 2.0))
	var jako := (n1 - n0) / osia
	var bas := Basis(Vector3.UP, s * PI / 2.0)
	Liikkeet._l(bt, Vector3(0.05, jalka + 0.2, n1 - n0), Vector3(x + s * 0.025, g + jalka / 2.0 - 0.1, -(n0 + n1) / 2.0), Color(0.27, 0.29, 0.31))
	Liikkeet._l(bt, Vector3(0.1, 0.1, n1 - n0), Vector3(x + s * 0.05, g + jalka + KORK + 0.05, -(n0 + n1) / 2.0), TUMMA)
	for i in osia:
		var nc := n0 + jako * (i + 0.5)
		var arpa := snappedf(fposmod(nc * 0.29 + x * 0.7, 1.0), 0.125)
		var ovi_ := ovet.any(func(o: float) -> bool: return absf(o - nc) <= jako / 2.0)
		if ovi_:
			var kork := KORK + jalka - 0.04
			bt.add_verkko(Ikkunat.verkko(1.15, kork, TUMMA, 1, 1, kork / 2.0 - 0.55, 0.0, arpa, false, 0.09, true), Transform3D(bas, Vector3(x + s * 0.05, g + 0.02 + kork / 2.0, -(nc - jako / 2.0 + 0.6))))
			Liikkeet._l(bt, Vector3(0.03, 0.4, 0.03), Vector3(x + s * 0.19, g + 1.1, -(nc - jako / 2.0 + 0.98)), ALUMIINI)
			bt.add_verkko(Ikkunat.verkko(jako - 1.18, KORK, TUMMA, 1, 1, 0.0, 0.0, arpa, false, 0.06, true), Transform3D(bas, Vector3(x + s * 0.05, g + jalka + KORK / 2.0, -(nc + 0.59))))
		else:
			bt.add_verkko(Ikkunat.verkko(jako, KORK, TUMMA, 1, 1, 0.62, 0.0, arpa, false, 0.06, true), Transform3D(bas, Vector3(x + s * 0.05, g + jalka + KORK / 2.0, -nc)))


## Kyltit kuvien mukaan: videovuokraamon keltaiset valolaatikot vasemmalla, Club 96:n kiekko ja seinätaulu oikealla.
static func _cityn_kyltit(r: Node3D, bt: B.Batch) -> void:
	var kelta := Color(1.0, 0.80, 0.05)
	var puna := Color(0.80, 0.07, 0.07)
	for s: Array in [["VIDEOFILMA", 27.0, 146.08, 4.6], ["MAKUUNI", 31.4, 146.08, 3.6]]:
		var v := Kyltit.valolaatikko(r, s[0], kelta, puna, {"font": 105, "lev": s[3], "kork": 0.62})
		v.position = Vector3(PIHA_U[0] + 0.03, s[2], -float(s[1]))
		v.rotation.y = PI / 2.0
	for i in 5:  # keltaiset teippaukset yläruuduissa
		Liikkeet._l(bt, Vector3(0.012, 0.42, 1.5), Vector3(PIHA_U[0] + 0.105, PIHA_YLA + 2.4, -(25.1 + 2.0 * i)), Color(0.96, 0.76, 0.05))
	# Club 96: kiekko ulokkeena oven yllä, CLUB sen vieressä seinällä ja iso taulu pilarikäytävän seinällä.
	var ux: float = PIHA_U[1]
	var ki := Kyltit.kiekko(r, "96", 0.42, Color(0.95, 0.94, 0.92), Color(0.16, 0.10, 0.09), puna, {"font": 84})
	ki.position = Vector3(ux - 0.62, PIHA_ALA + 3.35, -20.7)
	Liikkeet._l(bt, Vector3(0.3, 0.06, 0.06), Vector3(ux - 0.13, PIHA_ALA + 3.35, -20.7), MUSTA)
	var cl := Kyltit.valolaatikko(r, "CLUB", Color(0.15, 0.09, 0.085), Color(0.95, 0.45, 0.5), {"font": 92})
	cl.position = Vector3(ux - 0.03, PIHA_ALA + 3.35, -18.9)
	cl.rotation.y = -PI / 2.0
	_club_taulu(r, bt, ux)


## Club 96:n seinätaulu pilarikäytävän suulla (kuva): valkoinen levy, punainen CLUB ja 96 ruskeassa renkaassa asteen merkillä.
static func _club_taulu(r: Node3D, bt: B.Batch, ux: float) -> void:
	var n0 := 15.1
	var n1 := 18.0
	var c := (n0 + n1) / 2.0
	Liikkeet._l(bt, Vector3(0.06, 0.6, n1 - n0), Vector3(ux - 0.03, PIHA_ALA + 0.1, -c), Color(0.27, 0.29, 0.31))
	Liikkeet._l(bt, Vector3(0.05, 2.0, n1 - n0 - 0.1), Vector3(ux - 0.04, PIHA_ALA + 1.4, -c), Color(0.90, 0.88, 0.82))
	Liikkeet._l(bt, Vector3(0.05, 0.62, n1 - n0 - 0.1), Vector3(ux - 0.04, PIHA_ALA + 2.76, -c), Color(0.50, 0.58, 0.60))
	for y: float in [0.4, 2.42, 3.1]:
		Liikkeet._l(bt, Vector3(0.09, 0.06, n1 - n0), Vector3(ux - 0.045, PIHA_ALA + y, -c), TUMMA)
	for n: float in [n0 + 0.02, n1 - 0.02]:
		Liikkeet._l(bt, Vector3(0.09, 2.75, 0.06), Vector3(ux - 0.045, PIHA_ALA + 1.75, -n), TUMMA)
	var puna := Color(0.74, 0.10, 0.10)
	var ruskea := Color(0.19, 0.115, 0.10)
	var valk := Color(0.90, 0.88, 0.82)
	# Seinän suunnassa oikea on kohti katua (pienempi n): CLUB vasemmalla, rengas oikealla.
	for q: Array in [[16.0, 1.35, 0.60, 0.50], [15.42, 1.98, 0.24, 0.14]]:
		for t: Array in [[q[2], ruskea, 0.0], [q[3], valk, 0.006]]:
			bt.add(B.cyl(t[0], t[0], 0.02, 40), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(ux - 0.07 - t[2], PIHA_ALA + q[1], -q[0])), t[1])
	for k: Array in [["CLUB", 17.25, 1.3, 0.29], ["96", 16.0, 1.35, 0.42]]:
		var ir := Kyltit.irtokirjaimet(r, k[0], puna, k[3], {"syv": 0.015, "rako": 0.004, "kisko": false})
		ir.position = Vector3(ux - 0.088, PIHA_ALA + k[2], -float(k[1]))
		ir.rotation.y = -PI / 2.0


# --- Seurahuone --------------------------------------------------------------------------------------------------

## Seurahuoneen Kauppakadun julkisivu (kuva 2021, mitat kuvan 12 ikkunasarakkeen perspektiivistä: virhe alle 2 px):
## toisen kerroksen erkkeri x 1,0–31,8 m luoteiskulmasta pyöristetyin päin, siinä lasinauha x 2,1–30,1 m, ja porrastorni
## x 0,2–5,8 m (laser: 2 m räystään yli), pyöreät kulmat ja lista joka kerroksessa.
static func _seurahuone(k: Node3D) -> void:
	if not k._bld_info.has(37901713):
		return
	var bi: Dictionary = k._bld_info[37901713]
	var a := piste(K6, 37.0, 0.36)
	var b := piste(K6, 75.61, 0.67)
	var d := (b - a).normalized()
	var r := Node3D.new()
	r.name = "Seurahuoneen julkisivu"
	# X pitkin Kauppakatua, +Z kadulle.
	r.transform = Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(a.x, 0, a.y))
	k.add_child(r)
	var bt := B.Batch.new()
	var valko := Color(0.94, 0.94, 0.91, B.PINTA_RAPPAUS)
	var y1: float = bi.y0 + bi.storey
	var ala := y1 - 0.45
	var yla: float = y1 + bi.storey - 0.12
	const SYV := 0.5
	_ulkonema(bt, 1.0, 31.8, SYV, 0.45, ala, yla, valko)
	_ulkonema(bt, 0.92, 31.88, SYV + 0.08, 0.5, yla, yla + 0.1, valko.darkened(0.03))
	_ulkonema(bt, 0.96, 31.84, SYV + 0.04, 0.47, ala - 0.05, ala, valko.darkened(0.12))
	nauha(bt, Vector3(2.1, y1 + 1.28, SYV), Vector3(30.1, y1 + 1.28, SYV), 1.75, 21, 0.0, Color(0.55, 0.56, 0.56))
	# Yhtenäinen ohut lippa liikkeiden yllä (kuva), kulman ympäri Koivukoskenkadulle; markiisit sen alla.
	var ly: float = bi.y0 + 3.06
	var pit := a.distance_to(b)
	for m: Array in [[Vector3(pit + 1.1, 0.17, 1.2), Vector3((pit + 1.1) / 2.0, ly, 0.6)], [Vector3(1.1, 0.17, 7.2), Vector3(pit + 0.55, ly, -3.6)]]:
		Liikkeet._l(bt, m[0], m[1], Color(0.93, 0.93, 0.90))
		Liikkeet._l(bt, (m[0] as Vector3) + Vector3(0.03, -0.13, 0.03), (m[1] as Vector3) + Vector3(0, 0.085, 0), Color(0.62, 0.63, 0.63))
	# Torni alkaa erkkerin päältä ja nousee räystään yli; takaosa katon läpi.
	var ty: float = maxf(float(bi.top) + 2.3, 158.4)
	_ulkonema(bt, 0.2, 5.8, SYV + 0.05, 1.0, yla + 0.05, ty, valko, -4.2)
	_ulkonema(bt, 0.1, 5.9, SYV + 0.15, 1.05, ty, ty + 0.14, valko.darkened(0.06), -4.3)
	for lv in range(2, 5):
		var y: float = bi.y0 + bi.storey * lv
		if y + 2.2 > ty:
			break
		if lv > 2:
			_ulkonema(bt, 0.14, 5.86, SYV + 0.11, 1.03, y - 0.1, y + 0.02, valko.darkened(0.02))
		bt.add_verkko(Ikkunat.verkko(0.95, 1.35, Color(0.9, 0.9, 0.87), 2, 1, 0.0, 0.0, 0.25 * lv - 0.25), Transform3D(Basis(), Vector3(2.5, y + 1.45, SYV + 0.055)))
	bt.add(B.cyl(0.035, 0.05, 6.0, 8), Transform3D(Basis(), Vector3(1.3, ty + 3.1, -1.0)), Color(0.92, 0.92, 0.9))
	_verkko(r, bt.commit(), B.talo_mat(), "Erkkeri ja torni")


## Seinästä ulkoneva massa x0..x1, etupinta z = syv, etukulmat pyöristetty säteellä sade, takareuna z = taka.
static func _ulkonema(bt: B.Batch, x0: float, x1: float, syv: float, sade: float, y0: float, y1: float, c: Color, taka := -0.02) -> void:
	sade = minf(sade, syv - taka - 0.01)
	var p: Array[Vector2] = [Vector2(x0, taka)]
	var nrm: Array[Vector2] = [Vector2(-1, 0)]
	const OSIA := 7
	for i in OSIA + 1:
		var t := PI / 2.0 * i / OSIA
		p.append(Vector2(x0 + sade - cos(t) * sade, syv - sade + sin(t) * sade))
		nrm.append(Vector2(-cos(t), sin(t)))
	for i in OSIA + 1:
		var t := PI / 2.0 * i / OSIA
		p.append(Vector2(x1 - sade + sin(t) * sade, syv - sade + cos(t) * sade))
		nrm.append(Vector2(sin(t), cos(t)))
	p.append(Vector2(x1, taka))
	nrm.append(Vector2(1, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(B.verteksivari(c))
	for i in p.size() - 1:
		var q := [Vector3(p[i].x, y0, p[i].y), Vector3(p[i + 1].x, y0, p[i + 1].y), Vector3(p[i + 1].x, y1, p[i + 1].y), Vector3(p[i].x, y1, p[i].y)]
		var n := [nrm[i], nrm[i + 1], nrm[i + 1], nrm[i]]
		for j: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(n[j].x, 0, n[j].y))
			st.add_vertex(q[j])
	for s: Array in [[y1, Vector3.UP], [y0, Vector3.DOWN]]:
		st.set_normal(s[1])
		for i in range(1, p.size() - 1):
			var kolmio := [p[0], p[i], p[i + 1]] if s[0] == y0 else [p[0], p[i + 1], p[i]]
			for v: Vector2 in kolmio:
				st.add_vertex(Vector3(v.x, s[0], v.y))
	st.index()
	bt.add_verkko(st.commit(), Transform3D.IDENTITY)
