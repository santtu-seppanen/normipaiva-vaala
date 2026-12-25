## Jäähallin (jaahalli_game.gd) katsomo, aitiot, yläparvi, kahvio ja päätyjen kalustus: vain grafiikkaa. Kuori, katto ja laidat ovat
## tiedostossa jaahalli_osat.gd (esikuvat siellä). Koordinaatit hallin kehyksessä: katsomo -Z-puolella, aitiot +Z-puolella.
## Katsomon istuimet ovat esikuvien siniset taittuvat muovi-istuimet: tyhjät MultiMesheinä (ylös taitettuna), katsojien
## istuimet omina kappaleinaan auki, jotta läpimenotarkistus näkee ne.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const O := preload("res://scripts/jaahalli_osat.gd")

const RIVEJA := 9
const RIVI_S := 0.8  # portaan syvyys
const RIVI_H := 0.42  # portaan nousu
const RIVI_Y := 1.3  # ensimmäisen rivin lattia
const PUOLI := 28.0  # katsomon puolipituus
const LOHKOT := [[-27.55, -16.75], [-15.25, -0.95], [0.95, 15.25], [16.75, 27.55]]  # istuinlohkot, välissä porraskäytävät
const KAYTAVAT := [-16.0, 0.0, 16.0]
const SEISOMA := 5  # itäisimmässä lohkossa tästä rivistä ylös seisomakatsomo (kannattajat)
const ISTUIN_VALI := 0.5
const ISTUIN := Color(0.1, 0.17, 0.4)


# --- Istuin ---------------------------------------------------------------------------------------------------------

static var _istuin_mat: StandardMaterial3D
static var _verkot := {}


static func _muovi() -> StandardMaterial3D:
	if _istuin_mat == null:
		_istuin_mat = StandardMaterial3D.new()
		_istuin_mat.albedo_color = ISTUIN
		_istuin_mat.roughness = 0.42
	return _istuin_mat


## Taittuva muovi-istuin. Origo nousun juuressa rivin lattialla, paikallinen +Z = kentälle. auki = istuinosa alhaalla (yläpinta 0,45).
static func istuin(auki: bool) -> ArrayMesh:
	if _verkot.has(auki):
		return _verkot[auki]
	var m := Muoto.new()
	var muovi := _muovi()
	var teras := K.emali(Color(0.42, 0.44, 0.47))
	# Selkäosa: hieman kaareva levy, sivukuva (z, y).
	m.levy(Muoto.pyorista([Vector2(0.06, 0.47), Vector2(0.092, 0.47), Vector2(0.075, 0.66), Vector2(0.05, 0.815), Vector2(0.022, 0.815), Vector2(0.042, 0.66)], 0.008, 1),
		0.215, 0.007, muovi, 0.0, 1)
	if auki:
		m.levy(Muoto.pyorista([Vector2(0.12, 0.412), Vector2(0.47, 0.405), Vector2(0.505, 0.418), Vector2(0.49, 0.44), Vector2(0.42, 0.448), Vector2(0.2, 0.44), Vector2(0.12, 0.446)],
			0.008, 1), 0.215, 0.007, muovi, 0.0, 1)
	else:
		m.levy(Muoto.pyorista([Vector2(0.112, 0.43), Vector2(0.15, 0.43), Vector2(0.148, 0.6), Vector2(0.135, 0.76), Vector2(0.108, 0.775), Vector2(0.1, 0.76), Vector2(0.115, 0.6)],
			0.008, 1), 0.21, 0.007, muovi, 0.0, 1)
	# Teräskannake nousuun, sarana-akseli ja numerolaatta selkäosan yläreunassa.
	m.tanko(Vector3(-0.2, 0.42, 0.1), Vector3(0.2, 0.42, 0.1), 0.012, teras, -1.0, 6)
	for x: float in [-0.15, 0.15]:
		m.tanko(Vector3(x, 0.36, 0.0), Vector3(x, 0.42, 0.1), 0.014, teras, -1.0, 6)
	var lappu := K.emali(Color(0.92, 0.92, 0.88))
	m.levy(PackedVector2Array([Vector2(0.056, 0.755), Vector2(0.064, 0.755), Vector2(0.0585, 0.79), Vector2(0.0505, 0.79)]), 0.028, 0.0005, lappu, 0.0, 1)
	_verkot[auki] = m.verkko()
	return _verkot[auki]


static func _monista(p: Node3D, verkko: ArrayMesh, xfs: Array[Transform3D], nimi: String) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = verkko
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nimi
	mmi.multimesh = mm
	p.add_child(mmi)


## Istuinten x-paikat lohkoon a..b: katsojat (ankkurit) omilla paikoillaan, väliin tasajaolla niin monta kuin mahtuu.
static func _istuinpaikat(a: float, b: float, ankkurit: Array) -> Array[float]:
	var out: Array[float] = []
	ankkurit.sort()
	if ankkurit.is_empty():
		var n := int((b - a) / ISTUIN_VALI)
		for k in n:
			out.append(a + (b - a) * (k + 0.5) / n)
		return out
	for k in ankkurit.size():
		var x: float = ankkurit[k]
		out.append(x)
		if k == 0:
			var q := x - ISTUIN_VALI
			while q >= a + 0.24:
				out.append(q)
				q -= ISTUIN_VALI
		if k + 1 < ankkurit.size():
			var d: float = ankkurit[k + 1] - x
			var n := int(d / ISTUIN_VALI + 0.001) - 1
			for i in n:
				out.append(x + d * (i + 1) / (n + 1))
		else:
			var q := x + ISTUIN_VALI
			while q <= b - 0.24:
				out.append(q)
				q += ISTUIN_VALI
	return out


# --- Katsomo --------------------------------------------------------------------------------------------------------

