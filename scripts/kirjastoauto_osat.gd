## Kirjastoauton hyllypelin (kirjastoauto_game.gd) sisätila: vain grafiikkaa. Kirjat, kyltit, leimasin, kamera ja hahmot tekee peli.
## Esikuvat (Wikimedia Commons): Interior of bookmobile 20180517 (kattoikkunat ja luukku, urakumimatto, koivulaminaattitiski
## esitelokeroineen, kupera peili, ruskeat vinyylipenkit), Lapset kirjastoautossa Tuusulan Rusutjärvellä 1971 (puulaminaattiset
## hyllyn päädyt ylhäältä viistottuina, kattovalaisimet pitkin autoa) ja A mobile library in Orimattila 1992 (ovi ja ikkunat).
## Auton pituus on x-suunnassa: ohjaamo -X, takaikkuna +X, hyllykylki -Z ja ovikylki +Z (kameran takana). Lattia y = 0, katto 2,09.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const PINTA := preload("res://shaders/kirjastoauto_pinta.gdshader")

const X0 := -1.75  # ohjaamon väliseinä
const X1 := 2.175  # takaseinän sisäpinta
const Z0 := -0.235  # hyllykyljen sisäpinta
const ZN := -0.62  # kirjastonhoitajan syvennyksen takaseinä
const NX := -0.3  # syvennyksen reuna (hyllyn vasen puoli)
const Z1 := 2.15  # ovikyljen sisäpinta
const H := 2.09
const IKK := Vector2(1.935, 2.06)  # yläikkunoiden korkeus

const KOIVU := Color(0.72, 0.55, 0.35)
const KOIVU_T := Color(0.56, 0.4, 0.24)
const RUSKEA := Color(0.27, 0.17, 0.1)
const ALU := Color(0.68, 0.69, 0.7)
const MUSTA := Color(0.09, 0.09, 0.1)
const VINYYLI := Color(0.36, 0.2, 0.16)
## Kirjojen ja lehtien kannet: 70–90-luvun kangasselkien ja paperikansien sävyjä.
const KANNET := [Color(0.5, 0.13, 0.11), Color(0.13, 0.22, 0.42), Color(0.16, 0.32, 0.22), Color(0.36, 0.23, 0.13), Color(0.72, 0.64, 0.48), Color(0.44, 0.45, 0.47),
	Color(0.7, 0.5, 0.14), Color(0.11, 0.11, 0.13), Color(0.62, 0.3, 0.14), Color(0.25, 0.4, 0.52), Color(0.8, 0.77, 0.68), Color(0.34, 0.14, 0.22)]