## Betoniportaat, istuimet, porraskäytävät, kaiteet, takaseinä ja selostamo. etu = katsomon etureuna (z), katsojat = [[x, rivi], ...].
static func katsomo(p: Node3D, etu: float, katsojat: Array) -> void:
	var e := S.Era.new()
	for r in RIVEJA:
		# Pinta 4 mm istujien jalkatasoa alempana: kengänkärki saa painua sentin.
		O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(0, RIVI_Y + r * RIVI_H - 0.004), Vector2(etu - (r + 1) * RIVI_S, etu - r * RIVI_S))
	e.valmis(p, "Portaat", O.pinta(3, Color(0.6, 0.6, 0.59), Color(0.42, 0.41, 0.4), 0.85))
	e = S.Era.new()
	O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(0.0, RIVI_Y - 0.1), Vector2(etu, etu + 0.03))
	e.valmis(p, "Etuseina", O.pinta(6, Color(0.86, 0.87, 0.86), Color(0.86, 0.87, 0.86), 0.7))
	var vapaat: Array[Transform3D] = []
	var ylataso := RIVI_Y + RIVEJA * RIVI_H
	for r in RIVEJA:
		var paikka := Vector3(0, RIVI_Y + r * RIVI_H, etu - (r + 1) * RIVI_S)
		for l in LOHKOT.size():
			if l == LOHKOT.size() - 1 and r >= SEISOMA:
				continue
			var ank := []
			for k: Array in katsojat:
				if k[1] == r and k[0] > LOHKOT[l][0] and k[0] < LOHKOT[l][1]:
					ank.append(float(k[0]))
			for x in _istuinpaikat(LOHKOT[l][0], LOHKOT[l][1], ank.duplicate()):
				if ank.has(x):
					var mi := MeshInstance3D.new()
					mi.name = "Istuin_auki"
					mi.mesh = istuin(true)
					mi.position = paikka + Vector3(x, 0, 0)
					p.add_child(mi)
				else:
					vapaat.append(Transform3D(Basis.IDENTITY, paikka + Vector3(x, 0, 0)))
	_monista(p, istuin(false), vapaat, "Istuimet")
	# Porraskäytävien puoliaskelmat ja keltaiset reunat.
	e = S.Era.new()
	var bet := Color(0.56, 0.56, 0.55)
	for x: float in KAYTAVAT:
		for r in RIVEJA:
			var y := RIVI_Y + r * RIVI_H
			var z := etu - r * RIVI_S
			O.pala(e, Vector2(x - 0.62, x + 0.62), Vector2(y, y + 0.006), Vector2(z - 0.05, z - 0.006), O.KELTA.darkened(0.08))
			if r > 0:
				O.pala(e, Vector2(x - 0.62, x + 0.62), Vector2(y - RIVI_H, y - RIVI_H / 2.0), Vector2(z - 0.002, z + 0.3), bet)
				O.pala(e, Vector2(x - 0.62, x + 0.62), Vector2(y - RIVI_H / 2.0, y - RIVI_H / 2.0 + 0.006), Vector2(z + 0.25, z + 0.294), O.KELTA.darkened(0.08))
	# Käytävien keskikaiteet ja päätyjen kaiteet nousun suunnassa.
	var z8 := etu - 7 * RIVI_S - 0.4
	var y8 := RIVI_Y + 7 * RIVI_H
	for x: float in [-16.0, 16.0]:
		O.putki(e, Vector3(x, RIVI_Y + RIVI_H + 0.95, etu - RIVI_S - 0.4), Vector3(x, y8 + 0.95, z8), 0.025, O.PUNA, 8)
		for r: int in [1, 3, 5, 7]:
			O.putki(e, Vector3(x, RIVI_Y + r * RIVI_H, etu - r * RIVI_S - 0.4), Vector3(x, RIVI_Y + r * RIVI_H + 0.95, etu - r * RIVI_S - 0.4), 0.022, O.PUNA, 8)
	for s: float in [-1.0, 1.0]:
		var x := s * (PUOLI - 0.06)
		for d: float in [0.5, 1.0]:
			O.putki(e, Vector3(x, RIVI_Y + RIVI_H + d, etu - RIVI_S - 0.1), Vector3(x, RIVI_Y + 8 * RIVI_H + d, etu - 8 * RIVI_S - 0.1), 0.025, O.PUNA, 8)
		for r in range(1, RIVEJA):
			O.putki(e, Vector3(x, RIVI_Y + r * RIVI_H, etu - r * RIVI_S - 0.1), Vector3(x, RIVI_Y + r * RIVI_H + 1.0, etu - r * RIVI_S - 0.1), 0.02, O.PUNA, 8)
		_sivuportaat(e, s, etu)
	# Etukaide: tummanpunaiset putket, välissä harmaat levyt; yläputken alla rako eturivin käsille.
	var zk := etu + 0.06
	O.putki(e, Vector3(-PUOLI, 2.3, zk), Vector3(PUOLI, 2.3, zk), 0.03, O.PUNA, 10)
	O.putki(e, Vector3(-PUOLI, 1.52, zk), Vector3(PUOLI, 1.52, zk), 0.02, O.PUNA, 8)
	var lv := S.Era.new()
	for k in 29:
		var x := -PUOLI + 0.03 + k * (2.0 * PUOLI - 0.06) / 28.0
		O.putki(e, Vector3(x, RIVI_Y - 0.25, zk), Vector3(x, 2.3, zk), 0.024, O.PUNA, 8)
		O.pala(e, Vector2(x - 0.05, x + 0.05), Vector2(RIVI_Y - 0.3, RIVI_Y - 0.12), Vector2(etu + 0.03, etu + 0.042), O.PUNA)
		if k < 28:
			O.pala(lv, Vector2(x + 0.07, x + 1.92), Vector2(1.58, 2.04), Vector2(zk - 0.005, zk + 0.005))
	# Seisomakatsomon nojakaide kannattajien edessä.
	var ys := RIVI_Y + (SEISOMA + 1) * RIVI_H
	var zs := etu - (SEISOMA + 1) * RIVI_S + 0.1
	for d: float in [0.62, 1.08]:
		O.putki(e, Vector3(17.0, ys + d, zs), Vector3(27.4, ys + d, zs), 0.026, O.PUNA, 8)
	for k in 7:
		var x := 17.0 + k * 10.4 / 6.0
		O.putki(e, Vector3(x, ys - RIVI_H, zs), Vector3(x, ys + 1.08, zs), 0.022, O.PUNA, 8)
	e.valmis(p, "Kaiteet")
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.55, 0.57, 0.6)
	lm.roughness = 0.4
	lv.valmis(p, "Kaidelevyt", lm)
	_takaseina(p, etu - RIVEJA * RIVI_S - 0.05, ylataso)


## Portaat ensimmäiseltä riviltä lattialle katsomon päissä (nousevat keskelle päin).
static func _sivuportaat(e: S.Era, s: float, etu: float) -> void:
	var n := 7
	for k in n - 1:
		var x0 := PUOLI + k * 0.28
		var y := RIVI_Y * (n - 1 - k) / n
		O.pala(e, Vector2(minf(s * x0, s * (x0 + 0.28)), maxf(s * x0, s * (x0 + 0.28))), Vector2(0, y), Vector2(etu - RIVI_S, etu), Color(0.55, 0.55, 0.54))
		var r := s * (x0 + 0.25)
		O.pala(e, Vector2(r - 0.025, r + 0.025), Vector2(y, y + 0.006), Vector2(etu - RIVI_S, etu), O.KELTA.darkened(0.08))
	var a := Vector3(s * PUOLI, RIVI_Y + 1.0, 0)
	var b := Vector3(s * (PUOLI + 0.28 * (n - 1)), 1.0, 0)
	for z: float in [etu - 0.04, etu - RIVI_S + 0.04]:
		O.putki(e, a + Vector3(0, 0, z), b + Vector3(0, 0, z), 0.025, O.PUNA, 8)
		O.putki(e, a + Vector3(0, -0.45, z), b + Vector3(0, -0.45, z), 0.018, O.PUNA, 8)
		for t: float in [0.0, 0.5, 1.0]:
			var q := a.lerp(b, t)
			O.putki(e, Vector3(q.x, maxf(q.y - 1.1, 0.0), z), Vector3(q.x, q.y, z), 0.022, O.PUNA, 8)