static func pinta(laji: int, v1: Color, v2: Color, karheus := 0.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("v1", v1)
	m.set_shader_parameter("v2", v2)
	m.set_shader_parameter("karheus", karheus)
	return m


static func pala(e: S.Era, x: Vector2, y: Vector2, z: Vector2, c := Color.WHITE) -> void:
	e.laatikko(Vector3(x.y - x.x, y.y - y.x, z.y - z.x), Vector3(x.x + x.y, y.x + y.y, z.x + z.y) / 2.0, c)


static func putki(e: S.Era, a: Vector3, b: Vector3, r: float, c: Color, sivut := 10) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	e.b.add(B.cyl(r, r, a.distance_to(b), sivut), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)


## Puulevy rajoista (syyt pisimmän sivun suuntaan).
static func _levy(p: Node3D, x: Vector2, y: Vector2, z: Vector2, c: Color, karheus := 0.45) -> MeshInstance3D:
	return S.puu(p, Vector3(x.y - x.x, y.y - y.x, z.y - z.x), Vector3(x.x + x.y, y.x + y.y, z.x + z.y) / 2.0, c, Vector3.ZERO, karheus)


## Koko auto. hylly = [vasen x, oikea x, rivien yläpinnat], tiski = tiskin keskikohta x.
static func rakenna(p: Node3D, hylly: Array, tiski: float) -> void:
	_kuori(p)
	_katto(p)
	_hylly(p, hylly[0], hylly[1], hylly[2])
	_paaty(p, hylly[1])
	_syvennys(p)
	_tiski(p, tiski)
	_ovikylki(p)
	_ohjaamo(p)


# --- Kuori ----------------------------------------------------------------------------------------------------------

static func _kuori(p: Node3D) -> void:
	var seina := pinta(0, Color(0.74, 0.72, 0.66), Color(0.47, 0.45, 0.41), 0.55)
	var ala := pinta(0, Color(0.42, 0.44, 0.47), Color(0.3, 0.29, 0.28), 0.9)  # alaosan harmaa huopapinta
	# Lattia: urakumimatto; oven kohdalla porraskuoppa.
	var e := S.Era.new()
	pala(e, Vector2(X0 - 1.6, X1), Vector2(-0.05, 0), Vector2(ZN, 1.72))
	pala(e, Vector2(X0 - 1.6, -1.42), Vector2(-0.05, 0), Vector2(1.72, Z1))
	pala(e, Vector2(-0.58, X1), Vector2(-0.05, 0), Vector2(1.72, Z1))
	pala(e, Vector2(-1.42, -0.58), Vector2(-0.33, -0.28), Vector2(1.7, Z1 + 0.1))
	e.valmis(p, "Matto", pinta(1, Color(0.27, 0.28, 0.3), Color(0.13, 0.135, 0.15), 0.85))
	# Hyllykylki: seinä ikkunanauhan ala- ja yläpuolella sekä ikkunoiden väleissä; syvennys kirjastonhoitajan takana.
	e = S.Era.new()
	var t := 0.06
	var zs := Vector2(Z0 - t, Z0)
	pala(e, Vector2(NX, X1), Vector2(0.62, IKK.x), zs)
	pala(e, Vector2(NX, X1), Vector2(IKK.y, H), zs)
	for v: Vector2 in [Vector2(NX, -0.07), Vector2(1.03, 1.17), Vector2(2.14, X1)]:
		pala(e, v, IKK, zs)
	pala(e, Vector2(NX - 0.045, NX), Vector2(0.62, H), Vector2(ZN, Z0))
	var zn := Vector2(ZN - t, ZN)
	pala(e, Vector2(X0, NX), Vector2(0.62, IKK.x), zn)
	pala(e, Vector2(X0, NX), Vector2(IKK.y, H), zn)
	for v: Vector2 in [Vector2(X0, -1.66), Vector2(-0.42, NX)]:
		pala(e, v, IKK, zn)
	# Väliseinä ohjaamoon (oviaukko z 0,6..1,4) ja takaseinä ikkuna-aukkoineen.
	var xs := Vector2(X0 - t, X0)
	pala(e, xs, Vector2(0.62, H), Vector2(ZN, 0.6))
	pala(e, xs, Vector2(0.62, H), Vector2(1.4, Z1))
	pala(e, xs, Vector2(1.96, H), Vector2(0.6, 1.4))
	var xt := Vector2(X1, X1 + t)
	pala(e, xt, Vector2(0.62, 1.08), Vector2(Z0, Z1))
	pala(e, xt, Vector2(1.72, H), Vector2(Z0, Z1))
	pala(e, xt, Vector2(1.08, 1.72), Vector2(Z0, 0.4))
	pala(e, xt, Vector2(1.08, 1.72), Vector2(1.6, Z1))
	# Ovikylki: oviaukko x -1,4..-0,6.
	var zt := Vector2(Z1, Z1 + t)
	pala(e, Vector2(X0, -1.4), Vector2(0.62, H), zt)
	pala(e, Vector2(-0.6, X1), Vector2(0.62, H), zt)
	pala(e, Vector2(-1.4, -0.6), Vector2(2.0, H), zt)
	e.valmis(p, "Seinapaneelit", seina)
	e = S.Era.new()
	pala(e, Vector2(NX, X1), Vector2(0, 0.62), zs)
	pala(e, Vector2(NX - 0.045, NX), Vector2(0, 0.62), Vector2(ZN, Z0))
	pala(e, Vector2(X0, NX), Vector2(0, 0.62), zn)
	pala(e, xs, Vector2(0, 0.62), Vector2(ZN, 0.6))
	pala(e, xs, Vector2(0, 0.62), Vector2(1.4, Z1))
	pala(e, xt, Vector2(0, 0.62), Vector2(Z0, Z1))
	pala(e, Vector2(X0, -1.4), Vector2(0, 0.62), zt)
	pala(e, Vector2(-0.6, X1), Vector2(0, 0.62), zt)
	e.valmis(p, "Alapaneelit", ala)
	# Alumiinilistat: paneelirajat, pystysaumat, ikkunapuitteet, porraskuopan reuna.
	e = S.Era.new()
	var l := 0.007
	pala(e, Vector2(NX, X1), Vector2(0.605, 0.635), Vector2(Z0, Z0 + l), ALU)
	pala(e, Vector2(X0, NX - 0.045), Vector2(0.605, 0.635), Vector2(ZN, ZN + l), ALU)
	pala(e, Vector2(X0, X0 + l), Vector2(0.605, 0.635), Vector2(ZN, 0.6), ALU)
	pala(e, Vector2(X1 - l, X1), Vector2(0.605, 0.635), Vector2(Z0, Z1), ALU)
	pala(e, Vector2(1.708, 1.732), Vector2(0, IKK.x - 0.02), Vector2(Z0, Z0 + l), ALU)
	pala(e, Vector2(NX - 0.05, NX + 0.012), Vector2(0, H), Vector2(Z0, Z0 + 0.012), ALU)
	for v: Vector2 in [Vector2(-0.07, 1.03), Vector2(1.17, 2.14)]:
		_kehys_z(e, v, IKK, Z0, 0.012)
	_kehys_z(e, Vector2(-1.66, -0.42), IKK, ZN, 0.012)
	for y: Vector2 in [Vector2(1.06, 1.09), Vector2(1.71, 1.74)]:
		pala(e, Vector2(X1 - 0.015, X1 + 0.02), y, Vector2(0.38, 1.62), MUSTA)
	for z: Vector2 in [Vector2(0.37, 0.4), Vector2(1.6, 1.63)]:
		pala(e, Vector2(X1 - 0.015, X1 + 0.02), Vector2(1.06, 1.74), z, MUSTA)
	for z: float in [0.59, 1.41]:
		pala(e, Vector2(X0 - 0.07, X0 + 0.01), Vector2(0, 1.97), Vector2(z - 0.015, z + 0.015), ALU)
	pala(e, Vector2(X0 - 0.07, X0 + 0.01), Vector2(1.95, 1.98), Vector2(0.59, 1.41), ALU)
	pala(e, Vector2(-1.42, -0.58), Vector2(-0.005, 0.008), Vector2(1.7, 1.74), Color(0.9, 0.72, 0.12))
	pala(e, Vector2(-1.42, -0.58), Vector2(-0.28, -0.272), Vector2(2.06, 2.1), Color(0.9, 0.72, 0.12))
	pala(e, Vector2(-1.42, -0.58), Vector2(-0.28, -0.05), Vector2(1.7, 1.71), Color(0.2, 0.2, 0.22))
	e.valmis(p, "Listat")
	# Maisema ikkunoiden takana: pihatien kuusikko ja taivas.
	e = S.Era.new()
	pala(e, Vector2(NX, X1), Vector2(1.9, 2.1), Vector2(Z0 - t - 0.02, Z0 - t - 0.01))
	pala(e, Vector2(X0, NX), Vector2(1.9, 2.1), Vector2(ZN - t - 0.02, ZN - t - 0.01))
	e.valmis(p, "Maisema_yla", _maisema(1.86, 0.17))
	e = S.Era.new()
	pala(e, Vector2(X1 + t + 0.25, X1 + t + 0.26), Vector2(0.5, 2.4), Vector2(-0.4, 2.4))
	pala(e, Vector2(-2.2, 0.2), Vector2(-0.4, 2.4), Vector2(Z1 + 0.5, Z1 + 0.51))
	e.valmis(p, "Maisema", _maisema(1.22, 0.55))
	var lasi := K.lasi(Color(0.75, 0.85, 0.88), 0.12)
	S.laatikko(p, Vector3(0.005, 0.64, 1.2), Vector3(X1 + 0.03, 1.4, 1.0), lasi)


static func _maisema(raja: float, puut: float) -> ShaderMaterial:
	var m := pinta(3, Color(0.82, 0.89, 0.94), Color(0.42, 0.62, 0.84), 1.0)
	m.set_shader_parameter("raja", raja)
	m.set_shader_parameter("puut", puut)
	return m


## Ikkunan tai aukon musta tiiviste ja alumiinikehys seinän pinnassa z (huone +Z-puolella).
static func _kehys_z(e: S.Era, x: Vector2, y: Vector2, z: float, ulos: float) -> void:
	for q: Array in [[0.016, ulos, ALU], [0.007, ulos + 0.004, MUSTA]]:
		var w: float = q[0]
		var zz := Vector2(z - 0.05, z + float(q[1]))
		pala(e, Vector2(x.x - w, x.y + w), Vector2(y.x - w, y.x), zz, q[2])
		pala(e, Vector2(x.x - w, x.y + w), Vector2(y.y, y.y + w), zz, q[2])
		pala(e, Vector2(x.x - w, x.x), y, zz, q[2])
		pala(e, Vector2(x.y, x.y + w), y, zz, q[2])


## Reikäpaneelikatto, kattoluukku keskellä käytävää ja valaisinkotelot molemmin puolin.
static func _katto(p: Node3D) -> void:
	var a := Vector2(0.05, 0.85)
	var b := Vector2(0.62, 1.22)
	var y := Vector2(H, H + 0.05)
	var e := S.Era.new()
	pala(e, Vector2(X0 - 1.6, a.x), y, Vector2(ZN, Z1))
	pala(e, Vector2(a.y, X1), y, Vector2(ZN, Z1))
	pala(e, a, y, Vector2(ZN, b.x))
	pala(e, a, y, Vector2(b.y, Z1))
	e.valmis(p, "Kattopaneelit", pinta(2, Color(0.75, 0.74, 0.7), Color(0.5, 0.5, 0.5), 0.8))
	e = S.Era.new()
	for x: float in [-1.0, -0.2, 1.1, 1.75]:
		pala(e, Vector2(x - 0.012, x + 0.012), Vector2(H - 0.006, H), Vector2(ZN, Z1), ALU)
	# Luukku: musta kehys, kuilu, kahva, varoitustarra ja taivas kuvun läpi.
	for k in 2:
		var u := 0.05 - k * 0.025
		var yy := Vector2(H - 0.02 - k * 0.014, H + (0.1 if k == 0 else -0.018))
		pala(e, Vector2(a.x - u, a.y + u), yy, Vector2(b.x - u, b.x + 0.012), MUSTA)
		pala(e, Vector2(a.x - u, a.y + u), yy, Vector2(b.y - 0.012, b.y + u), MUSTA)
		pala(e, Vector2(a.x - u, a.x + 0.012), yy, Vector2(b.x, b.y), MUSTA)
		pala(e, Vector2(a.y - 0.012, a.y + u), yy, Vector2(b.x, b.y), MUSTA)
	putki(e, Vector3(0.3, H - 0.01, b.x + 0.08), Vector3(0.6, H - 0.01, b.x + 0.08), 0.01, ALU)
	for x: float in [0.3, 0.6]:
		putki(e, Vector3(x, H - 0.01, b.x + 0.08), Vector3(x, H + 0.05, b.x + 0.01), 0.008, ALU)
	pala(e, Vector2(0.4, 0.5), Vector2(H - 0.036, H - 0.033), Vector2(b.y + 0.002, b.y + 0.03), Color(0.8, 0.12, 0.1))
	# Valaisinkotelot ja ilmanvaihdon säleiköt.
	for z: float in [0.36, 1.66]:
		pala(e, Vector2(X0 + 0.1, X1 - 0.1), Vector2(H - 0.035, H), Vector2(z - 0.09, z + 0.09), Color(0.86, 0.86, 0.83))
		for x: float in [X0 + 0.1, -0.45, 0.88, X1 - 0.1]:
			pala(e, Vector2(x - 0.02, x + 0.02), Vector2(H - 0.052, H), Vector2(z - 0.095, z + 0.095), ALU)
	for k in 8:
		pala(e, Vector2(1.25, 1.55), Vector2(H - 0.012, H - 0.004), Vector2(0.86 + k * 0.024, 0.87 + k * 0.024), MUSTA)
	e.valmis(p, "Kattolistat")
	e = S.Era.new()
	for z: float in [0.36, 1.66]:
		for v: Vector2 in [Vector2(X0 + 0.14, -0.49), Vector2(-0.41, 0.84), Vector2(0.92, X1 - 0.14)]:
			pala(e, v, Vector2(H - 0.048, H - 0.034), Vector2(z - 0.07, z + 0.07))
	e.valmis(p, "Valokannet", K.hehku(Color(1.0, 0.96, 0.86), 0.9))
	e = S.Era.new()
	pala(e, a, Vector2(H + 0.1, H + 0.11), b)
	var kupu := StandardMaterial3D.new()
	kupu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	kupu.albedo_color = Color(0.72, 0.83, 0.93)
	e.valmis(p, "Luukun_kupu", kupu)


# --- Hylly ----------------------------------------------------------------------------------------------------------

## Hylly kirjojen mittoihin: viistotut päädyt, takalevy, levyt reunalistoineen, alakaappi liukuovineen. y = levyjen yläpinnat.
static func _hylly(p: Node3D, x0: float, x1: float, y: Array) -> void:
	var sivu := Muoto.pyorista([Vector2(-0.212, 0.0), Vector2(0.052, 0.0), Vector2(0.052, 0.9), [Vector2(0.044, 1.88), 0.05], Vector2(-0.02, 1.92), Vector2(-0.212, 1.92)], 0.004, 3)
	for x: float in [x0, x1]:
		var m := Muoto.new()
		m.levy(sivu, 0.015, 0.003, K.puu(KOIVU_T, 1, 0.45), x, 2)
		m.solmu(p, "Hyllyn_paaty")
	var a := x0 + 0.015
	var b := x1 - 0.015
	_levy(p, Vector2(a, b), Vector2(0.48, 1.9), Vector2(-0.212, -0.192), KOIVU_T.darkened(0.12))
	_levy(p, Vector2(a, b), Vector2(1.88, 1.92), Vector2(-0.192, 0.036), KOIVU)
	var e := S.Era.new()
	for r: float in y:
		_levy(p, Vector2(a, b), Vector2(r - 0.05, r), Vector2(-0.192, 0.034), KOIVU)
		pala(e, Vector2(a, b), Vector2(r - 0.05, r - 0.001), Vector2(0.034, 0.038), KOIVU_T.darkened(0.25))  # reunanauha
		for x: float in [a + 0.004, b - 0.004]:  # kannakkeet
			pala(e, Vector2(x - 0.004, x + 0.004), Vector2(r - 0.062, r - 0.05), Vector2(-0.1, -0.02), KOIVU_T.darkened(0.4))
	pala(e, Vector2(a, b), Vector2(1.88, 1.92), Vector2(0.036, 0.04), KOIVU_T.darkened(0.25))
	# Alakaappi: musta sokkeli, kolme laminaattiovea sormiurineen, lämmityksen säleikkö.
	pala(e, Vector2(a, b), Vector2(0.0, 0.07), Vector2(-0.2, 0.0), MUSTA)
	pala(e, Vector2(a, b), Vector2(0.07, 0.6), Vector2(-0.2, 0.012), Color(0.2, 0.15, 0.1))
	var n := 3
	var w := (b - a) / n
	for k in n:
		var v := Vector2(a + k * w + 0.004, a + (k + 1) * w - 0.004)
		_levy(p, v, Vector2(0.2, 0.595), Vector2(0.012, 0.028), KOIVU.darkened(0.05))
		pala(e, Vector2((v.x + v.y) / 2.0 - 0.07, (v.x + v.y) / 2.0 + 0.07), Vector2(0.52, 0.55), Vector2(0.0285, 0.032), ALU)
		pala(e, Vector2((v.x + v.y) / 2.0 - 0.06, (v.x + v.y) / 2.0 + 0.06), Vector2(0.527, 0.543), Vector2(0.032, 0.0335), MUSTA)
	pala(e, Vector2(a, b), Vector2(0.08, 0.19), Vector2(0.012, 0.022), Color(0.5, 0.5, 0.5))
	for k in 5:
		pala(e, Vector2(a + 0.04, b - 0.04), Vector2(0.092 + k * 0.019, 0.1 + k * 0.019), Vector2(0.022, 0.0235), MUSTA)
	e.valmis(p, "Hyllyn_osat")


## Hyllyn oikea puoli ja takaseinä: esiteteline julisteen alla, kupera peili, vinyylipenkki, lehtiteline ja sammutin.
static func _paaty(p: Node3D, x: float) -> void:
	S.aseta(p, S.esiteteline(2, 3, 280), Vector3(x + 0.27, 0.98, Z0), Vector3(0, 0, 1))
	var e := S.Era.new()
	# Kupera valvontapeili kulmassa varren päässä.
	var kp := Vector3(1.88, 1.72, -0.06)
	putki(e, Vector3(1.88, 1.78, Z0), kp + Vector3(0, 0.02, -0.03), 0.008, MUSTA)
	e.valmis(p, "Peilin_varsi")
	var pe := Node3D.new()
	pe.name = "Peili"
	S.aseta(p, pe, kp, Vector3(-0.45, 0, 1))
	pe.rotation.x = 0.2
	var m := Muoto.new()
	m.sorvi(Vector3(0, 0, -0.012), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.125, 0), Vector2(0.133, 0.008), Vector2(0.133, 0.02), Vector2(0.122, 0.022)], K.emali(MUSTA), 28)
	m.sorvi(Vector3(0, 0, 0.0), Vector3(0, 0, 1), [Vector2(0.122, 0.006), Vector2(0.1, 0.02), Vector2(0.07, 0.031), Vector2(0.035, 0.037), Vector2(0, 0.039)], pinta(4, Color(0.74, 0.72, 0.66), Color(0.2, 0.2, 0.22), 0.1), 28)
	m.solmu(pe)
	# Vinyylipenkki takaseinällä: pehmuste ja laatikko.
	e = S.Era.new()
	pala(e, Vector2(1.78, X1), Vector2(0.05, 0.36), Vector2(0.45, 1.6), Color(0.34, 0.35, 0.37))
	pala(e, Vector2(1.8, X1), Vector2(0.0, 0.05), Vector2(0.47, 1.58), MUSTA)
	pala(e, Vector2(1.772, 1.78), Vector2(0.12, 0.3), Vector2(0.6, 0.98), Color(0.42, 0.43, 0.45))
	pala(e, Vector2(1.772, 1.78), Vector2(0.12, 0.3), Vector2(1.07, 1.45), Color(0.42, 0.43, 0.45))
	# Lehtiteline ikkunan alla: vinot hyllyt ja lehdet.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for r in 2:
		var y := 0.66 + r * 0.2
		pala(e, Vector2(X1 - 0.09, X1), Vector2(y - 0.012, y), Vector2(0.42, 1.62), KOIVU_T)
		pala(e, Vector2(X1 - 0.095, X1 - 0.088), Vector2(y, y + 0.035), Vector2(0.42, 1.62), KOIVU_T.darkened(0.2))
		for k in 7:
			var c: Color = (KANNET[(k * 5 + r * 3) % KANNET.size()] as Color).lightened(rng.randf_range(0.05, 0.2))
			var z := 0.52 + k * 0.165
			e.laatikko(Vector3(0.004, 0.19, 0.142), Vector3(X1 - 0.05, y + 0.093, z), c, Vector3(0, 0, -14))
			e.laatikko(Vector3(0.002, 0.03, 0.12), Vector3(X1 - 0.036, y + 0.163, z), Color(0.97, 0.96, 0.92), Vector3(0, 0, -14))
			e.laatikko(Vector3(0.002, 0.07, 0.1), Vector3(X1 - 0.058, y + 0.082, z), c.lightened(0.45), Vector3(0, 0, -14))
	e.valmis(p, "Takapenkki")
	var ty := S.osa(p, S.pehmuste(Vector3(0.4, 0.09, 1.16), 0.03, 0.01), Vector3(1.972, 0.405, 1.025), _vinyyli())
	ty.name = "Penkkityyny"
	S.aseta(p, S.sammutin(), Vector3(X1, 0.35, 1.9), Vector3(-1, 0, 0))


static func _vinyyli() -> StandardMaterial3D:
	return K.emali(VINYYLI)


# --- Tiski ja syvennys -----------------------------------------------------------------------------------------------

## Kirjastonhoitajan syvennys tiskin takana: yläkaappi (laina-aikakyltti sen ovessa, etupinta z -0,476), taulu ja takki koukussa.
static func _syvennys(p: Node3D) -> void:
	var zk := -0.476
	var x := Vector2(X0 + 0.02, NX - 0.05)
	_levy(p, x, Vector2(1.585, 1.605), Vector2(ZN, zk), KOIVU_T)
	_levy(p, x, Vector2(1.89, 1.91), Vector2(ZN, zk), KOIVU_T)
	var e := S.Era.new()
	pala(e, x, Vector2(1.605, 1.89), Vector2(ZN, zk - 0.02), Color(0.24, 0.17, 0.11))
	var n := 3
	var w := (x.y - x.x) / n
	for k in n:
		var v := Vector2(x.x + k * w + 0.003, x.x + (k + 1) * w - 0.003)
		_levy(p, v, Vector2(1.609, 1.886), Vector2(zk - 0.018, zk), KOIVU)
		putki(e, Vector3(v.y - 0.05, 1.635, zk + 0.012), Vector3(v.y - 0.12, 1.635, zk + 0.012), 0.005, ALU)
		for hx: float in [0.05, 0.12]:
			putki(e, Vector3(v.y - hx, 1.635, zk - 0.002), Vector3(v.y - hx, 1.635, zk + 0.012), 0.004, ALU)
	# Naulakkolista ja kirjastonhoitajan villatakki oven puolella, johtokouru ja katkaisin.
	_levy(p, Vector2(-1.72, -1.42), Vector2(1.44, 1.5), Vector2(ZN, ZN + 0.018), KOIVU_T)
	for k in 3:
		putki(e, Vector3(-1.66 + k * 0.09, 1.465, ZN + 0.018), Vector3(-1.66 + k * 0.09, 1.485, ZN + 0.055), 0.005, ALU)
	pala(e, Vector2(-0.52, -0.49), Vector2(0.0, 1.58), Vector2(ZN, ZN + 0.018), Color(0.85, 0.84, 0.79))
	pala(e, Vector2(-0.545, -0.465), Vector2(1.18, 1.26), Vector2(ZN, ZN + 0.024), Color(0.93, 0.92, 0.88))
	pala(e, Vector2(-0.525, -0.485), Vector2(1.195, 1.245), Vector2(ZN + 0.024, ZN + 0.031), Color(0.97, 0.96, 0.93))
	e.valmis(p, "Syvennyksen_osat")
	S.aseta(p, S.ilmoitustaulu(Vector2(0.5, 0.36), 6, "REITTI 3"), Vector3(-1.16, 1.24, ZN), Vector3(0, 0, 1))
	var villa := StandardMaterial3D.new()
	villa.albedo_color = Color(0.24, 0.33, 0.36)
	villa.roughness = 1.0
	var tk := Muoto.new()
	tk.loft([Muoto.soikio(Vector3(-1.57, 1.45, ZN + 0.04), Vector3(0.05, 0, 0), Vector3(0, 0, 0.02), 16, 2.5),
		Muoto.soikio(Vector3(-1.57, 1.38, ZN + 0.055), Vector3(0.13, 0, 0), Vector3(0, 0, 0.045), 16, 2.5),
		Muoto.soikio(Vector3(-1.575, 1.1, ZN + 0.06), Vector3(0.145, 0, 0), Vector3(0, 0, 0.055), 16, 2.5),
		Muoto.soikio(Vector3(-1.57, 0.82, ZN + 0.06), Vector3(0.155, 0, 0), Vector3(0, 0, 0.05), 16, 2.5)], villa)
	tk.solmu(p, "Villatakki")