## Katsomon takaseinä (etupinta z), hallin nimi, selostamon koppi, kaapelihylly ja takana olevan varaston katto ja päädyt.
static func _takaseina(p: Node3D, z: float, y0: float) -> void:
	var y1 := y0 + 3.0
	var e := S.Era.new()
	O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(0, y1), Vector2(z - 0.3, z))
	for s: float in [-1.0, 1.0]:
		O.pala(e, Vector2(s * PUOLI - 0.1, s * PUOLI + 0.1), Vector2(0, y1), Vector2(O.Z0 + 0.15, z - 0.3))
	e.valmis(p, "Takaseina", O.pinta(6, Color(0.86, 0.87, 0.86), Color(0.86, 0.87, 0.86), 0.75))
	e = S.Era.new()
	O.pala(e, Vector2(-PUOLI - 0.1, PUOLI + 0.1), Vector2(y1, y1 + 0.12), Vector2(O.Z0 + 0.15, z + 0.06), Color(0.6, 0.6, 0.59))
	O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(y0 + 1.75, y0 + 1.95), Vector2(z, z + 0.012), O.SINI)  # raita
	O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(y0 + 1.63, y0 + 1.68), Vector2(z, z + 0.012), O.KELTA)
	# Kaapelihylly tikkaineen ja kaapelit.
	for d: float in [0.1, 0.4]:
		O.pala(e, Vector2(-PUOLI, PUOLI), Vector2(y1 - 0.28, y1 - 0.22), Vector2(z + d - 0.01, z + d + 0.01), O.HARMAA)
	for k in 57:
		O.pala(e, Vector2(-PUOLI + k - 0.015 if k > 0 else -PUOLI, -PUOLI + k + 0.015 if k < 56 else PUOLI), Vector2(y1 - 0.275, y1 - 0.255), Vector2(z + 0.1, z + 0.4), O.HARMAA)
	for k in 4:
		O.putki(e, Vector3(-PUOLI, y1 - 0.235, z + 0.16 + k * 0.055), Vector3(PUOLI, y1 - 0.235, z + 0.16 + k * 0.055), 0.016, [O.TUMMA, Color(0.75, 0.75, 0.72), O.TUMMA, Color(0.2, 0.3, 0.6)][k], 6)
	# Selostamo: koppi takaseinässä, ikkunat kentälle.
	var a := 2.7
	var zk := z + 0.75
	var yp := y0 + 1.0
	O.pala(e, Vector2(-a, a), Vector2(yp, yp + 0.6), Vector2(z, zk), Color(0.8, 0.81, 0.8))
	O.pala(e, Vector2(-a - 0.08, a + 0.08), Vector2(y1 - 0.14, y1 + 0.1), Vector2(z, zk + 0.1), O.SINI)
	for x: float in [-a + 0.04, -0.9, 0.9, a - 0.04]:
		O.pala(e, Vector2(x - 0.04, x + 0.04), Vector2(yp + 0.6, y1 - 0.14), Vector2(zk - 0.08, zk), O.VALKO)
	for s: float in [-1.0, 1.0]:
		O.pala(e, Vector2(s * a - 0.03, s * a + 0.03), Vector2(yp, y1 - 0.14), Vector2(z, zk), Color(0.8, 0.81, 0.8))
	O.pala(e, Vector2(-a, a), Vector2(yp + 0.56, yp + 0.62), Vector2(zk - 0.5, zk + 0.02), Color(0.5, 0.36, 0.22))
	for x: float in [-1.6, 0.35, 1.7]:  # mikrofonit ja kuvaruudut
		O.pala(e, Vector2(x - 0.2, x + 0.2), Vector2(yp + 0.62, yp + 0.95), Vector2(zk - 0.45, zk - 0.15), O.TUMMA)
		O.putki(e, Vector3(x + 0.45, yp + 0.62, zk - 0.2), Vector3(x + 0.45, yp + 0.95, zk - 0.3), 0.012, O.TUMMA)
		e.pallo(0.035, Vector3(x + 0.45, yp + 0.97, zk - 0.31), Color(0.7, 0.15, 0.1))
	e.valmis(p, "Takaseinan_osat")
	var hs := S.Era.new()
	O.pala(hs, Vector2(-a + 0.04, a - 0.04), Vector2(yp + 0.62, y1 - 0.16), Vector2(z + 0.004, z + 0.02))
	hs.valmis(p, "Selostamon_valo", K.hehku(Color(0.75, 0.66, 0.5), 0.35))
	S.laatikko(p, Vector3(2.0 * a - 0.08, y1 - 0.14 - yp - 0.6, 0.008), Vector3(0, (yp + 0.6 + y1 - 0.14) / 2.0, zk - 0.04), K.lasi(Color(0.7, 0.8, 0.85), 0.22))
	O.kyltti(p, "SELOSTAMO", Vector3(0, yp + 0.3, zk + 0.016), 0.0, O.VALKO, O.SINI, 0.3, 40, O.SINI)
	for x: float in [-15.0, 15.0]:
		O.kyltti(p, "KAJAANIN JÄÄHALLI", Vector3(x, y0 + 2.35, z + 0.03), 0.0, Color(0.13, 0.28, 0.6), Color(0.97, 0.97, 0.95), 0.62, 90)


# --- Aitiot ---------------------------------------------------------------------------------------------------------

## Vaihtoaitiot, jäähyaitiot ja toimitsijat laidan takana (+Z). hz = laidan sisäpinta. Takaseinän keskellä on pelin TOIMITSIJAT-kyltti.
static func aitiot(p: Node3D, hz: float) -> void:
	var e := S.Era.new()
	O.pala(e, Vector2(-15, 15), Vector2(0.025, 0.175), Vector2(hz + 0.24, hz + 3.0))
	e.valmis(p, "Aitiomatto", O.pinta(5, Color(0.19, 0.2, 0.22), Color(0.32, 0.36, 0.42), 0.85))
	var y0 := 0.175
	var zt := hz + 3.05  # takaseinän etupinta
	e = S.Era.new()
	var val := Color(0.9, 0.91, 0.9)
	# Takaseinä: valkoiset levyt alumiinitolpissa, sininen yläreuna ja keltainen potkulista.
	O.pala(e, Vector2(-14.2, 14.2), Vector2(0.0, 2.4), Vector2(zt, zt + 0.06), val)
	O.pala(e, Vector2(-14.2, 14.2), Vector2(2.4, 2.47), Vector2(zt - 0.03, zt + 0.09), O.SINI)
	O.pala(e, Vector2(-14.2, 14.2), Vector2(y0, y0 + 0.2), Vector2(zt - 0.012, zt), O.KELTA)
	for k in 15:
		var x := -14.2 + k * 28.4 / 14.0
		O.pala(e, Vector2(x - 0.03, x + 0.03), Vector2(0, 2.4), Vector2(zt + 0.06, zt + 0.14), O.HARMAA)
		O.pala(e, Vector2(x - 0.02, x + 0.02), Vector2(0.38, 2.4), Vector2(zt - 0.008, zt), O.HARMAA)
	# Väliseinät: vaihtoaition päät, jäähyaitioiden ja toimitsijoiden välit (alaosa valkoinen, päällä pleksi).
	var pl := S.Era.new()
	for x: float in [-13.9, -4.05, -2.1, 2.1, 4.05, 13.9]:
		O.pala(e, Vector2(x - 0.025, x + 0.025), Vector2(y0, 1.15), Vector2(hz + 0.3, zt), val)
		O.pala(e, Vector2(x - 0.04, x + 0.04), Vector2(1.15, 1.2), Vector2(hz + 0.3, zt), O.SINI)
		O.pala(pl, Vector2(x - 0.006, x + 0.006), Vector2(1.2, 1.95), Vector2(hz + 0.4, zt - 0.05))
	pl.valmis(p, "Valipleksit", K.lasi(Color(0.82, 0.9, 0.95), 0.18))
	# Penkit: kolme rimaa teräspukeilla. Pelaajien penkit ±4,2..13,7 ja jäähypenkit.
	for q: Array in [[4.25, 13.7, 5], [2.25, 3.9, 2]]:
		for s: float in [-1.0, 1.0]:
			var kesk: float = s * (q[0] + q[1]) / 2.0
			var lev: float = q[1] - q[0]
			for i in 3:
				S.puu(p, Vector3(lev, 0.035, 0.125), Vector3(kesk, y0 + 0.45, hz + 2.26 + i * 0.14), Color(0.62, 0.44, 0.25).lightened(0.04 * i), Vector3.ZERO, 0.45)
			for k in int(q[2]):
				var x: float = kesk - lev / 2.0 + 0.15 + k * (lev - 0.3) / (q[2] - 1)
				O.pala(e, Vector2(x - 0.02, x + 0.02), Vector2(y0 + 0.39, y0 + 0.432), Vector2(hz + 2.2, hz + 2.62), O.TUMMA)
				for z: float in [2.23, 2.57]:
					O.pala(e, Vector2(x - 0.02, x + 0.02), Vector2(y0, y0 + 0.39), Vector2(hz + z - 0.02, hz + z + 0.02), O.TUMMA)
				O.pala(e, Vector2(x - 0.02, x + 0.02), Vector2(y0 + 0.1, y0 + 0.13), Vector2(hz + 2.23, hz + 2.57), O.TUMMA)
	_pelaajien_tavarat(e, hz, y0, zt)
	_toimitsijat(p, e, hz, y0)
	e.valmis(p, "Aitiot")
	# Mainokset pelaajien penkkien taakse takaseinään.
	var tf := func(x: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI), Vector3(x, 1.72, zt - 0.03))
	O.mainosrivi(p, [[-13.9, -4.2], [4.2, 13.9]], tf, 4, 0.72, 90, 0.4)


## Vaihtoaition tavarat: mailat telineessä ja seinää vasten, juomapullot, pyyhkeet, kiekkoämpäri, huoltolaukku ja hanskoja.
static func _pelaajien_tavarat(e: S.Era, hz: float, y0: float, zt: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var yp := y0 + 0.468
	for s: float in [-1.0, 1.0]:
		var sv := O.SINI if s < 0.0 else Color(0.65, 0.12, 0.12)
		# Mailateline aition päässä: kaksi vaakaputkea ja kahdeksan mailaa pystyssä, lapa ylhäällä.
		var x0 := s * 13.0
		for y: float in [0.55, 1.05]:
			O.pala(e, Vector2(x0 - 0.75, x0 + 0.75), Vector2(y0 + y, y0 + y + 0.04), Vector2(zt - 0.2, zt - 0.03), O.HARMAA)
		for k in 8:
			var x := x0 - 0.63 + k * 0.18
			var vari := [Color(0.82, 0.68, 0.45), Color(0.15, 0.15, 0.17), Color(0.75, 0.6, 0.38)][k % 3] as Color
			var yl := y0 + 1.42 + rng.randf_range(0.0, 0.06)
			O.sauva(e, Vector3(x, y0 + 0.02, zt - 0.17), Vector3(x + 0.02, yl, zt - 0.06), 0.022, 0.03, vari)
			O.sauva(e, Vector3(x + 0.02, yl, zt - 0.06), Vector3(x + 0.02 - s * 0.29, yl + 0.13, zt - 0.075), 0.07, 0.012, Color(0.12, 0.12, 0.13) if k % 2 == 0 else vari)
			O.sauva(e, Vector3(x, y0 + 0.02, zt - 0.17), Vector3(x, y0 + 0.24, zt - 0.152), 0.027, 0.035, Color(0.93, 0.93, 0.92))
		# Pullot korissa laidan kaiteen takana ja penkillä.
		for b: float in [6.0, 9.6]:
			var x := s * b
			O.pala(e, Vector2(x - 0.24, x + 0.24), Vector2(0.86, 0.89), Vector2(hz + 0.24, hz + 0.42), O.HARMAA)
			for r: float in [0.25, 0.42]:
				O.pala(e, Vector2(x - 0.24, x + 0.24), Vector2(0.97, 0.985), Vector2(hz + r - 0.006, hz + r + 0.006), O.HARMAA)
			for k in 5:
				_pullo(e, Vector3(x - 0.18 + k * 0.09, 0.89, hz + 0.33), sv if k % 2 == 0 else Color(0.92, 0.92, 0.9))
		for b: float in [5.1, 8.3, 11.4]:
			_pullo(e, Vector3(s * b, yp, hz + 2.32), sv)
		# Pyyhkeet penkillä: taitettu pino ja reunan yli roikkuva.
		for k in 4:
			e.laatikko(Vector3(0.34, 0.028, 0.24), Vector3(s * 7.1, yp + 0.016 + k * 0.03, hz + 2.4), Color(0.93, 0.93, 0.9) if k % 2 == 0 else sv.lightened(0.25), Vector3(0, 4.0 * (k - 1.5), 0))
		e.laatikko(Vector3(0.3, 0.014, 0.36), Vector3(s * 10.3, yp + 0.009, hz + 2.39), Color(0.92, 0.92, 0.88))
		e.laatikko(Vector3(0.3, 0.26, 0.014), Vector3(s * 10.3, yp - 0.115, hz + 2.185), Color(0.92, 0.92, 0.88))
		e.laatikko(Vector3(0.3, 0.03, 0.016), Vector3(s * 10.3, yp - 0.2, hz + 2.182), sv)
		# Kiekkoämpäri ja huoltolaukku.
		var ax := s * 5.6
		e.lierio(0.16, 0.13, 0.3, Vector3(ax, y0 + 0.15, hz + 1.5), Color(0.92, 0.92, 0.9), Vector3.ZERO, 18)
		e.lierio(0.148, 0.148, 0.012, Vector3(ax, y0 + 0.3, hz + 1.5), Color(0.08, 0.08, 0.09), Vector3.ZERO, 18)
		for k in 7:
			var a := k * TAU / 7.0
			e.lierio(0.038, 0.038, 0.026, Vector3(ax + 0.085 * cos(a), y0 + 0.32 + 0.01 * (k % 3), hz + 1.5 + 0.085 * sin(a)), Color(0.05, 0.05, 0.055), Vector3(12.0 * sin(a), 0, 14.0 * cos(a)), 12)
		var lx := s * 12.0
		e.laatikko(Vector3(0.52, 0.28, 0.26), Vector3(lx, y0 + 0.14, hz + 1.75), Color(0.75, 0.12, 0.1))
		e.laatikko(Vector3(0.54, 0.03, 0.28), Vector3(lx, y0 + 0.29, hz + 1.75), Color(0.62, 0.09, 0.08))
		e.laatikko(Vector3(0.11, 0.035, 0.004), Vector3(lx, y0 + 0.15, hz + 1.618), Color(0.96, 0.96, 0.94))
		e.laatikko(Vector3(0.035, 0.11, 0.004), Vector3(lx, y0 + 0.15, hz + 1.617), Color(0.96, 0.96, 0.94))
		O.putki(e, Vector3(lx - 0.09, y0 + 0.35, hz + 1.75), Vector3(lx + 0.09, y0 + 0.35, hz + 1.75), 0.012, O.TUMMA)
		for d: float in [-0.09, 0.09]:
			O.putki(e, Vector3(lx + d, y0 + 0.3, hz + 1.75), Vector3(lx + d, y0 + 0.35, hz + 1.75), 0.01, O.TUMMA)
		# Hanskapari ja kypärä penkillä.
		for d: float in [0.0, 0.2]:
			e.laatikko(Vector3(0.13, 0.1, 0.17), Vector3(s * 12.6 + d, yp + 0.05, hz + 2.4), sv, Vector3(0, 20.0 * d * 5.0 - 10.0, 0))
			e.laatikko(Vector3(0.12, 0.08, 0.09), Vector3(s * 12.6 + d, yp + 0.042, hz + 2.28), sv.darkened(0.35), Vector3(0, 20.0 * d * 5.0 - 10.0, 0))
		e.pallo(0.135, Vector3(s * 6.4, yp + 0.075, hz + 2.41), sv.lightened(0.05), Vector3(0.88, 0.85, 1.05))
		e.laatikko(Vector3(0.2, 0.05, 0.1), Vector3(s * 6.4, yp + 0.03, hz + 2.33), sv.darkened(0.2))


static func _pullo(e: S.Era, q: Vector3, c: Color) -> void:
	e.lierio(0.034, 0.036, 0.15, q + Vector3(0, 0.075, 0), c, Vector3.ZERO, 12)
	e.lierio(0.018, 0.035, 0.03, q + Vector3(0, 0.165, 0), Color(0.12, 0.12, 0.14), Vector3.ZERO, 12)
	e.lierio(0.008, 0.01, 0.03, q + Vector3(0, 0.195, 0), Color(0.85, 0.85, 0.83), Vector3.ZERO, 8)


## Toimitsijapöytä kentän keskellä: kojelauta kelloineen, mikrofoni, paperit, tuolit.
static func _toimitsijat(p: Node3D, e: S.Era, hz: float, y0: float) -> void:
	var z0 := hz + 1.05
	var kork := 1.1
	O.pala(e, Vector2(-1.95, 1.95), Vector2(y0, kork - 0.03), Vector2(z0, z0 + 0.03), Color(0.88, 0.89, 0.88))
	for x: float in [-1.92, -0.64, 0.64, 1.92]:
		O.pala(e, Vector2(x - 0.03, x + 0.03), Vector2(y0, kork - 0.03), Vector2(z0 + 0.03, z0 + 0.6), Color(0.8, 0.81, 0.8))
		O.pala(e, Vector2(x - 0.02, x + 0.02), Vector2(y0, kork - 0.03), Vector2(z0 - 0.008, z0), O.SINI)
	S.puu(p, Vector3(4.0, 0.035, 0.72), Vector3(0, kork - 0.0125, z0 + 0.32), Color(0.68, 0.5, 0.3), Vector3.ZERO, 0.4)
	var yp := kork + 0.005
	# Kellon ohjauspöytä: vino etulevy, näyttö, painikkeet ja vivut; toinen pöytä jäähyille.
	for q: Array in [[-0.35, 0.62], [0.75, 0.42]]:
		var x: float = q[0]
		var l: float = q[1]
		e.laatikko(Vector3(l, 0.09, 0.3), Vector3(x, yp + 0.045, z0 + 0.36), Color(0.2, 0.21, 0.24))
		e.laatikko(Vector3(l - 0.02, 0.012, 0.29), Vector3(x, yp + 0.105, z0 + 0.36), Color(0.62, 0.63, 0.64), Vector3(-8, 0, 0))
		e.laatikko(Vector3(l * 0.5, 0.006, 0.07), Vector3(x, yp + 0.125, z0 + 0.28), Color(0.35, 0.05, 0.04), Vector3(-8, 0, 0))
		for k in 8:
			e.laatikko(Vector3(0.03, 0.012, 0.03), Vector3(x - l * 0.38 + k * l * 0.108, yp + 0.112, z0 + 0.4), [Color(0.8, 0.12, 0.1), Color(0.15, 0.5, 0.25), O.KELTA, Color(0.9, 0.9, 0.88)][k % 4], Vector3(-8, 0, 0))
	# Mikrofoni jalassa, pöytäkirja, kynä, termoskannu ja mukit.
	e.lierio(0.055, 0.06, 0.02, Vector3(-1.2, yp + 0.01, z0 + 0.3), O.TUMMA, Vector3.ZERO, 14)
	O.putki(e, Vector3(-1.2, yp + 0.02, z0 + 0.3), Vector3(-1.2, yp + 0.24, z0 + 0.34), 0.007, Color(0.5, 0.5, 0.52))
	O.putki(e, Vector3(-1.2, yp + 0.24, z0 + 0.34), Vector3(-1.2, yp + 0.29, z0 + 0.43), 0.02, O.TUMMA, 10)
	for k in 3:
		e.laatikko(Vector3(0.21, 0.004, 0.297), Vector3(-0.92 + k * 0.012, yp + 0.003 + k * 0.004, z0 + 0.4), Color(0.95, 0.95, 0.92), Vector3(0, 6.0 * k - 5.0, 0))
	e.laatikko(Vector3(0.14, 0.003, 0.008), Vector3(-0.88, yp + 0.016, z0 + 0.45), Color(0.1, 0.2, 0.6), Vector3(0, 30, 0))
	e.lierio(0.05, 0.055, 0.24, Vector3(1.35, yp + 0.12, z0 + 0.4), Color(0.7, 0.12, 0.1), Vector3.ZERO, 16)
	e.lierio(0.04, 0.045, 0.05, Vector3(1.35, yp + 0.265, z0 + 0.4), Color(0.9, 0.9, 0.87), Vector3.ZERO, 16)
	for q: Vector2 in [Vector2(1.52, 0.33), Vector2(1.6, 0.47), Vector2(0.2, 0.5)]:
		e.lierio(0.038, 0.032, 0.085, Vector3(q.x, yp + 0.043, z0 + q.y), Color(0.93, 0.93, 0.9), Vector3.ZERO, 14)
		e.lierio(0.032, 0.032, 0.003, Vector3(q.x, yp + 0.0865, z0 + q.y), Color(0.22, 0.12, 0.06), Vector3.ZERO, 14)
	# Tuolit pöydän takana: korkea istuin neljä jalkaa ja selkänoja.
	for x: float in [-1.15, 0.0, 1.15]:
		var z := z0 + 1.0
		e.laatikko(Vector3(0.38, 0.05, 0.36), Vector3(x, y0 + 0.62, z), Color(0.16, 0.17, 0.2))
		e.laatikko(Vector3(0.36, 0.26, 0.03), Vector3(x, y0 + 0.92, z + 0.2), Color(0.16, 0.17, 0.2), Vector3(-6, 0, 0))
		for sx: float in [-0.16, 0.16]:
			for sz: float in [-0.14, 0.16]:
				O.putki(e, Vector3(x + sx, y0, z + sz * 1.15), Vector3(x + sx, y0 + 0.6, z + sz), 0.012, Color(0.6, 0.61, 0.63))
			O.putki(e, Vector3(x + sx, y0 + 0.6, z + 0.16), Vector3(x + sx, y0 + 0.95, z + 0.2), 0.012, Color(0.6, 0.61, 0.63))
		O.putki(e, Vector3(x - 0.16, y0 + 0.25, z - 0.15), Vector3(x + 0.16, y0 + 0.25, z - 0.15), 0.01, Color(0.6, 0.61, 0.63))


# --- Yläparvi ja pukuhuoneiden käytävä (+Z) --------------------------------------------------------------------------

const PARVI_Y := 3.05
const PARVI_Z := 20.2


## Yläparvi eteläseinällä: betonilaatta pilareilla, kaide, kaksi istuinriviä, banderollit ja portaat. Alla pukuhuoneiden ovet.
static func parvi(p: Node3D) -> void:
	var x0 := O.X0 + 0.15
	var x1 := 24.0
	var zt := O.Z1 - 0.15
	var e := S.Era.new()
	O.pala(e, Vector2(x0, x1), Vector2(PARVI_Y - 0.22, PARVI_Y), Vector2(PARVI_Z, zt))
	O.pala(e, Vector2(x0, x1 - 2.0), Vector2(PARVI_Y, PARVI_Y + 0.36), Vector2(PARVI_Z + 2.4, PARVI_Z + 3.4))
	O.pala(e, Vector2(x0, x1 - 2.0), Vector2(PARVI_Y, PARVI_Y + 0.72), Vector2(PARVI_Z + 3.4, PARVI_Z + 4.5))
	e.valmis(p, "Parvi", O.pinta(2, Color(0.56, 0.56, 0.55), Color(0.47, 0.47, 0.47), 0.8))
	e = S.Era.new()
	var zs := PARVI_Z + 3.8  # pukuhuoneiden seinä parven alla
	O.pala(e, Vector2(x0, x1), Vector2(0, PARVI_Y - 0.22), Vector2(zs, zs + 0.2))
	O.pala(e, Vector2(x1 - 0.2, x1), Vector2(0, PARVI_Y - 0.22), Vector2(zs, zt))
	e.valmis(p, "Kaytavaseina", O.pinta(6, Color(0.88, 0.89, 0.87), Color(0.2, 0.36, 0.62), 0.7))
	e = S.Era.new()
	O.pala(e, Vector2(x0, x1), Vector2(PARVI_Y - 0.3, PARVI_Y + 0.12), Vector2(PARVI_Z - 0.03, PARVI_Z), O.SINI)  # otsalauta
	# Kaide: tummanpunaiset putket ja harmaat levyt.
	var zk := PARVI_Z + 0.12
	for y: float in [0.2, 1.1]:
		O.putki(e, Vector3(x0, PARVI_Y + y, zk), Vector3(x1 - 0.1, PARVI_Y + y, zk), 0.026, O.PUNA, 8)
		O.putki(e, Vector3(x1 - 0.1, PARVI_Y + y, zk), Vector3(x1 - 0.1, PARVI_Y + y, zt - 1.6), 0.026, O.PUNA, 8)
	var n := 31
	var lv := S.Era.new()
	for k in n + 1:
		var x := lerpf(x0 + 0.05, x1 - 0.1, float(k) / n)
		O.putki(e, Vector3(x, PARVI_Y, zk), Vector3(x, PARVI_Y + 1.1, zk), 0.022, O.PUNA, 8)
		if k < n:
			var xb := lerpf(x0 + 0.05, x1 - 0.1, float(k + 1) / n)
			O.pala(lv, Vector2(x + 0.07, xb - 0.07), Vector2(PARVI_Y + 0.26, PARVI_Y + 1.02), Vector2(zk - 0.005, zk + 0.005))
	for k in 4:
		var z := lerpf(zk, zt - 1.6, (k + 1) / 4.0)
		O.putki(e, Vector3(x1 - 0.1, PARVI_Y, z), Vector3(x1 - 0.1, PARVI_Y + 1.1, z), 0.022, O.PUNA, 8)
	# Pyöreät pilarit parven etureunan alla ja kannatinpalkki.
	O.pala(e, Vector2(x0, x1), Vector2(PARVI_Y - 0.42, PARVI_Y - 0.22), Vector2(PARVI_Z + 0.3, PARVI_Z + 0.5), Color(0.62, 0.62, 0.6))
	for k in 10:
		var x := O.RISTIKKO_X + k * O.RISTIKKO_V
		e.lierio(0.14, 0.14, PARVI_Y - 0.42, Vector3(x, (PARVI_Y - 0.42) / 2.0, PARVI_Z + 0.4), Color(0.62, 0.13, 0.12), Vector3.ZERO, 18)
		O.pala(e, Vector2(x - 0.18, x + 0.18), Vector2(0, 0.06), Vector2(PARVI_Z + 0.22, PARVI_Z + 0.58), O.HARMAA)
	_parviportaat(e, x1, zt)
	# Punaiset ja siniset kangasliuskat eteläseinän pilareissa parven yllä.
	for k in range(1, 10):
		var x := O.RISTIKKO_X + k * O.RISTIKKO_V
		var c := Color(0.68, 0.1, 0.1) if k % 2 == 0 else O.SINI
		var zb := zt - 0.44 - 0.03
		O.pala(e, Vector2(x - 0.42, x + 0.42), Vector2(4.6, 7.9), Vector2(zb - 0.012, zb), c)
		O.pala(e, Vector2(x - 0.42, x + 0.42), Vector2(5.0, 5.12), Vector2(zb - 0.018, zb), Color(0.95, 0.95, 0.93))
		O.pala(e, Vector2(x - 0.42, x + 0.42), Vector2(5.2, 5.24), Vector2(zb - 0.018, zb), Color(0.95, 0.95, 0.93))
		O.putki(e, Vector3(x - 0.48, 7.92, zb), Vector3(x + 0.48, 7.92, zb), 0.022, O.HARMAA)
		O.putki(e, Vector3(x - 0.44, 4.6, zb), Vector3(x + 0.44, 4.6, zb), 0.018, O.HARMAA)
	# Valaisimet parven alla.
	e.valmis(p, "Parvikaiteet")
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.55, 0.57, 0.6)
	lm.roughness = 0.4
	lv.valmis(p, "Parvilevyt", lm)
	var vl := S.Era.new()
	for k in 9:
		var x := O.RISTIKKO_X + (k + 0.5) * O.RISTIKKO_V
		O.pala(vl, Vector2(x - 0.6, x + 0.6), Vector2(PARVI_Y - 0.27, PARVI_Y - 0.22), Vector2(PARVI_Z + 2.0, PARVI_Z + 2.16))
	vl.valmis(p, "Parvivalot", K.hehku(Color(0.95, 0.97, 1.0), 1.3))
	# Istuimet: kaksi riviä kasvot kentälle (-Z).
	var xfs: Array[Transform3D] = []
	var kaanto := Basis(Vector3.UP, PI)
	for r: Array in [[0.36, PARVI_Z + 3.4], [0.72, PARVI_Z + 4.5]]:
		var x := x0 + 0.6
		while x < x1 - 2.4:
			if fposmod(x + 36.0, 13.0) > 1.3:
				xfs.append(Transform3D(kaanto, Vector3(x, PARVI_Y + r[0], r[1])))
			x += ISTUIN_VALI
	_monista(p, istuin(false), xfs, "Parvi_istuimet")
	e = S.Era.new()  # selkälevy ylemmän rivin takana
	O.pala(e, Vector2(x0, x1 - 2.0), Vector2(PARVI_Y, PARVI_Y + 1.6), Vector2(PARVI_Z + 4.5, PARVI_Z + 4.56), Color(0.78, 0.79, 0.78))
	e.valmis(p, "Parvi_selka")
	# Pukuhuoneiden ovet ja kyltit.
	for q: Array in [[-29.0, "VARASTO"], [-21.0, "KOPPI 4"], [-15.0, "KOPPI 3"], [-7.5, "TUOMARIT"], [0.0, "ENSIAPU"], [7.5, "KOPPI 2"], [14.0, "KOPPI 1"], [20.5, "WC"]]:
		var ov := S.ovi(0.95, 2.1, 0, Color(0.3, 0.42, 0.62), Color(0.82, 0.83, 0.82))
		S.aseta(p, ov, Vector3(q[0], 0, zs - 0.085), Vector3(0, 0, -1))
		O.kyltti(p, q[1], Vector3(q[0], 2.38, zs - 0.02), PI, O.VALKO, Color(0.12, 0.2, 0.42), 0.2, 28, Color(0.12, 0.2, 0.42))
	S.aseta(p, S.sammutin(), Vector3(-3.6, 0.7, zs), Vector3(0, 0, -1))
	S.aseta(p, S.ilmoitustaulu(Vector2(1.6, 1.0), 4, "JÄÄVUOROT"), Vector3(3.8, 1.5, zs), Vector3(0, 0, -1))
	# Kangasbanderollit parven kaiteessa.
	for q: Array in [[-24.0, "HYVÄ HOKKI!", O.SINI, Color(0.97, 0.97, 0.95)], [-6.0, "LAIDASTA LAITAAN", Color(0.94, 0.94, 0.9), Color(0.7, 0.1, 0.1)],
			[12.0, "KAINUU KANNUSTAA", Color(0.68, 0.1, 0.1), Color(0.97, 0.97, 0.95)]]:
		var b := Kyltit.banderolli(p, q[1], q[2], q[3], {"font": 100, "naru": 0.0})
		b.position = Vector3(q[0], PARVI_Y + 0.62, zk - 0.035)
		b.rotation.y = PI
		b.set_meta("liikkuu", true)