## Lainaustiski: etupaneeli esitelokeroineen, avoin jalkatila kirjastonhoitajan puolella, kansi reunalistoineen ja tavarat reunoilla.
static func _tiski(p: Node3D, x: float) -> void:
	var a := x - 0.45
	var b := x + 0.45
	_levy(p, Vector2(a, b), Vector2(0.08, 0.76), Vector2(0.41, 0.43), KOIVU.darkened(0.04))
	for s: Vector2 in [Vector2(a, a + 0.022), Vector2(b - 0.022, b)]:
		_levy(p, s, Vector2(0.0, 0.76), Vector2(0.12, 0.41), KOIVU_T)
	_levy(p, Vector2(a + 0.022, b - 0.022), Vector2(0.44, 0.46), Vector2(0.2, 0.41), KOIVU_T)
	_levy(p, Vector2(x - 0.48, x + 0.48), Vector2(0.762, 0.8), Vector2(-0.1, 0.455), KOIVU, 0.35)
	var e := S.Era.new()
	pala(e, Vector2(a + 0.022, b - 0.022), Vector2(0, 0.08), Vector2(0.37, 0.39), MUSTA)
	# Kannen tummat reunalistat ja etupaneelin kehys.
	pala(e, Vector2(x - 0.485, x + 0.485), Vector2(0.758, 0.796), Vector2(0.455, 0.461), RUSKEA)
	for s: float in [-1.0, 1.0]:
		pala(e, Vector2(x + s * 0.4825 - 0.0025, x + s * 0.4825 + 0.0025), Vector2(0.758, 0.796), Vector2(-0.1, 0.455), RUSKEA)
		pala(e, Vector2(x + s * 0.436 - 0.014, x + s * 0.436 + 0.014), Vector2(0.08, 0.75), Vector2(0.43, 0.436), KOIVU_T)
	pala(e, Vector2(a, b), Vector2(0.08, 0.12), Vector2(0.43, 0.436), KOIVU_T)
	pala(e, Vector2(a, b), Vector2(0.71, 0.75), Vector2(0.43, 0.436), KOIVU_T)
	# Välihyllyllä palautettuja kirjoja ja lomakepinkka.
	var varit := [Color(0.55, 0.14, 0.12), Color(0.14, 0.26, 0.5), Color(0.18, 0.36, 0.2), Color(0.7, 0.56, 0.2), Color(0.3, 0.2, 0.12)]
	for k in 9:
		pala(e, Vector2(a + 0.06 + k * 0.034, a + 0.09 + k * 0.034), Vector2(0.46, 0.64 + 0.02 * (k % 3)), Vector2(0.24, 0.38), varit[k % 5])
	pala(e, Vector2(x + 0.1, x + 0.31), Vector2(0.46, 0.5), Vector2(0.23, 0.38), Color(0.93, 0.92, 0.87))
	# Korttilaatikko: puulaatikko etulappuineen, lainauskortit ja värilliset välilehdet.
	var kx := x - 0.28
	for s: Array in [[Vector2(kx - 0.12, kx + 0.12), Vector2(0.112, 0.12), 0.07], [Vector2(kx - 0.12, kx + 0.12), Vector2(-0.02, -0.012), 0.1],
			[Vector2(kx - 0.12, kx - 0.112), Vector2(-0.012, 0.112), 0.085], [Vector2(kx + 0.112, kx + 0.12), Vector2(-0.012, 0.112), 0.085]]:
		_levy(p, s[0], Vector2(0.808, 0.808 + float(s[2])), s[1], KOIVU_T)
	_levy(p, Vector2(kx - 0.12, kx + 0.12), Vector2(0.8, 0.808), Vector2(-0.02, 0.12), KOIVU_T)
	pala(e, Vector2(kx - 0.035, kx + 0.035), Vector2(0.835, 0.86), Vector2(0.12, 0.123), Color(0.95, 0.94, 0.88))
	for k in 24:
		var vali := k % 6 == 2
		var kork := 0.095 if vali else 0.082 + 0.003 * ((k * 7) % 3)
		e.laatikko(Vector3(0.2, kork, 0.0022), Vector3(kx, 0.808 + kork / 2.0, -0.006 + k * 0.0047), [Color(0.35, 0.55, 0.75), Color(0.85, 0.5, 0.3), Color(0.5, 0.7, 0.45), Color(0.85, 0.75, 0.35)][k / 6] if vali
			else Color(0.95, 0.94, 0.88), Vector3(-7, 0, 0))
	# Leimasintyyny peltirasiassa ja kynäkuppi. Palautuspaikka (peli) jää tyhjäksi.
	var ty := Vector3(x + 0.01, 0.8, 0.03)
	e.laatikko(Vector3(0.125, 0.014, 0.085), ty + Vector3(0, 0.007, 0), Color(0.24, 0.27, 0.34))
	e.laatikko(Vector3(0.105, 0.009, 0.065), ty + Vector3(0, 0.0155, 0), Color(0.2, 0.1, 0.34))
	# Kansi auki pöydällä kirjastonhoitajan puolella: pystyssä se olisi leimaavan käden tiellä.
	e.laatikko(Vector3(0.125, 0.004, 0.082), ty + Vector3(0, 0.002, -0.085), Color(0.24, 0.27, 0.34))
	e.laatikko(Vector3(0.125, 0.01, 0.004), ty + Vector3(0, 0.005, -0.124), Color(0.24, 0.27, 0.34))
	# Eräpäivälaput pinossa tyynyn vieressä: otsikkoviiva ja aiemmat leimat (peli leimaa ylimmän, leimasin seisoo pinon päällä).
	var lappu := Vector3(x - 0.105, 0.8, 0.06)
	e.laatikko(Vector3(0.075, 0.005, 0.12), lappu + Vector3(0, 0.0025, 0), Color(0.96, 0.95, 0.9))
	e.laatikko(Vector3(0.06, 0.0006, 0.005), lappu + Vector3(0, 0.0052, 0.05), Color(0.12, 0.33, 0.62))
	for k in 2:
		e.laatikko(Vector3(0.026, 0.0006, 0.005), lappu + Vector3(-0.014 + k * 0.03, 0.0052, 0.038), Color(0.3, 0.16, 0.5))
	var ku := Vector3(x - 0.41, 0.8, 0.3)
	e.lierio(0.036, 0.032, 0.09, ku + Vector3(0, 0.045, 0), Color(0.62, 0.2, 0.14), Vector3.ZERO, 18)
	e.lierio(0.031, 0.031, 0.002, ku + Vector3(0, 0.0905, 0), Color(0.1, 0.08, 0.07), Vector3.ZERO, 18)
	for k in 4:
		var q := k * TAU / 4.0 + 0.4
		putki(e, ku + Vector3(0.008 * cos(q), 0.06, 0.008 * sin(q)), ku + Vector3(0.034 * cos(q), 0.165 + 0.01 * k, 0.034 * sin(q)), 0.004, [Color(0.1, 0.2, 0.6), Color(0.85, 0.65, 0.15), Color(0.75, 0.12, 0.1), Color(0.12, 0.12, 0.13)][k], 6)
	e.valmis(p, "Tiskin_osat")
	S.aseta(p, S.esiteteline(1, 5, 221), Vector3(x, 0.32, 0.43), Vector3(0, 0, 1))