## Teräsportaat parvelta itään: ritiläaskelmat reisilankkujen välissä.
static func _parviportaat(e: S.Era, x1: float, zt: float) -> void:
	var n := 16
	var ala := x1 + n * 0.28
	for z: float in [zt - 1.45, zt - 0.25]:
		O.sauva(e, Vector3(x1, PARVI_Y - 0.1, z), Vector3(ala, 0.0, z), 0.05, 0.22, O.HARMAA)
		O.putki(e, Vector3(x1, PARVI_Y + 1.0, z), Vector3(ala, 1.0, z), 0.025, O.PUNA, 8)
		for t: float in [0.0, 0.33, 0.67, 1.0]:
			var x := lerpf(x1, ala, t)
			var y := PARVI_Y * (1.0 - t)
			O.putki(e, Vector3(x, y, z), Vector3(x, y + 1.0, z), 0.02, O.PUNA, 8)
	for k in n - 1:
		var y := PARVI_Y * (n - 1 - k) / n
		O.pala(e, Vector2(x1 + k * 0.28, x1 + k * 0.28 + 0.29), Vector2(y - 0.035, y), Vector2(zt - 1.42, zt - 0.28), O.HARMAA.darkened(0.2))


# --- Päädyt ---------------------------------------------------------------------------------------------------------