## Leimasin origoon (peli liikuttaa solmua): metallinen päiväysleimasin ja sorvattu puukahva, korkeus 0,13 m.
static func leimasin(p: Node3D) -> void:
	var m := Muoto.new()
	var ter := K.emali(Color(0.3, 0.31, 0.34))
	m.levy(Muoto.pyorista([Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.016, 0.03), Vector2(0.008, 0.052), Vector2(-0.008, 0.052), Vector2(-0.016, 0.03)], 0.003), 0.024, 0.003, ter)
	m.sorvi(Vector3(0, 0.05, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.009, 0.012), Vector2(0.008, 0.028), Vector2(0.015, 0.045), Vector2(0.021, 0.06), Vector2(0.018, 0.074), Vector2(0.008, 0.081), Vector2(0, 0.082)],
		K.emali(Color(0.5, 0.26, 0.13)), 18)
	m.solmu(p)


# --- Ovikylki ja ohjaamo (kameran takana) ----------------------------------------------------------------------------

## Kameran takana: taitto-ovi porraskuoppineen, kaidetangot ja toinen kirjahylly.
static func _ovikylki(p: Node3D) -> void:
	var e := S.Era.new()
	for v: Vector2 in [Vector2(-1.395, -1.005), Vector2(-0.995, -0.605)]:
		for x: Vector2 in [Vector2(v.x, v.x + 0.05), Vector2(v.y - 0.05, v.y)]:
			pala(e, x, Vector2(-0.27, 1.99), Vector2(Z1 + 0.01, Z1 + 0.05), ALU)
		for y: Vector2 in [Vector2(-0.27, 0.1), Vector2(0.95, 1.03), Vector2(1.92, 1.99)]:
			pala(e, v, y, Vector2(Z1 + 0.01, Z1 + 0.05), ALU)
		pala(e, Vector2(v.x + 0.048, v.x + 0.056), Vector2(0.1, 1.92), Vector2(Z1 + 0.005, Z1 + 0.055), MUSTA)
	for x: float in [-1.46, -0.54]:
		putki(e, Vector3(x, 0.0, 1.76), Vector3(x, 1.0, 1.76), 0.016, Color(0.95, 0.72, 0.1), 12)
		putki(e, Vector3(x, 1.0, 1.76), Vector3(x, 1.0, Z1), 0.016, Color(0.95, 0.72, 0.1), 12)
	# Hylly: teräspäädyt, viisi vinoa tasoa ja kirjarivit.
	var a := -0.42
	var b := 1.7
	var zt := Z1 - 0.01
	for x: float in [a, 0.64, b]:
		pala(e, Vector2(x - 0.012, x + 0.012), Vector2(0.0, 1.9), Vector2(1.93, zt), Color(0.62, 0.63, 0.63))
	pala(e, Vector2(a, b), Vector2(0.0, 1.9), Vector2(zt - 0.008, zt), Color(0.56, 0.57, 0.57))
	pala(e, Vector2(a, b), Vector2(1.9, 1.93), Vector2(1.93, zt), Color(0.62, 0.63, 0.63))
	pala(e, Vector2(a, b), Vector2(0.0, 0.14), Vector2(1.95, zt), MUSTA)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for r in 5:
		var y := 0.15 + r * 0.345
		for lo: Vector2 in [Vector2(a + 0.012, 0.628), Vector2(0.652, b - 0.012)]:
			pala(e, lo, Vector2(y, y + 0.018), Vector2(1.935, zt), Color(0.68, 0.69, 0.69))
			pala(e, lo, Vector2(y - 0.012, y + 0.024), Vector2(1.929, 1.935), Color(0.74, 0.75, 0.75))
			pala(e, Vector2(lo.x + 0.05, lo.x + 0.26), Vector2(y - 0.009, y + 0.021), Vector2(1.9255, 1.929), Color(0.95, 0.94, 0.88))
			var x := lo.x + 0.01
			while x < lo.y - 0.12:
				var w := rng.randf_range(0.018, 0.042)
				var h := rng.randf_range(0.19, 0.27)
				var c: Color = (KANNET[rng.randi() % KANNET.size()] as Color).lightened(rng.randf_range(0.0, 0.12))
				var z := 1.95 + rng.randf_range(0.0, 0.012)
				pala(e, Vector2(x, x + w - 0.002), Vector2(y + 0.018, y + 0.018 + h), Vector2(z, z + 0.14), c)
				if w > 0.022:
					pala(e, Vector2(x + 0.004, x + w - 0.006), Vector2(y + 0.13, y + 0.02 + h * 0.8), Vector2(z - 0.0012, z), c.lightened(0.35) if c.get_luminance() < 0.3 else c.darkened(0.45))
				pala(e, Vector2(x + 0.002, x + w - 0.004), Vector2(y + 0.035, y + 0.06), Vector2(z - 0.0012, z), Color(0.96, 0.96, 0.93))
				x += w
	e.valmis(p, "Ovikyljen_osat")
	S.laatikko(p, Vector3(0.78, 1.9, 0.006), Vector3(-1.0, 0.9, Z1 + 0.035), K.lasi(Color(0.72, 0.82, 0.86), 0.14))