## Länsipääty: hätäpoistumisovet, mainostaulut, kello, varamaali, lumikolat ja jäänhoidon tynnyrit. Itäpääty: ovet, mainokset ja kahvio.
static func paadyt(p: Node3D, verkko_maali: Callable) -> void:
	var xw := O.X0 + 0.15
	var xe := O.X1 - 0.15
	for q: Array in [[xw, -11.8, 1.0], [xw, 11.8, 1.0], [xe, -18.0, -1.0], [xe, 11.8, -1.0]]:
		var etu := Vector3(q[2], 0, 0)
		_tupla_ovi(p, Vector3(q[0], 0, q[1]), etu)
		S.aseta(p, S.poistumiskyltti("ULOS"), Vector3(q[0], 2.62, q[1]), etu)
		S.aseta(p, S.sammutin(), Vector3(q[0] + q[2] * 0.06, 0.7, q[1] + 1.9), etu)
	# Isot mainostaulut päätyseinissä kentän suuntaan, pilarien välien keskellä. q[4] = suurin leveys.
	var m := O.MAINOKSET
	for q: Array in [[xw, -4.4, 1.0, 8, 7.4], [xw, 4.4, 1.0, 0, 7.4], [xe, -11.75, -1.0, 6, 5.5], [xe, 18.25, -1.0, 3, 5.5]]:
		var a: Array = m[q[3]]
		var k := O.kyltti(p, a[0], Vector3(q[0] + q[2] * 0.045, 5.6, q[1]), q[2] * PI / 2.0, a[1], a[2], 1.7, 180, a[2])
		k.name = "Mainostaulu"
		Kyltit.skaalaa(k, minf(1.0, float(q[4]) / float(k.get_meta("width"))))  # mahtuu pilarien väliin
	S.aseta(p, S.kello(0.42, 1140.0), Vector3(xw, 7.6, 0), Vector3(1, 0, 0))
	verkko_maali.call(Vector3(-36.4, 0, -2.4), PI / 2.0)
	var e := S.Era.new()
	# Lumikolat seinää vasten, vesitynnyrit ja harjat.
	for k in 4:
		var z := 1.2 + k * 0.62
		O.putki(e, Vector3(xw + 0.55, 0.3, z), Vector3(xw + 0.12, 1.5, z), 0.016, Color(0.68, 0.5, 0.3), 8)
		O.sauva(e, Vector3(xw + 0.68, 0.02, z), Vector3(xw + 0.52, 0.42, z), 0.5, 0.02, [O.SINI, Color(0.75, 0.14, 0.1)][k % 2])
	for k in 3:
		var q := Vector3(xw + 0.6 + 0.12 * (k % 2), 0, 4.4 + k * 0.72)
		e.lierio(0.3, 0.3, 0.88, q + Vector3(0, 0.44, 0), O.SINI.lightened(0.08), Vector3.ZERO, 20)
		for y: float in [0.3, 0.58]:
			e.lierio(0.31, 0.31, 0.03, q + Vector3(0, y, 0), O.SINI.darkened(0.1), Vector3.ZERO, 20)
		e.lierio(0.28, 0.28, 0.02, q + Vector3(0, 0.885, 0), O.SINI.darkened(0.2), Vector3.ZERO, 20)
	# Harmaat ilmanvaihto- ja sähkökaapit itäpäädyssä portin vieressä.
	for z: float in [4.9, 5.75]:
		O.pala(e, Vector2(xe - 0.42, xe), Vector2(0.1, 2.0), Vector2(z - 0.4, z + 0.4), Color(0.7, 0.71, 0.7))
		O.pala(e, Vector2(xe - 0.428, xe - 0.42), Vector2(0.16, 1.94), Vector2(z - 0.36, z + 0.36), Color(0.75, 0.76, 0.75))
		for y in 6:
			O.pala(e, Vector2(xe - 0.434, xe - 0.428), Vector2(1.6 + y * 0.035, 1.615 + y * 0.035), Vector2(z - 0.2, z + 0.2), O.TUMMA)
		O.pala(e, Vector2(xe - 0.45, xe - 0.428), Vector2(1.0, 1.12), Vector2(z + 0.26, z + 0.29), O.TUMMA)
	e.valmis(p, "Paadyt")
	_kahvio(p, Vector3(41.0, 0, O.Z0 + 0.25))