## Ohjaamo väliseinän oviaukon takana: kuljettajan istuin, ratti, kojelauta, tuulilasi ja lippa.
static func _ohjaamo(p: Node3D) -> void:
	var xe := X0 - 1.55
	var e := S.Era.new()
	var har := Color(0.36, 0.37, 0.4)
	# Kyljet ikkunan alla, etupaneeli, pilarit ja otsapinta.
	for z: float in [ZN - 0.03, Z1 + 0.03]:
		pala(e, Vector2(xe, X0), Vector2(0, 1.0), Vector2(z - 0.03, z + 0.03), har)
		pala(e, Vector2(xe, X0), Vector2(1.85, H), Vector2(z - 0.03, z + 0.03), har)
		pala(e, Vector2(xe - 0.03, xe + 0.05), Vector2(0, H), Vector2(z - 0.05, z + 0.05), MUSTA)
		pala(e, Vector2(X0 - 0.75, X0 - 0.69), Vector2(1.0, 1.85), Vector2(z - 0.03, z + 0.03), MUSTA)
	pala(e, Vector2(xe - 0.03, xe + 0.02), Vector2(0, 0.95), Vector2(ZN, Z1), har)
	pala(e, Vector2(xe - 0.03, xe + 0.02), Vector2(1.9, H), Vector2(ZN, Z1), har)
	pala(e, Vector2(xe + 0.02, xe + 0.42), Vector2(0.72, 0.97), Vector2(ZN, Z1), Color(0.17, 0.17, 0.19))
	pala(e, Vector2(xe + 0.3, xe + 0.46), Vector2(0.97, 1.08), Vector2(0.7, 1.3), Color(0.14, 0.14, 0.16))
	for k in 3:
		e.lierio(0.045, 0.045, 0.006, Vector3(xe + 0.462, 1.02, 0.84 + k * 0.16), Color(0.9, 0.9, 0.86), Vector3(0, 0, 90), 20)
	for z: float in [0.35, 1.35]:
		pala(e, Vector2(xe + 0.05, xe + 0.09), Vector2(1.62, 1.88), Vector2(z - 0.35, z + 0.35), Color(0.25, 0.26, 0.28))
	# Istuin: jalusta, vinyyliverhoiltu tyyny ja selkä.
	var q := Vector3(X0 - 0.45, 0, 1.0)
	pala(e, Vector2(q.x - 0.2, q.x + 0.2), Vector2(0, 0.38), Vector2(q.z - 0.18, q.z + 0.18), MUSTA)
	e.laatikko(Vector3(0.17, 0.02, 0.01), Vector3(q.x + 0.215, 0.9, q.z), ALU, Vector3(0, 90, 0))
	putki(e, Vector3(xe + 0.36, 0.6, q.z), Vector3(xe + 0.62, 0.97, q.z), 0.025, MUSTA)
	e.valmis(p, "Ohjaamo")
	S.osa(p, S.pehmuste(Vector3(0.48, 0.13, 0.5), 0.05, 0.02), Vector3(q.x, 0.44, q.z), _vinyyli())
	var selka := S.osa(p, S.pehmuste(Vector3(0.46, 0.13, 0.66), 0.05, 0.02), Vector3(q.x + 0.27, 0.84, q.z), _vinyyli())
	selka.basis = Basis(Vector3.BACK, -0.17) * Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))  # etupinta ajosuuntaan (-X)
	var m := Muoto.new()
	var pts := []
	var kesk := Vector3(xe + 0.64, 1.0, q.z)
	var ak := Vector3(0.45, 0.89, 0).normalized()
	var u := Vector3(0, 0, 1)
	var w := ak.cross(u)
	for k in 28:
		var a := k * TAU / 28.0
		pts.append(kesk + (u * cos(a) + w * sin(a)) * 0.23)
	m.putki(pts, 0.014, K.emali(MUSTA), 8, 1, true)
	for k in 3:
		var a := k * TAU / 3.0 + PI / 2.0
		m.tanko(kesk, kesk + (u * cos(a) + w * sin(a)) * 0.225, 0.01, K.emali(MUSTA), -1.0, 6)
	m.tanko(kesk - ak * 0.03, kesk + ak * 0.02, 0.045, K.emali(MUSTA), -1.0, 14)
	m.solmu(p, "Ratti")
	e = S.Era.new()
	pala(e, Vector2(xe - 0.62, xe - 0.6), Vector2(0.4, 2.4), Vector2(ZN - 1.2, Z1 + 1.2))
	pala(e, Vector2(xe - 0.6, X0 + 0.1), Vector2(0.4, 2.4), Vector2(ZN - 0.72, ZN - 0.7))
	pala(e, Vector2(xe - 0.6, X0 + 0.1), Vector2(0.4, 2.4), Vector2(Z1 + 0.7, Z1 + 0.72))
	e.valmis(p, "Maisema_ohjaamo", _maisema(1.2, 0.6))
	S.laatikko(p, Vector3(0.006, 0.95, Z1 - ZN), Vector3(xe, 1.425, (ZN + Z1) / 2.0), K.lasi(Color(0.75, 0.85, 0.88), 0.1))