static func _tupla_ovi(p: Node3D, pos: Vector3, etu: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Poistumisovi"
	S.aseta(p, n, pos, etu)
	var e := S.Era.new()
	var c := Color(0.35, 0.45, 0.6)
	var kar := Color(0.78, 0.79, 0.78)
	O.pala(e, Vector2(-1.08, 1.08), Vector2(2.2, 2.32), Vector2(0, 0.09), kar)
	for s: float in [-1.0, 1.0]:
		O.pala(e, Vector2(s * 1.04 - 0.04, s * 1.04 + 0.04), Vector2(0, 2.2), Vector2(0, 0.09), kar)
		O.pala(e, Vector2(s * 0.5 - 0.485, s * 0.5 + 0.485), Vector2(0.02, 2.19), Vector2(0, 0.065), c)
		O.pala(e, Vector2(s * 0.5 - 0.47, s * 0.5 + 0.47), Vector2(0.04, 0.3), Vector2(0.065, 0.071), Color(0.72, 0.73, 0.74))
		O.pala(e, Vector2(s * 0.5 - 0.4, s * 0.5 + 0.4), Vector2(0.98, 1.04), Vector2(0.095, 0.12), Color(0.8, 0.81, 0.82))  # hätäpuomi
		for d: float in [-0.38, 0.38]:
			O.pala(e, Vector2(s * 0.5 + d - 0.025, s * 0.5 + d + 0.025), Vector2(0.96, 1.06), Vector2(0.065, 0.12), O.TUMMA)
		O.pala(e, Vector2(s * 0.5 - 0.13, s * 0.5 + 0.13), Vector2(1.4, 1.9), Vector2(0.065, 0.07), Color(0.1, 0.13, 0.18))
	O.pala(e, Vector2(-0.006, 0.006), Vector2(0.02, 2.19), Vector2(0.065, 0.069), O.TUMMA)
	e.valmis(n)


## Kahvio katsomon itäpuolella: tiski, raidallinen lippa, hyllyt, kahvinkeitin, hinnasto ja kolme seisomapöytää.
static func _kahvio(p: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Kahvio"
	n.position = pos
	p.add_child(n)
	var e := S.Era.new()
	var w := 3.2
	var val := Color(0.9, 0.9, 0.87)
	O.pala(e, Vector2(-w, w), Vector2(0, 2.9), Vector2(0, 0.08), Color(0.85, 0.8, 0.66))
	for s: float in [-1.0, 1.0]:
		O.pala(e, Vector2(s * w - 0.06, s * w + 0.06), Vector2(0, 2.9), Vector2(0, 2.3), val)
	O.pala(e, Vector2(-w - 0.06, w + 0.06), Vector2(2.9, 3.0), Vector2(0, 2.4), val)
	O.pala(e, Vector2(-w + 0.06, w - 0.06), Vector2(0.0, 1.02), Vector2(1.7, 1.76), O.SINI)
	for k in 13:
		var x := -w + 0.2 + k * (2.0 * w - 0.4) / 12.0
		O.pala(e, Vector2(x - 0.012, x + 0.012), Vector2(0.1, 1.0), Vector2(1.76, 1.772), O.SINI.darkened(0.25))
	O.pala(e, Vector2(-w + 0.06, w - 0.06), Vector2(0, 0.1), Vector2(1.76, 1.775), O.TUMMA)
	for k in 16:  # raidallinen lippa
		var x := -w + k * 2.0 * w / 16.0
		O.sauva(e, Vector3(x + w / 16.0, 2.85, 2.38), Vector3(x + w / 16.0, 2.45, 3.0), 2.0 * w / 16.0, 0.02, Color(0.75, 0.12, 0.1) if k % 2 == 0 else Color(0.95, 0.95, 0.92))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var varit := [Color(0.85, 0.2, 0.12), Color(0.95, 0.75, 0.1), Color(0.15, 0.35, 0.65), Color(0.3, 0.55, 0.25), Color(0.95, 0.93, 0.86)]
	for y: float in [1.25, 1.65, 2.05]:
		O.pala(e, Vector2(-w + 0.1, w - 0.1), Vector2(y - 0.03, y), Vector2(0.08, 0.42), Color(0.6, 0.45, 0.28))
		S.pakkausrivi(e, -w + 0.2, w - 0.2, y, 0.25, 0.28, rng, varit)
	e.laatikko(Vector3(0.5, 0.28, 0.36), Vector3(-1.7, 1.21, 1.95), Color(0.75, 0.76, 0.77))  # makkaragrilli rullineen
	for k in 5:
		e.lierio(0.022, 0.022, 0.4, Vector3(-1.7, 1.37, 1.83 + k * 0.06), Color(0.6, 0.27, 0.14), Vector3(0, 0, 90), 10)
	for k in 6:
		e.lierio(0.036, 0.03, 0.09, Vector3(0.9 + 0.085 * (k % 3), 1.115, 1.85 + 0.09 * (k / 3)), Color(0.95, 0.95, 0.93), Vector3.ZERO, 12)
	# Seisomapöydät.
	for q: Vector2 in [Vector2(-2.6, 5.2), Vector2(0.2, 6.0), Vector2(2.9, 5.0)]:
		e.lierio(0.36, 0.36, 0.03, Vector3(q.x, 1.08, q.y), Color(0.88, 0.88, 0.85), Vector3.ZERO, 24)
		e.lierio(0.365, 0.365, 0.015, Vector3(q.x, 1.075, q.y), Color(0.4, 0.42, 0.45), Vector3.ZERO, 24)
		e.lierio(0.03, 0.03, 1.05, Vector3(q.x, 0.54, q.y), Color(0.7, 0.71, 0.73), Vector3.ZERO, 12)
		e.lierio(0.22, 0.25, 0.03, Vector3(q.x, 0.015, q.y), Color(0.4, 0.42, 0.45), Vector3.ZERO, 20)
		e.lierio(0.036, 0.03, 0.09, Vector3(q.x + 0.12, 1.14, q.y + 0.05), Color(0.95, 0.95, 0.93), Vector3.ZERO, 12)
	e.valmis(n, "Kahvio_osat")
	S.puu(n, Vector3(2.0 * w - 0.12, 0.05, 0.62), Vector3(0, 1.045, 1.95), Color(0.62, 0.44, 0.26), Vector3.ZERO, 0.4)
	S.aseta(n, K.kahvinkeitin(), Vector3(0.35, 1.07, 1.9))
	var valo := S.Era.new()
	O.pala(valo, Vector2(-1.4, 1.4), Vector2(2.84, 2.9), Vector2(1.0, 1.16))
	valo.valmis(n, "Kahviovalo", K.hehku(Color(1.0, 0.92, 0.75), 1.5))
	O.kyltti(n, "KAHVIO", Vector3(0, 3.35, 2.42), 0.0, Color(0.75, 0.12, 0.1), Color(0.98, 0.97, 0.93), 0.6, 90)
	O.kyltti(n, "KAHVI 5 MK\nPULLA 5 MK\nMAKKARA 10 MK", Vector3(2.15, 2.0, 1.72), 0.0, Color(0.12, 0.14, 0.13), Color(0.95, 0.94, 0.85), 0.16, 22, Color(0.6, 0.45, 0.28))
