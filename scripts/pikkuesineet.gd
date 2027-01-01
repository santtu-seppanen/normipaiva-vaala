extends RefCounted
## Pieniä esineitä läheltä katsottaviksi (kökköjen mallien läpikäynti V-931…V-944): kahvimuki, heittokoho, lusikkauistin, spraypurkki,
## tervaspuu, turve, kalalaatikko, kännykkä, ruusu ja haarukka. Verkot tehdään kerran ja jaetaan. Kuvat: tools/testit/mallikuvat.tscn.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

static var _verkot := {}
static var _aineet := {}


## Himmeä tai kiiltävä maali ilman metallia.
static func _maali(c: Color, karheus := 0.35) -> StandardMaterial3D:
	return Varusteet.kiilto(c, 0.0, karheus)


static func _metalli(c := Color(0.74, 0.75, 0.77), karheus := 0.25) -> StandardMaterial3D:
	return Varusteet.kiilto(c, 0.9, karheus)


## Suorasyinen puu: syyt akselin suuntaan.
static func _puu(vari: Color, akseli := Vector3.RIGHT, siemen := 0.0, karheus := 0.75) -> ShaderMaterial:
	var avain := "puu%s/%s/%.1f/%.2f" % [vari.to_html(), akseli, siemen, karheus]
	var m: ShaderMaterial = Lukko.hae(_aineet, avain)
	if m == null:
		m = B.shader_mat("res://shaders/lauta.gdshader", {"vari": vari, "akseli": akseli, "karheus": karheus, "siemen": siemen})
		Lukko.aseta(_aineet, avain, m)
	return m


static func _osa(n: Node3D, nimi: String, tee: Callable) -> MeshInstance3D:
	var v: Mesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var mi := MeshInstance3D.new()
	mi.mesh = v
	n.add_child(mi)
	return mi


## Teksti lieriön pinnalla (akseli +Y): kirjaimet taipuvat säteelle r, keskikohta kulmassa (0 = +Z) ja korkeudella y.
static func kaariteksti(m: Muoto, t: String, kork: float, r: float, y: float, kulma: float, mat: Material, leveys := 1.0) -> void:
	var tm := TextMesh.new()
	tm.text = t
	tm.font = Kyltit.fontti("virallinen")
	tm.font_size = 48
	tm.pixel_size = 0.01  # TextMesh ei pienennä alle 0,0001:n, joten koko skaalataan pisteissä
	tm.depth = 0.0
	tm.curve_step = 3.0
	var o := m._pinta(mat)
	var mk := kork / 0.35
	for si in tm.get_surface_count():
		var ar := tm.surface_get_arrays(si)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		for i: int in ar[Mesh.ARRAY_INDEX]:
			var a := kulma + v[i].x * mk * leveys / r
			o[0].append(m.tf * Vector3(sin(a) * r, y + v[i].y * mk, cos(a) * r))
			o[1].append(m.tf.basis * Vector3(sin(a), 0, cos(a)))


## Teksti tasossa: keskikohta p, lukusuunta x ja ylös y (kork = versaalin korkeus).
static func tasoteksti(m: Muoto, t: String, kork: float, p: Vector3, mat: Material, x := Vector3.RIGHT, y := Vector3.UP) -> void:
	var o := m.tf
	m.tf = o * Transform3D(Basis(x, y, x.cross(y)), p)
	# Suora teksti = kaariteksti hyvin loivalla säteellä.
	var r := 600.0  # metrin levyinen teksti jää alle 0,3 mm kaarelle
	var o2 := m.tf
	m.tf = o2 * Transform3D(Basis(), Vector3(0, 0, -r))
	kaariteksti(m, t, kork, r, 0.0, 0.0, mat)
	m.tf = o


## Pyöristetty levy etupinnassa: keskikohta (x, y), koko, etupinnan z ja paksuus.
static func laatta(m: Muoto, x: float, y: float, koko: Vector2, z: float, paksuus: float, mat: Material, r := 0.006, viiste := 0.0015) -> void:
	var o := m.tf
	m.tf = o * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, y, z - paksuus / 2.0))
	var a := koko / 2.0
	m.levy(Muoto.pyorista([Vector2(-a.x, -a.y), Vector2(a.x, -a.y), Vector2(a.x, a.y), Vector2(-a.x, a.y)], r), paksuus / 2.0, viiste, mat)
	m.tf = o


# --- Kahvimuki (V-931) ---------------------------------------------------------------------------------------------

## Paksureunainen posliinimuki, jossa on kahvia: juuri pohjan keskellä, korkeus 0,09 ja kylki n. 0,0375 (Ote.hold). Korva +X.
static func kahvimuki(vari := Color(0.93, 0.92, 0.87), raita := Color(0.16, 0.30, 0.55)) -> Node3D:
	var n := Node3D.new()
	_osa(n, "muki%s" % vari.to_html(), func(m: Muoto) -> void:
		var lasi := _maali(vari, 0.16)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0025), Vector2(0.026, 0.0025), Vector2(0.0275, 0.0), Vector2(0.0300, 0.0), Vector2(0.0325, 0.0030), Vector2(0.0350, 0.0090), Vector2(0.0366, 0.022),
			Vector2(0.0374, 0.050), Vector2(0.0382, 0.084), Vector2(0.0388, 0.0890), Vector2(0.0380, 0.0905), Vector2(0.0362, 0.0902), Vector2(0.0352, 0.0880), Vector2(0.0346, 0.060)], lasi, 32)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0380, 0.0765), Vector2(0.03835, 0.0765), Vector2(0.03850, 0.0800), Vector2(0.0382, 0.0800)], _maali(raita, 0.2), 32)
		m.kansi(Muoto.soikio(Vector3(0, 0.0762, 0), Vector3(0.0352, 0, 0), Vector3(0, 0, 0.0352), 32), Vector3.UP, _maali(Color(0.20, 0.10, 0.045), 0.25))  # vaahdon reuna
		m.kansi(Muoto.soikio(Vector3(0, 0.0764, 0), Vector3(0.0336, 0, 0), Vector3(0, 0, 0.0336), 32), Vector3.UP, _maali(Color(0.045, 0.020, 0.010), 0.05))  # kahvi
		var korva := []
		var p := Muoto.kaari([Vector3(0.0355, 0.0730, 0), Vector3(0.0480, 0.0745, 0), Vector3(0.0605, 0.0660, 0), Vector3(0.0630, 0.0500, 0), Vector3(0.0560, 0.0330, 0), Vector3(0.0440, 0.0235, 0), Vector3(0.0350, 0.0205, 0)], 4)
		for i in p.size():
			var tan := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
			var t := absf(i / (p.size() - 1.0) * 2.0 - 1.0)
			korva.append(Muoto.soikio(p[i], Vector3(0, 0, lerpf(0.0062, 0.0085, pow(t, 4.0))), tan.cross(Vector3.BACK).normalized() * 0.0033, 12, 2.3))
		m.loft(korva, lasi))
	return n


# --- Rantaonki (V-934) ---------------------------------------------------------------------------------------------

## Iso heittokoho: punavalkoinen pallo, musta sauma vesirajassa ja keltainen antenni. Origo vesirajan tuntumassa; peliä varten iso.
static func heittokoho() -> Node3D:
	var n := Node3D.new()
	_osa(n, "heittokoho", func(m: Muoto) -> void:
		var r := 0.056
		var c := Vector3(0, 0.022, 0)
		var pun := _maali(Color(0.78, 0.045, 0.025), 0.18)
		var valk := _maali(Color(0.92, 0.91, 0.87), 0.2)
		var pallo := func(a0: float, a1: float, k: int) -> Array:
			var q := []
			for i in k + 1:
				var a := lerpf(a0, a1, float(i) / k)
				q.append(Vector2(cos(a) * r, sin(a) * r * 1.06))
			return q
		m.sorvi(c, Vector3.UP, pallo.call(0.03, 1.36, 12), pun, 32)
		m.sorvi(c, Vector3.UP, pallo.call(-1.40, -0.03, 12), valk, 32)
		m.sorvi(c, Vector3.UP, [Vector2(r, -0.0020), Vector2(r + 0.0012, -0.0012), Vector2(r + 0.0012, 0.0012), Vector2(r, 0.0020)], _maali(Color(0.03, 0.03, 0.035), 0.4), 32)
		# Antenni: musta holkki, keltainen putki ja oranssi pää.
		m.sorvi(c, Vector3.UP, [Vector2(0.0118, 0.0565), Vector2(0.0125, 0.060), Vector2(0.0095, 0.068), Vector2(0.0062, 0.070)], _maali(Color(0.04, 0.04, 0.045), 0.4), 20)
		m.tanko(c + Vector3(0, 0.064, 0), c + Vector3(0, 0.170, 0), 0.0058, _maali(Color(0.92, 0.74, 0.04), 0.3), 0.0052, 14)
		for y: float in [0.098, 0.122]:
			m.tanko(c + Vector3(0, y, 0), c + Vector3(0, y + 0.007, 0), 0.0060, _maali(Color(0.03, 0.03, 0.035), 0.4), -1.0, 14)
		m.sorvi(c, Vector3.UP, [Vector2(0.0064, 0.166), Vector2(0.0068, 0.186), Vector2(0.0050, 0.192), Vector2(0, 0.194)], _maali(Color(0.95, 0.22, 0.02), 0.25), 14)
		# Pohjassa silmukka ja leikari siimaa varten.
		m.sorvi(c, Vector3.DOWN, [Vector2(0.0108, 0.0572), Vector2(0.0095, 0.066), Vector2(0.0045, 0.069), Vector2(0, 0.069)], _maali(Color(0.04, 0.04, 0.045), 0.4), 18)
		var ren := []
		for i in 14:
			var a := TAU * i / 14.0
			ren.append(c + Vector3(cos(a) * 0.0068, -0.0745 + sin(a) * 0.0068, 0))
		m.putki(ren, 0.0011, _metalli(), 6, 1, true))
	return n


## Lusikkauistin: vasaroitu kupera lehti (Räsäsen tapaan), renkaat, punainen helmi ja kolmihaarakoukku. Siima -Z:aan, kupera puoli ylös.
static func lusikkauistin(kupari: bool) -> Node3D:
	var n := Node3D.new()
	_osa(n, "lusikka%d" % int(kupari), func(m: Muoto) -> void:
		var met := _metalli(Color(0.72, 0.36, 0.17) if kupari else Color(0.80, 0.81, 0.83), 0.2)
		var sisa := _metalli(Color(0.60, 0.29, 0.13) if kupari else Color(0.80, 0.60, 0.26), 0.3)
		var pun := _maali(Color(0.72, 0.03, 0.02), 0.2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var taso := func(t: float, u: float) -> Vector3:  # t 0..1 siimasta koukkuun, u -1..1 leveyssuunnassa
			var w := 0.0305 * pow(sin(PI * clampf(pow(t, 0.74), 0.0, 1.0)), 0.62) + 0.0045
			return Vector3(u * w, 0.030 + 0.0150 * sin(PI * pow(t, 0.9)) - 0.0080 * u * u * sin(PI * t) + 0.0030 * sin(TAU * t), lerpf(-0.066, 0.062, t))
		for puoli: float in [1.0, -1.0]:
			var rivit := []
			var juova := []
			for i in 27:
				var q := PackedVector3Array()
				for j in 15:
					var kuoppa := 0.0006 * sin(i * 2.4 + j * 1.3) * sin(j * 2.1 - i * 0.7) if i > 0 and i < 26 and j > 0 and j < 14 else 0.0
					q.append((taso.call(i / 26.0, j / 7.0 - 1.0) as Vector3) + Vector3(0, puoli * 0.0007 + kuoppa, 0))
				rivit.append(q)
				if puoli > 0.0 and i >= 4 and i <= 22:
					var s := PackedVector3Array()
					for j in 5:
						s.append((taso.call(i / 26.0, 0.12 + 0.62 * j / 4.0 * sin(PI * (i - 3) / 20.0)) as Vector3) + Vector3(0, 0.0018, 0))
					juova.append(s)
			m.avoin(rivit, met if puoli > 0.0 else sisa, Vector3.UP * puoli, 60.0)
			if puoli > 0.0:
				m.avoin(juova, pun, Vector3.UP, 60.0)
		var rengas := func(c: Vector3, r: float, x: Vector3, y: Vector3) -> void:
			var p := []
			for i in 16:
				p.append(c + (x * cos(TAU * i / 16.0) + y * sin(TAU * i / 16.0)) * r)
			m.putki(p, 0.0011, _metalli(), 6, 1, true)
		rengas.call(Vector3(0, 0.0305, -0.0705), 0.0065, Vector3.UP, Vector3.BACK)
		rengas.call(Vector3(0, 0.0305, -0.0815), 0.0060, Vector3.RIGHT, Vector3.BACK)
		rengas.call(Vector3(0, 0.0295, 0.0665), 0.0065, Vector3.UP, Vector3.BACK)
		m.sorvi(Vector3(0, 0.0265, 0.0735), Vector3.BACK, [Vector2(0, -0.0050), Vector2(0.0042, -0.0030), Vector2(0.0055, 0.0005), Vector2(0.0042, 0.0040), Vector2(0, 0.0060)], pun, 16)
		# Kolmihaarakoukku: yhteinen varsi, kolme kaarta ja väkäset.
		var ter := _metalli(Color(0.42, 0.43, 0.46), 0.3)
		var v0 := Vector3(0, 0.0255, 0.074)
		m.tanko(v0, v0 + Vector3(0, -0.002, 0.030), 0.0022, ter, -1.0, 10)
		for k in 3:
			var a := TAU * k / 3.0 + PI / 2.0
			var s := Vector3(cos(a), sin(a), 0)
			var juuri := v0 + Vector3(0, -0.002, 0.028)
			var ps := [juuri, juuri + Vector3(0, 0, 0.012) + s * 0.002, juuri + Vector3(0, 0, 0.021) + s * 0.009, juuri + Vector3(0, 0, 0.019) + s * 0.018, juuri + Vector3(0, 0, 0.008) + s * 0.0215, juuri + Vector3(0, 0, -0.004) + s * 0.0215]
			m.putki(ps, func(t: float) -> float: return 0.0014 if t < 0.85 else lerpf(0.0014, 0.0002, (t - 0.85) / 0.15), ter, 8, 5)
			var vk: Vector3 = juuri + Vector3(0, 0, 0.001) + s * 0.0212
			m.tanko(vk, vk - s * 0.0045 + Vector3(0, 0, 0.0045), 0.0010, ter, 0.0002, 6))
	return n


# --- Spraypurkki (V-935) -------------------------------------------------------------------------------------------

## 400 ml:n maalipurkki: origo lieriön keskellä (kylki y -0,085…0,085), suutin +Z:aan. Etiketti keksitty yleismerkki.
static func spraypurkki(vari: Color) -> Node3D:
	var n := Node3D.new()
	_osa(n, "spray%s" % vari.to_html(), func(m: Muoto) -> void:
		var pelti := _metalli(Color(0.78, 0.79, 0.80), 0.3)
		var pinta := _maali(vari, 0.28)
		var valk := _maali(Color(0.90, 0.90, 0.88), 0.35)
		var must := _maali(Color(0.035, 0.035, 0.04), 0.4)
		var a := Vector3(0, -0.085, 0)
		m.sorvi(a, Vector3.UP, [Vector2(0, 0.0035), Vector2(0.022, 0.0030), Vector2(0.0300, 0.0005), Vector2(0.0322, 0.0), Vector2(0.0332, 0.0015), Vector2(0.0330, 0.0040), Vector2(0.0318, 0.0055)], pelti, 32)
		m.sorvi(a, Vector3.UP, [Vector2(0.0318, 0.0055), Vector2(0.0320, 0.0075), Vector2(0.0320, 0.0500)], pinta, 36)
		m.sorvi(a, Vector3.UP, [Vector2(0.0320, 0.0500), Vector2(0.03205, 0.0502), Vector2(0.03205, 0.0580), Vector2(0.0320, 0.0582)], valk, 36)
		m.sorvi(a, Vector3.UP, [Vector2(0.0320, 0.0580), Vector2(0.0320, 0.1330)], must, 36)
		m.sorvi(a, Vector3.UP, [Vector2(0.0320, 0.1330), Vector2(0.03205, 0.1332), Vector2(0.03205, 0.1370), Vector2(0.0320, 0.1372)], valk, 36)
		m.sorvi(a, Vector3.UP, [Vector2(0.0320, 0.1370), Vector2(0.0320, 0.1660)], pinta, 36)
		m.sorvi(a, Vector3.UP, [Vector2(0.0320, 0.1660), Vector2(0.0332, 0.1672), Vector2(0.0334, 0.1695), Vector2(0.0322, 0.1712), Vector2(0.0295, 0.1722), Vector2(0.0255, 0.1775), Vector2(0.0190, 0.1835),
			Vector2(0.0150, 0.1855), Vector2(0.0148, 0.1880), Vector2(0.0138, 0.1892), Vector2(0.0120, 0.1880), Vector2(0.0100, 0.1862), Vector2(0.0055, 0.1865), Vector2(0.0048, 0.1905), Vector2(0, 0.1905)], pelti, 32)
		# Suutin: valkoinen, etupuolella värillinen reikälevy ja sormen kuoppa päällä.
		m.sorvi(a, Vector3.UP, [Vector2(0.0066, 0.1880), Vector2(0.0072, 0.1890), Vector2(0.0070, 0.2030), Vector2(0.0062, 0.2050), Vector2(0.0040, 0.2046), Vector2(0, 0.2036)], valk, 20)
		var s0 := a + Vector3(0, 0.1985, 0.0062)
		m.sorvi(s0, Vector3.BACK, [Vector2(0.0030, 0), Vector2(0.0030, 0.0012), Vector2(0.0024, 0.0015), Vector2(0, 0.0014)], pinta, 14)
		m.tanko(s0 + Vector3(0, 0, 0.0012), s0 + Vector3(0, 0, 0.0017), 0.0006, must, -1.0, 8)
		# Etiketti etu- ja takapuolella.
		for k: float in [0.0, PI]:
			kaariteksti(m, "SPRAY", 0.0165, 0.0323, 0.0200, k, valk, 0.68)
			kaariteksti(m, "ALKYDIMAALI", 0.0060, 0.0323, 0.0035, k, pinta, 0.88)
			kaariteksti(m, "KIILTÄVÄ  •  400 ml", 0.0044, 0.0323, -0.0100, k, valk, 0.9)
			kaariteksti(m, "NOPEASTI KUIVUVA", 0.0046, 0.0323, -0.0520, k, valk)
		# Varoituskolmio ja kirjoitusrivejä kyljessä.
		for i in 7:
			kaariteksti(m, ["VAROITUS! SYTTYVÄÄ", "Ravista 2 minuuttia ennen", "käyttöä. Ruiskuta 25 cm", "etäisyydeltä ohuina", "kerroksina. Säilytettävä", "alle +50 °C. Lasten", "ulottumattomissa."][i], 0.0027 if i > 0 else 0.0034, 0.0323, 0.0330 - i * 0.0062, PI / 2.0, valk, 0.7))
	return n


# --- Tervahauta (V-937) --------------------------------------------------------------------------------------------

## Kiilaksi lohkottu tervaspuu: pyöreä selkä kaarnalla, punertava pihkainen lohkopinta ja repaleiset päät. Akseli Y, origo keskellä.
static func tervaspuu(pituus: float, sade: float, siemen := 0) -> Node3D:
	var n := Node3D.new()
	var laji := posmod(siemen, 5)
	var mi := _osa(n, "tervas%d" % laji, func(m: Muoto) -> void:  # yksikkökappale: pituus 1, säde 1 (skaalataan)
		var rng := RandomNumberGenerator.new()
		rng.seed = 31 + laji
		var kaarna := _puu(Color(0.27, 0.18, 0.125), Vector3.UP, 3.0 + laji, 0.95)
		var pinta := _puu(Color(0.70, 0.36, 0.145), Vector3.UP, 9.0 + laji, 0.42)
		var paa := _puu(Color(0.74, 0.46, 0.22), Vector3(0, 0, 1), laji, 0.6)
		var vaihe := rng.randf() * TAU
		var leik := rng.randf_range(-0.25, 0.15)
		var kaaret := []
		var lohkot := []
		var renkaat := []
		for i in 9:
			var t := i / 8.0
			var y := t - 0.5
			var kap := lerpf(1.06, 0.92, t) + 0.05 * sin(t * 5.0 + vaihe)
			var mutka := Vector3(0.10 * sin(t * 3.0 + vaihe), 0, 0.08 * cos(t * 4.0 + vaihe))
			var ka := PackedVector3Array()
			for j in 11:  # kaarnainen selkä
				var a := lerpf(-0.12, PI + 0.12, j / 10.0)
				var r := kap * (1.0 + 0.045 * sin(j * 2.7 + i * 1.9) + 0.03 * sin(j * 5.1 - i))
				ka.append(mutka + Vector3(cos(a) * r, y + (rng.randf_range(-0.012, 0.012) if i in [0, 8] else 0.0), sin(a) * r * 0.92))
			var lo := PackedVector3Array()
			lo.append(ka[0])
			for j in 5:  # lohkopinta: tikkuisia portaita syyn suuntaan
				var u := (j + 1) / 6.0
				var x := lerpf(ka[0].x, ka[10].x, u)
				var porras := leik + 0.16 * sin(u * 9.0 + vaihe) + 0.07 * sin(u * 23.0 + vaihe * 2.0) + 0.035 * sin(i * 1.3 + j * 2.0)
				lo.append(Vector3(x, y + (rng.randf_range(-0.030, 0.030) if i in [0, 8] else 0.0), mutka.z + porras * sin(PI * u) - 0.08))
			lo.append(ka[10])
			kaaret.append(ka)
			lohkot.append(lo)
			var ren := ka.duplicate()
			for j in range(5, 0, -1):
				ren.append(lo[j])
			renkaat.append(ren)
		m.avoin(kaaret, kaarna, Vector3(0, 0, 1), 50.0)
		m.avoin(lohkot, pinta, Vector3(0, 0, -1), 24.0)
		m.kansi(renkaat[0], Vector3.DOWN, paa)
		m.kansi(renkaat[8], Vector3.UP, paa))
	mi.scale = Vector3(sade, pituus, sade)
	mi.rotation.y = siemen * 1.9
	return n


## Turvepala: epätasaisesti leikattu kimpale, jonka alla on multaa ja juuria ja päällä ruohoa ja sammalta. Origo keskellä, koko = x, y, z.
static func turve(koko: Vector3, siemen := 0) -> Node3D:
	var n := Node3D.new()
	var laji := posmod(siemen, 4)
	var avain := "turve%d" % laji
	var v: Mesh = Lukko.hae(_verkot, avain)
	if v == null:
		v = _turveverkko(laji)
		Lukko.aseta(_verkot, avain, v)
	var mi := MeshInstance3D.new()
	mi.mesh = v
	mi.scale = koko / Vector3(0.62, 0.10, 0.42)
	n.add_child(mi)
	return n


static func _turveverkko(laji: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + laji
	var kohina := FastNoiseLite.new()
	kohina.seed = 5 + laji
	kohina.frequency = 9.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var multa := Color(0.155, 0.095, 0.055)
	var ruoho := Color(0.225, 0.300, 0.085)
	# Pinta napakoordinaateissa: kehä on epätasainen suorakaide, renkaat keskeltä reunaan ja kylkeä alas pohjaan.
	var kehä := 40
	var piste := func(i: int, a: float) -> Array:  # [kohta, väri]
		var c := cos(a)
		var s := sin(a)
		var r := pow(pow(absf(c), 5.0) + pow(absf(s), 5.0), -0.2)
		var suunta := Vector3(c * r * 0.31, 0, s * r * 0.21)
		var reuna := 1.0 + 0.10 * kohina.get_noise_2d(c * 0.11, s * 0.11 + 3.0)
		var tasot := [[0.0, 0.040], [0.35, 0.041], [0.7, 0.040], [0.90, 0.036], [0.985, 0.026], [1.0, 0.010], [0.985, -0.015], [0.95, -0.040], [0.80, -0.049], [0.0, -0.050]]
		var q: Array = tasot[i]
		var p := suunta * float(q[0]) * reuna
		var kn := kohina.get_noise_3d(p.x, float(q[1]) * 3.0, p.z)
		p.y = float(q[1]) + kn * (0.020 if i < 4 else 0.010)
		p += Vector3(c, 0, s) * (kohina.get_noise_3d(p.x * 3.0, p.y * 6.0, p.z * 3.0) * 0.016 if i in [5, 6, 7] else 0.0)
		var vari := (ruoho.lerp(Color(0.30, 0.31, 0.12), clampf(kn * 1.5 + 0.4, 0.0, 1.0)) if i < 4 else (ruoho.lerp(multa, 0.6) if i == 4 else multa.lerp(Color(0.24, 0.16, 0.095), clampf(kn + 0.4, 0.0, 1.0))))
		return [p, vari]
	for i in 9:
		for j in kehä:
			var a0 := TAU * j / kehä
			var a1 := TAU * (j + 1) / kehä
			var q := [piste.call(i, a0), piste.call(i, a1), piste.call(i + 1, a1), piste.call(i + 1, a0)]
			for k: int in ([0, 2, 1, 0, 3, 2] if i > 0 and i < 8 else ([0, 3, 2] if i == 0 else [0, 2, 1])):
				st.set_color(q[k][1])
				st.set_smooth_group(0 if i < 4 else 1)
				st.add_vertex(q[k][0])
	st.generate_normals()
	var pohja := st.commit()
	var k2 := SurfaceTool.new()
	k2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var korsi := func(p: Vector3, d: Vector3, h: float, w: float, c: Color) -> void:
		var sivu := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < 0.98 else Vector3(cos(p.x * 90.0), 0, sin(p.x * 90.0))
		var taite := p + d * h * 0.55
		var karki := p + d * h + Vector3(d.x, 0, d.z) * h * 0.45
		for x: Array in [[p - sivu * w, 0.5], [taite - sivu * w * 0.8, 0.85], [taite + sivu * w * 0.8, 0.85], [p - sivu * w, 0.5], [taite + sivu * w * 0.8, 0.85], [p + sivu * w, 0.5], [taite - sivu * w * 0.8, 0.85], [karki, 1.1], [taite + sivu * w * 0.8, 0.85]]:
			k2.set_color(Color(c.r * float(x[1]), c.g * float(x[1]), c.b * float(x[1])))
			k2.set_normal((Vector3.UP + sivu * 0.2).normalized())
			k2.add_vertex(x[0])
	for i in 190:  # ruohoa
		var p := Vector3(rng.randf_range(-0.29, 0.29), 0.0, rng.randf_range(-0.19, 0.19))
		p.y = 0.038 + kohina.get_noise_3d(p.x, 0.12, p.z) * 0.020
		var d := Vector3(rng.randf_range(-0.6, 0.6), 1.0, rng.randf_range(-0.6, 0.6)).normalized()
		korsi.call(p, d, rng.randf_range(0.025, 0.075), rng.randf_range(0.0016, 0.0028), Color(0.29, 0.40, 0.11).lerp(Color(0.50, 0.46, 0.20), pow(rng.randf(), 2.5)))
	for i in 34:  # juuria kyljissä ja alla
		var a := rng.randf() * TAU
		var r := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
		var p := Vector3(cos(a) * r * 0.300, rng.randf_range(-0.04, 0.0), sin(a) * r * 0.203)
		korsi.call(p, Vector3(cos(a) * 0.5, -0.8, sin(a) * 0.5).normalized(), rng.randf_range(0.02, 0.055), 0.0011, Color(0.42, 0.30, 0.18))
	k2.commit(pohja)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	pohja.surface_set_material(0, m)
	var m2 := m.duplicate() as StandardMaterial3D
	m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	pohja.surface_set_material(1, m2)
	return pohja


# --- Kalalaatikko (V-933) ------------------------------------------------------------------------------------------

## Puinen kalalaatikko 0,60 × 0,20 × 0,42 m: rakolaudat, päädyt kädensijoineen, kulmarimat, naulat ja jäämurskaa pohjalla. Origo pohjan keskellä.
static func kalalaatikko() -> Node3D:
	var n := Node3D.new()
	_osa(n, "kalalaatikko", func(m: Muoto) -> void:
		var vari := Color(0.56, 0.43, 0.28)
		var naula := _metalli(Color(0.35, 0.33, 0.31), 0.5)
		var lauta := func(kesk: Vector3, koko: Vector3, akseli: Vector3, siemen: float, savy: float) -> void:
			var e := Vector3(0.0025, 0.0025, 0.0025)
			var h := koko / 2.0
			# Särmistetty lauta: kahdeksankulmainen poikkileikkaus pitkin akselia.
			var x := Vector3.UP if akseli.y == 0.0 else Vector3.RIGHT
			var z := akseli.cross(x).abs()
			var hx := h.dot(x)
			var hz := h.dot(z)
			var hl := h.dot(akseli)
			var ren := []
			for s: float in [-1.0, 1.0]:
				var q := PackedVector3Array()
				for c: Array in [[hx, hz - e.x], [hx - e.x, hz], [-hx + e.x, hz], [-hx, hz - e.x], [-hx, -hz + e.x], [-hx + e.x, -hz], [hx - e.x, -hz], [hx, -hz + e.x]]:
					q.append(kesk + akseli * s * hl + x * float(c[0]) + z * float(c[1]))
				ren.append(q)
			m.loft(ren, _puu(vari * savy, akseli, siemen, 0.85), true, 20.0)
		for i in 4:  # pohja neljästä laudasta
			lauta.call(Vector3(0, 0.006, -0.1515 + i * 0.101), Vector3(0.586, 0.012, 0.096), Vector3.RIGHT, i * 2.3, [0.72, 0.8, 0.68, 0.76][i])
		for s: float in [-1.0, 1.0]:
			for i in 2:  # kyljet: kaksi rakolautaa
				lauta.call(Vector3(0, 0.050 + i * 0.099, s * 0.2005), Vector3(0.600, 0.088, 0.013), Vector3.RIGHT, 11.0 + i * 3.1 + s, [1.0, 0.92][i])
				for kx: float in [-1.0, 1.0]:
					for ky: float in [-0.024, 0.024]:
						var nk := Vector3(kx * 0.284, 0.050 + i * 0.099 + ky, s * 0.2070)
						m.sorvi(nk, Vector3(0, 0, s), [Vector2(0.0034, -0.001), Vector2(0.0034, 0.0003), Vector2(0, 0.0009)], naula, 8)
			# Pääty: ala- ja ylälauta, välissä kädensija-aukko.
			lauta.call(Vector3(s * 0.2850, 0.052, 0), Vector3(0.016, 0.092, 0.387), Vector3.BACK, 21.0 + s, 0.95)
			lauta.call(Vector3(s * 0.2850, 0.178, 0), Vector3(0.016, 0.036, 0.387), Vector3.BACK, 25.0 + s, 1.03)
			for z: float in [-1.0, 1.0]:
				lauta.call(Vector3(s * 0.2850, 0.129, z * 0.1425), Vector3(0.016, 0.066, 0.102), Vector3.BACK, 27.0 + z, 0.9)
				lauta.call(Vector3(s * 0.2650, 0.098, z * 0.1800), Vector3(0.024, 0.184, 0.028), Vector3.UP, 29.0 + z + s, 0.85))  # kulmarima
	# Jäämurska.
	var jaa: Mesh = Lukko.hae(_verkot, "jaamurska")
	if jaa == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var b := BoxMesh.new()
		b.size = Vector3(0.555, 0.028, 0.380)
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.028, 0)))
		for i in 520:  # särkyneitä paloja: vinoiksi venytettyjä särmiöitä
			var p := Vector3(rng.randf_range(-0.262, 0.262), rng.randf_range(0.036, 0.056), rng.randf_range(-0.178, 0.178))
			b = BoxMesh.new()
			b.size = Vector3(rng.randf_range(0.010, 0.032), rng.randf_range(0.006, 0.018), rng.randf_range(0.008, 0.026))
			var vino := Basis(Vector3(1, rng.randf_range(-0.5, 0.5), 0), Vector3(rng.randf_range(-0.6, 0.6), 1, rng.randf_range(-0.4, 0.4)), Vector3(0, rng.randf_range(-0.5, 0.5), 1))
			st.append_from(b, 0, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * vino, p))
		jaa = st.commit()
		var jm := StandardMaterial3D.new()
		jm.albedo_color = Color(0.80, 0.89, 0.95)
		jm.roughness = 0.12
		jm.metallic_specular = 0.8
		jm.emission_enabled = true  # valo kulkee jään läpi
		jm.emission = Color(0.30, 0.40, 0.46)
		jm.emission_energy_multiplier = 0.35
		(jaa as ArrayMesh).surface_set_material(0, jm)
		Lukko.aseta(_verkot, "jaamurska", jaa)
	var ji := MeshInstance3D.new()
	ji.mesh = jaa
	n.add_child(ji)
	return n


# --- Kännykkä, ruusu ja haarukka (V-941) -------------------------------------------------------------------------------

## 90-luvun GSM-puhelin (esikuva Nokia 1610, 1996), 5,4 x 15,2 cm + antenni. Origo keskellä, +Y ylös, näyttö +Z.
static func kannykka() -> Node3D:
	var n := Node3D.new()
	n.name = "Kannykka"
	_osa(n, "kannykka", func(m: Muoto) -> void:
		var kuori := _maali(Color(0.085, 0.088, 0.096), 0.48)
		var musta := _maali(Color(0.012, 0.012, 0.014), 0.10)
		var harmaa := _maali(Color(0.16, 0.17, 0.17), 0.35)
		var nappi := _maali(Color(0.80, 0.80, 0.74), 0.45)
		var teksti := _maali(Color(0.03, 0.03, 0.03), 0.6)
		var valko := _maali(Color(0.88, 0.88, 0.86), 0.5)
		var r := []
		for q: Array in [[-0.0760, 0.60, 0.40], [-0.0750, 0.76, 0.62], [-0.0715, 0.88, 0.84], [-0.064, 0.94, 0.96], [-0.03, 0.955, 1.0], [0.01, 0.975, 1.0], [0.045, 1.0, 1.0], [0.060, 0.985, 0.97], [0.0695, 0.93, 0.84], [0.0745, 0.80, 0.62], [0.0760, 0.62, 0.40]]:
			r.append(Muoto.soikio(Vector3(0, q[0], -0.0005), Vector3(0.027 * q[1], 0, 0), Vector3(0, 0, -0.0130 * q[2]), 36, 4.6))
		m.loft(r, kuori, true, 32.0)
		var z := 0.0128
		# Musta kiiltävä etupaneeli, harmaa kehys ja vihreä näyttö.
		laatta(m, 0.0, 0.0285, Vector2(0.0465, 0.0560), z + 0.0008, 0.0030, musta, 0.0095, 0.0009)
		laatta(m, 0.0, 0.0375, Vector2(0.0400, 0.0275), z + 0.0012, 0.0014, harmaa, 0.0055, 0.0005)
		laatta(m, 0.0, 0.0360, Vector2(0.0330, 0.0190), z + 0.0015, 0.0012, _maali(Color(0.36, 0.47, 0.24), 0.18), 0.0016, 0.0003)
		tasoteksti(m, "GSM 900", 0.0026, Vector3(0, 0.0486, z + 0.0014), valko)
		tasoteksti(m, "SANTTU", 0.0040, Vector3(0, 0.0390, z + 0.0017), _maali(Color(0.09, 0.13, 0.06), 0.5))
		tasoteksti(m, "soittaa...", 0.0030, Vector3(0, 0.0325, z + 0.0017), _maali(Color(0.09, 0.13, 0.06), 0.5))
		for k in 4:  # kuulokkeen raot
			laatta(m, 0.0, 0.0628 + k * 0.0022, Vector2(0.0085, 0.0009), z + 0.0004 - k * 0.0003, 0.0010, musta, 0.0004, 0.0002)
		m.sorvi(Vector3(0.0185, 0.0640, z - 0.0018), Vector3.BACK, [Vector2(0.0040, 0), Vector2(0.0040, 0.0020), Vector2(0.0031, 0.0030), Vector2(0, 0.0032)], nappi, 18)
		# Toimintonäppäimet ja numerot.
		for q: Array in [[-0.0195, 0.0105, 0.0068, 0.0062, "oo"], [-0.0072, 0.0118, 0.0092, 0.0052, "ABC"], [0.0062, 0.0112, 0.0092, 0.0052, "MENU"], [-0.0030, 0.0035, 0.0066, 0.0062, "R"], [0.0072, 0.0035, 0.0066, 0.0062, "M"], [0.0182, 0.0072, 0.0062, 0.0135, ""], [-0.0200, -0.0010, 0.0066, 0.0062, "C"]]:
			laatta(m, q[0], q[1], Vector2(q[2], q[3]), z + 0.0022, 0.0030, nappi, 0.0026, 0.0009)
			if q[4] != "":
				tasoteksti(m, q[4], 0.0014 if (q[4] as String).length() > 2 else 0.0022, Vector3(q[0], q[1], z + 0.0023), teksti)
		for s: float in [-1.0, 1.0]:
			laatta(m, s * 0.0078, -0.0090, Vector2(0.0135, 0.0056), z + 0.0022, 0.0030, nappi, 0.0022, 0.0009)
			laatta(m, s * 0.0078, -0.0090, Vector2(0.0066, 0.0016), z + 0.0024, 0.0008, _maali(Color(0.05, 0.42, 0.22) if s < 0.0 else Color(0.72, 0.10, 0.06), 0.5), 0.0008, 0.0002)
		var merkit: Array[String] = ["1", "2 abc", "3 def", "4 ghi", "5 jkl", "6 mno", "7 pqrs", "8 tuv", "9 wxyz", "* +", "0", "#"]
		for i in 12:
			var x := (i % 3 - 1) * 0.0152
			var y := -0.0188 - floorf(i / 3.0) * 0.0093
			laatta(m, x, y, Vector2(0.0142, 0.0060), z + 0.0022, 0.0030, nappi, 0.0024, 0.0009)
			tasoteksti(m, merkit[i], 0.0018 if merkit[i].length() < 6 else 0.0016, Vector3(x, y, z + 0.0023), teksti)
		laatta(m, 0.0, -0.0610, Vector2(0.0040, 0.0009), z + 0.0002, 0.0010, musta, 0.0004, 0.0002)
		# Antenni oikeassa yläkulmassa: kaulus, uurteet ja kapeneva tappi.
		m.sorvi(Vector3(0.0165, 0.0620, -0.0030), Vector3.UP, [Vector2(0, 0), Vector2(0.0062, 0), Vector2(0.0060, 0.0150), Vector2(0.0052, 0.0165), Vector2(0.0050, 0.0185), Vector2(0.0053, 0.0190), Vector2(0.0050, 0.0200), Vector2(0.0053, 0.0210),
			Vector2(0.0050, 0.0220), Vector2(0.0053, 0.0230), Vector2(0.0040, 0.0440), Vector2(0.0036, 0.0470), Vector2(0.0022, 0.0484), Vector2(0, 0.0487)], _maali(Color(0.022, 0.022, 0.025), 0.45), 20, 30.0)
		# Takana akku: porras, sormiura ja tarra.
		m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		laatta(m, 0.0, -0.0150, Vector2(0.0440, 0.0960), 0.0148, 0.0040, kuori, 0.0060, 0.0014)
		for k in 5:
			laatta(m, 0.0, 0.0250 - k * 0.0020, Vector2(0.0160, 0.0008), 0.0151, 0.0008, musta, 0.0003, 0.0002)
		m.tf = Transform3D.IDENTITY)
	return n


static func _kaksipuolinen(c: Color, karheus: float) -> StandardMaterial3D:
	var avain := "2p%s/%.2f" % [c.to_html(), karheus]
	var m: StandardMaterial3D = Lukko.hae(_aineet, avain)
	if m == null:
		m = B.mat(c).duplicate()
		m.roughness = karheus
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic_specular = 0.2
		Lukko.aseta(_aineet, avain, m)
	return m


## Pitkävartinen punainen ruusu (46 cm): varsi piikkeineen, kolme lehdykkäistä lehteä, verholehdet ja kierteinen kukka.
## Origo varren keskellä, kukka +Y.
static func ruusu() -> Node3D:
	var n := Node3D.new()
	n.name = "Ruusu"
	_osa(n, "ruusu", func(m: Muoto) -> void:
		var vihrea := _maali(Color(0.10, 0.24, 0.07), 0.55)
		var lehti := _kaksipuolinen(Color(0.09, 0.25, 0.08), 0.45)
		var varsi := Muoto.kaari([Vector3(0.004, -0.21, 0), Vector3(-0.003, -0.10, 0.003), Vector3(0.004, 0.02, -0.002), Vector3(0.001, 0.13, 0.001), Vector3(0, 0.212, 0)], 5)
		m.putki(Array(varsi), 0.0030, vihrea, 8, 1)
		for k in 9:  # piikit
			var p: Vector3 = varsi[1 + k * 2]
			var a := k * 2.4
			var d := Vector3(cos(a), -0.35, sin(a)).normalized()
			m.tanko(p + d * 0.002, p + d * 0.0085, 0.0017, vihrea, 0.0002, 6)
		for k in 3:
			var a := k * 2.2 + 0.4
			var alku: Vector3 = varsi[5 + k * 4]
			var d := Vector3(cos(a), 0.75, sin(a)).normalized()
			var karki := alku + d * 0.055
			m.putki([alku, alku + d * 0.03 + Vector3(0, 0.004, 0), karki], 0.0012, vihrea, 6, 3)
			_lehti(m, karki, (d + Vector3(0, -0.45, 0)).normalized(), 0.050, 0.0165, lehti)
			for s: float in [-1.0, 1.0]:
				var sivu := d.cross(Vector3.UP).normalized() * s
				_lehti(m, alku + d * 0.036, (sivu + d * 0.5).normalized(), 0.038, 0.0125, lehti)
		# Kukkapohjus ja viisi alas kaartuvaa verholehteä.
		m.sorvi(Vector3(0, 0.205, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0034, 0), Vector2(0.0075, 0.007), Vector2(0.0085, 0.012), Vector2(0.006, 0.016), Vector2(0, 0.017)], vihrea, 14)
		for k in 5:
			var a := k * TAU / 5.0 + 0.3
			_lehti(m, Vector3(cos(a) * 0.007, 0.217, sin(a) * 0.007), Vector3(cos(a), -0.25, sin(a)).normalized(), 0.024, 0.0040, lehti)
		# Terälehdet: tiukka kierre keskellä, uloimmat aukeavat ja niiden reuna kääntyy ulos.
		var puna := [_kaksipuolinen(Color(0.30, 0.004, 0.020), 0.7), _kaksipuolinen(Color(0.44, 0.008, 0.028), 0.7), _kaksipuolinen(Color(0.55, 0.014, 0.038), 0.7)]
		var i := 0
		for kerros: Array in [[3, 0.0040, 0.0052, 0.045, 1.35, 0.0, 0], [4, 0.0078, 0.0100, 0.046, 1.10, 0.001, 0], [5, 0.0115, 0.0150, 0.045, 0.95, 0.0025, 1], [5, 0.0150, 0.0205, 0.041, 0.90, 0.0050, 1], [6, 0.0180, 0.0255, 0.036, 0.80, 0.0085, 2]]:
			for k in int(kerros[0]):
				var a := k * TAU / float(kerros[0]) + i * 0.73
				var g := []
				for iv in 9:
					var v := iv / 8.0
					var rivi := PackedVector3Array()
					for iu in 9:
						var u := iu / 4.0 - 1.0
						var lev: float = float(kerros[4]) * (0.45 + 0.55 * sin(minf(v * 1.9, PI / 2.0)))
						var aa := a + u * lev
						var rad: float = lerpf(0.004, kerros[1], sqrt(v)) + (float(kerros[2]) - float(kerros[1])) * v * v + float(kerros[5]) * pow(v, 7.0) + 0.0016 * u * (1.0 - v * 0.3)
						var y := 0.216 + float(kerros[3]) * (v - 0.26 * pow(absf(u), 2.6) * v * v) - float(kerros[5]) * 0.55 * pow(v, 8.0) + 0.0012 * sin(u * 5.0 + k * 2.0) * v
						rivi.append(Vector3(cos(aa) * rad, y, sin(aa) * rad))
					g.append(rivi)
				m.avoin(g, puna[kerros[6]], Vector3(cos(a), 0, sin(a)), 80.0)
			i += 1)
	return n


## Lehti: suippo, keskisuonesta hieman taittunut pinta alkupisteestä suuntaan d.
static func _lehti(m: Muoto, p: Vector3, d: Vector3, pit: float, lev: float, mat: Material) -> void:
	var sivu := d.cross(Vector3.UP).normalized()
	var ylos := sivu.cross(d).normalized()
	if ylos.y < 0.0:
		ylos = -ylos
	var g := []
	for i in 9:
		var t := i / 8.0
		var w := lev * sin(PI * pow(t, 0.72)) * (1.0 + (0.10 if i % 2 == 1 else 0.0))
		var kesk := p + d * pit * t - ylos * pit * 0.22 * t * t
		var rivi := PackedVector3Array()
		for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			rivi.append(kesk + sivu * u * maxf(w, 0.0003) + ylos * absf(u) * w * 0.35)
		g.append(rivi)
	m.avoin(g, mat, ylos, 80.0)


## Teräshaarukka 20 cm: kaareva varsi, kaula ja neljä piikkiä. Piikit -Z:aan, varren pää +Z:ssa (z = 0,035), kaari ylös (+Y).
static func haarukka() -> Node3D:
	var n := Node3D.new()
	n.name = "Haarukka"
	_osa(n, "haarukka", func(m: Muoto) -> void:
		var te := _metalli(Color(0.76, 0.77, 0.79), 0.16)
		var y := func(z: float) -> float:  # sivukuva: varsi kaartuu, piikit nousevat
			var t := clampf((0.035 - z) / 0.200, 0.0, 1.0)
			return 0.006 * sin(t * PI) - 0.010 * smoothstep(0.55, 0.78, t) + 0.016 * smoothstep(0.76, 1.0, t)
		var r := []
		for q: Array in [[0.0350, 0.0030, 0.0008], [0.0340, 0.0065, 0.0013], [0.0300, 0.0088, 0.0014], [0.0150, 0.0090, 0.0014], [-0.0100, 0.0068, 0.0015], [-0.0450, 0.0042, 0.0018], [-0.0750, 0.0032, 0.0020], [-0.0900, 0.0036, 0.0019], [-0.0980, 0.0070, 0.0014], [-0.1050, 0.0108, 0.0011], [-0.1130, 0.0124, 0.0010], [-0.1200, 0.0126, 0.0009]]:
			r.append(Muoto.soikio(Vector3(0, y.call(q[0]), q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), 20, 2.6))
		m.loft(r, te, true, 50.0)
		for i in 4:
			var x := (i - 1.5) * 0.0067
			var p := []
			for k in 7:
				var z := lerpf(-0.1185, -0.1650, k / 6.0)
				var w := 0.0021 if k < 5 else lerpf(0.0021, 0.0006, (k - 4) / 2.0)
				p.append(Muoto.soikio(Vector3(x * (1.0 + 0.02 * k), y.call(z), z), Vector3(w, 0, 0), Vector3(0, w * 0.5, 0), 10, 3.0))
			m.loft(p, te, true, 50.0))
	return n


## Lettupala haarukassa: taitettu kaksinkertainen lettu, paistopinta ruskealaikkuinen, päällä nokare kermavaahtoa. 4,5 cm.
static func lettupala() -> Node3D:
	var n := Node3D.new()
	n.name = "Lettupala"
	_osa(n, "lettupala", func(m: Muoto) -> void:
		var vaalea := _maali(Color(0.80, 0.55, 0.20), 0.6)
		var ruskea := _maali(Color(0.42, 0.20, 0.055), 0.6)
		var kerma := _maali(Color(0.93, 0.91, 0.84), 0.5)
		for k in 3:
			var o := []
			for i in 9:
				var t := i / 8.0
				var z := lerpf(0.020, -0.020, t)
				var w := 0.0215 * (1.0 - 0.25 * t) + 0.0012 * sin(i * 2.1 + k)
				o.append(Muoto.soikio(Vector3(0.001 * (k - 1), (k - 1) * 0.0036 + 0.0016 * sin(t * PI * 1.5 + k), z), Vector3(w, 0, 0), Vector3(0, 0.0019, 0), 18, 3.0))
			m.loft(o, ruskea if k == 1 else vaalea, true, 50.0)
		for q: Array in [[-0.010, 0.006, 0.0055], [0.008, 0.012, 0.0045], [0.012, -0.006, 0.0050], [-0.012, -0.010, 0.0036]]:
			m.sorvi(Vector3(q[0], 0.0052, q[1]), Vector3.UP, [Vector2(0, 0), Vector2(q[2], 0), Vector2(q[2] * 0.8, 0.0011), Vector2(0, 0.0014)], ruskea, 14)
		m.sorvi(Vector3(0.001, 0.0058, 0.0), Vector3.UP, [Vector2(0, 0), Vector2(0.0085, 0.0004), Vector2(0.0094, 0.0030), Vector2(0.0072, 0.0052), Vector2(0.0074, 0.0066), Vector2(0.0048, 0.0090), Vector2(0.0022, 0.0104), Vector2(0.0008, 0.0126), Vector2(0, 0.0128)], kerma, 20, 30.0))
	return n


# --- Lettukisan pöytä ----------------------------------------------------------------------------------------------

const LETTULAJEJA := 4


## Letun kolmannes k (0–2) umpinaisena palana, keskikohta origossa: ohut lettu, jonka reuna on epätasainen, rapeaksi paistunut ja
## hieman alaspäin. Paksuus 7 mm keskellä ja 3 mm reunassa, joten letut mahtuvat pinoon 9 mm:n välein. laji = reunan muoto.
static func lettusektori(laji: int, k: int, sade: float) -> Mesh:
	var avain := "lettu%d_%d_%d" % [laji, k, roundi(sade * 1000.0)]
	var v: Mesh = Lukko.hae(_verkot, avain)
	if v != null:
		return v
	var koh := FastNoiseLite.new()
	koh.seed = 31 + laji * 7
	koh.frequency = 1.0
	var piste := func(t: float, u: float, puoli: float) -> Vector3:
		var su := Vector2(cos(u), sin(u))
		var r := sade * t * (0.965 + 0.035 * koh.get_noise_2d(su.x * 2.4, su.y * 2.4) + 0.012 * koh.get_noise_2d(su.x * 9.0 + 5.0, su.y * 9.0))
		var y := -0.0018 * pow(t, 4.0) + 0.0016 * t * koh.get_noise_2d(su.x * t * 2.2 + 9.0, su.y * t * 2.2)
		return Vector3(su.x * r, y + puoli * lerpf(0.0035, 0.0014, pow(t, 3.0)), su.y * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lisaa := func(p: Vector3, t: float) -> void:
		st.set_uv(Vector2(p.x, p.z) / 0.16 + Vector2(laji * 0.37, laji * 0.21))
		st.set_color(Color(1, 1, 1).lerp(Color(0.62, 0.47, 0.36), smoothstep(0.80, 1.0, t)))
		st.add_vertex(p)
	var renkaat := [0.0, 0.25, 0.5, 0.7, 0.84, 0.93, 1.0]
	var jako := 14
	var a0 := TAU * k / 3.0
	for puoli: float in [1.0, -1.0]:
		st.set_smooth_group(1 if puoli > 0.0 else 2)
		for i in renkaat.size() - 1:
			for j in jako:
				var u0 := a0 + TAU / 3.0 * j / jako
				var u1 := a0 + TAU / 3.0 * (j + 1) / jako
				var t0: float = renkaat[i]
				var t1: float = renkaat[i + 1]
				var q := [[t0, u0], [t1, u0], [t1, u1], [t0, u0], [t1, u1], [t0, u1]]
				if puoli < 0.0:
					q.reverse()
				if i == 0:
					q = q.slice(0, 3) if puoli > 0.0 else q.slice(3, 6)
				for c: Array in q:
					lisaa.call(piste.call(c[0], c[1], puoli), c[0])
	st.set_smooth_group(3)
	for j in jako:  # reuna
		var u0 := a0 + TAU / 3.0 * j / jako
		var u1 := a0 + TAU / 3.0 * (j + 1) / jako
		for c: Array in [[u0, 1.0], [u0, -1.0], [u1, -1.0], [u0, 1.0], [u1, -1.0], [u1, 1.0]]:
			lisaa.call(piste.call(1.0, c[0], c[1]), 1.0)
	st.generate_normals()
	var am := st.commit()
	am.surface_set_material(0, _lettupinta())
	# Leikkauspinnat: vaalea, kostea sisus.
	var sis := SurfaceTool.new()
	sis.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in 2:
		var u := a0 + TAU / 3.0 * e
		for i in renkaat.size() - 1:
			var q := [[renkaat[i], 1.0], [renkaat[i], -1.0], [renkaat[i + 1], -1.0], [renkaat[i], 1.0], [renkaat[i + 1], -1.0], [renkaat[i + 1], 1.0]]
			if e == 0:
				q.reverse()
			for c: Array in q:
				sis.add_vertex(piste.call(c[0], u, c[1]))
	sis.generate_normals()
	sis.commit(am)
	am.surface_set_material(1, _maali(Color(0.90, 0.74, 0.42), 0.6))
	Lukko.aseta(_verkot, avain, am)
	return am


## Paistopinta: kullanruskea pohja, jossa on tummempia pannun jättämiä läikkiä (kohinakuva, jonka värit lasketaan kerran).
static func _lettupinta() -> StandardMaterial3D:
	var m: StandardMaterial3D = Lukko.hae(_aineet, "lettupinta")
	if m != null:
		return m
	var koh := FastNoiseLite.new()
	koh.seed = 5
	koh.frequency = 0.045
	koh.fractal_octaves = 3
	var harmaa := koh.get_seamless_image(96, 96)
	var kuva := Image.create_empty(96, 96, true, Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var h := harmaa.get_pixel(x, y).r
			var c := Color(0.90, 0.66, 0.29).lerp(Color(0.80, 0.50, 0.18), smoothstep(0.30, 0.55, h))
			kuva.set_pixel(x, y, c.lerp(Color(0.47, 0.23, 0.075), smoothstep(0.56, 0.74, h)))
	kuva.generate_mipmaps()
	m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(kuva)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.5
	Lukko.aseta(_aineet, "lettupinta", m)
	return m


## Lautanen: matala posliinilautanen, sininen reunaraita. Säde 0,15, ruoka-alue säteellä 0,122 korkeudella 0,020.
static func lettulautanen() -> Node3D:
	var n := Node3D.new()
	_osa(n, "lettulautanen", func(m: Muoto) -> void:
		var valk := _maali(Color(0.90, 0.90, 0.87), 0.18)
		var sini := _maali(Color(0.13, 0.26, 0.55), 0.2)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.004), Vector2(0.072, 0.004), Vector2(0.076, 0.0), Vector2(0.082, 0.0), Vector2(0.086, 0.005), Vector2(0.124, 0.0150), Vector2(0.1480, 0.0238), Vector2(0.1500, 0.0252),
			Vector2(0.1485, 0.0264), Vector2(0.1465, 0.0262), Vector2(0.1270, 0.0203), Vector2(0.1220, 0.0200), Vector2(0, 0.0200)], valk, 48)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.1420, 0.0240), Vector2(0.1462, 0.0252), Vector2(0.1462, 0.0264), Vector2(0.1420, 0.0252), Vector2(0.1420, 0.0240)], sini, 48))
	return n


## Kermavaahtopursotus (kierteinen tähtityllan nokare) ja hillotilkka mansikoineen letun päällä: origo letun pinnassa.
static func kermanokare() -> Node3D:
	var n := Node3D.new()
	_osa(n, "kermanokare", func(m: Muoto) -> void:
		var kerma := _maali(Color(0.94, 0.92, 0.86), 0.55)
		var hillo := _maali(Color(0.42, 0.012, 0.022), 0.12)
		var o := []
		for i in 31:
			var t := i / 30.0
			var r := 0.043 * pow(1.0 - t, 0.62) * (1.0 + 0.10 * sin(t * TAU * 2.5 + 0.4)) + 0.0003
			var rengas := PackedVector3Array()
			for j in 64:
				var u := TAU * j / 64.0
				var rr := r * (1.0 + 0.11 * (1.0 - t) * cos(u * 8.0 + t * 9.0))
				rengas.append(Vector3(cos(u) * rr + 0.004 * t * t * t, -0.002 + 0.058 * t, sin(u) * rr))
			o.append(rengas)
		m.loft(o, kerma, true, 89.0)
		# Hillo valuu nokareen viereltä: matala kiiltävä läikkä ja kolme mansikan palaa.
		var h := []
		for q: Array in [[1.0, -0.002], [0.99, 0.0012], [0.90, 0.0034], [0.62, 0.0050], [0.25, 0.0056], [0.02, 0.0057]]:
			var rengas := PackedVector3Array()
			for j in 32:
				var u := TAU * j / 32.0
				var rr := 0.033 * float(q[0]) * (1.0 + 0.16 * sin(u * 2.0 + 0.7) + 0.09 * sin(u * 5.0))
				rengas.append(Vector3(0.055 + cos(u) * rr, q[1], 0.030 + sin(u) * rr))
			h.append(rengas)
		m.loft(h, hillo, true, 60.0)
		for q: Array in [[0.047, 0.022, 0.0105], [0.066, 0.034, 0.0090], [0.050, 0.046, 0.0075]]:
			var r: float = q[2]
			m.sorvi(Vector3(q[0], 0.0025, q[1]), Vector3(0.25, 1.0, -0.15), [Vector2(0, 0), Vector2(r * 0.7, 0.0004), Vector2(r, r * 0.45), Vector2(r * 0.85, r * 0.95), Vector2(r * 0.45, r * 1.3), Vector2(0, r * 1.42)], hillo, 16, 60.0))
	return n


## Hillopurkki: lasipurkki täynnä mansikkahilloa, paperietiketti (+Z) ja ruutukuvioinen peltikansi. Korkeus 0,105, säde 0,037.
static func hillopurkki() -> Node3D:
	var n := Node3D.new()
	_osa(n, "hillopurkki", func(m: Muoto) -> void:
		var hillo := _maali(Color(0.36, 0.010, 0.018), 0.08)
		var lasi := _maali(Color(0.60, 0.68, 0.66), 0.06)
		var paperi := _maali(Color(0.88, 0.84, 0.72), 0.8)
		var teksti := _maali(Color(0.50, 0.03, 0.05), 0.7)
		var valk := _maali(Color(0.90, 0.89, 0.85), 0.35)
		var puna := _maali(Color(0.66, 0.05, 0.07), 0.35)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.003), Vector2(0.026, 0.002), Vector2(0.031, 0.0), Vector2(0.0350, 0.0025), Vector2(0.0368, 0.0075)], lasi, 36)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0368, 0.0075), Vector2(0.0370, 0.012), Vector2(0.0370, 0.070), Vector2(0.0360, 0.076), Vector2(0.0335, 0.081)], hillo, 36)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0335, 0.081), Vector2(0.0318, 0.0835), Vector2(0.0316, 0.0890)], lasi, 36)
		# Kansi: rullattu alareuna, sivussa 24 ruutua, päällä renkaat ja painettu keskus.
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0316, 0.0870), Vector2(0.0345, 0.0866), Vector2(0.0352, 0.0876), Vector2(0.0348, 0.0888), Vector2(0.0342, 0.0892)], valk, 36)
		for j in 24:
			for rivi in 2:
				var u0 := TAU * j / 24.0
				var u1 := TAU * (j + 1) / 24.0
				var y0 := 0.0892 + rivi * 0.0058
				var g := []
				for y: float in [y0, y0 + 0.0058]:
					g.append(PackedVector3Array([Vector3(sin(u0) * 0.0342, y, cos(u0) * 0.0342), Vector3(sin(u1) * 0.0342, y, cos(u1) * 0.0342)]))
				m.avoin(g, puna if (j + rivi) % 2 == 0 else valk, Vector3(sin((u0 + u1) / 2.0), 0, cos((u0 + u1) / 2.0)))
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0996), Vector2(0.0330, 0.0996), Vector2(0.0342, 0.1007), Vector2(0.0332, 0.1024), Vector2(0.0300, 0.1028), Vector2(0.0240, 0.1026), Vector2(0.0225, 0.1016), Vector2(0, 0.1018)], puna, 36)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0255, 0.1020), Vector2(0.0295, 0.1020), Vector2(0.0295, 0.1031), Vector2(0.0255, 0.1030), Vector2(0.0255, 0.1020)], valk, 36)
		# Etiketti kiertää purkin etupuolen (150 astetta).
		var e := []
		for y: float in [0.020, 0.062]:
			var rivi := PackedVector3Array()
			for j in 21:
				var u := deg_to_rad(-75.0 + 7.5 * j)
				rivi.append(Vector3(sin(u) * 0.0373, y, cos(u) * 0.0373))
			e.append(rivi)
		m.avoin(e, paperi, Vector3(0, 0, 1))
		kaariteksti(m, "MANSIKKA", 0.0085, 0.0375, 0.044, 0.0, teksti, 0.85)
		kaariteksti(m, "HILLO", 0.0085, 0.0375, 0.031, 0.0, teksti, 0.95)
		kaariteksti(m, "KOTITEKOINEN 1995", 0.0034, 0.0375, 0.0235, 0.0, teksti))
	return n


# --- Kahvipöytä, setelit ja tynnyri (V-945) ------------------------------------------------------------------------

## Posliininen kahvikuppi aluslautasella (juuri lautasen alla, h n. 0,076): ohut huuli, koristeraita, korva +X ja lusikka lautasella.
static func kahvikuppi(kahvia := true, raita := Color(0.16, 0.28, 0.58)) -> Node3D:
	var n := Node3D.new()
	_osa(n, "kahvikuppi%s/%s" % [kahvia, raita.to_html()], func(m: Muoto) -> void:
		var posliini := _maali(Color(0.93, 0.92, 0.87), 0.14)
		var sini := _maali(raita, 0.2)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0022), Vector2(0.0260, 0.0022), Vector2(0.0275, 0.0), Vector2(0.0300, 0.0), Vector2(0.0320, 0.0030), Vector2(0.0520, 0.0062), Vector2(0.0715, 0.0125), Vector2(0.0735, 0.0142),
			Vector2(0.0725, 0.0152), Vector2(0.0510, 0.0088), Vector2(0.0300, 0.0056), Vector2(0.0240, 0.0048), Vector2(0, 0.0048)], posliini, 44, 60.0)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0665, 0.01355), Vector2(0.0705, 0.01510), Vector2(0.0705, 0.01530), Vector2(0.0665, 0.01375)], sini, 44, 60.0)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0060), Vector2(0.0200, 0.0060), Vector2(0.0205, 0.0050), Vector2(0.0225, 0.0050), Vector2(0.0235, 0.0085), Vector2(0.0300, 0.0160), Vector2(0.0365, 0.0320), Vector2(0.0395, 0.0520), Vector2(0.0408, 0.0740), Vector2(0.0412, 0.0758),
			Vector2(0.0402, 0.0764), Vector2(0.0394, 0.0750), Vector2(0.0382, 0.0540), Vector2(0.0350, 0.0330), Vector2(0.0285, 0.0180), Vector2(0.0180, 0.0110), Vector2(0, 0.0105)], posliini, 44, 60.0)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0402, 0.0660), Vector2(0.0405, 0.0660), Vector2(0.0409, 0.0705), Vector2(0.0405, 0.0705)], sini, 44, 60.0)
		if kahvia:
			m.kansi(Muoto.soikio(Vector3(0, 0.0640, 0), Vector3(0.0389, 0, 0), Vector3(0, 0, 0.0389), 36), Vector3.UP, _maali(Color(0.20, 0.10, 0.045), 0.25))
			m.kansi(Muoto.soikio(Vector3(0, 0.0642, 0), Vector3(0.0368, 0, 0), Vector3(0, 0, 0.0368), 36), Vector3.UP, _maali(Color(0.045, 0.020, 0.010), 0.05))
		m.putki([Vector3(0.0385, 0.0660, 0), Vector3(0.0500, 0.0680, 0), Vector3(0.0600, 0.0590, 0), Vector3(0.0585, 0.0430, 0), Vector3(0.0470, 0.0330, 0), Vector3(0.0350, 0.0300, 0)], 0.0030, posliini, 10, 6)
		var teras := _metalli(Color(0.80, 0.81, 0.83), 0.18)
		m.putki([Vector3(-0.030, 0.0125, 0.0480), Vector3(0.000, 0.0145, 0.0530), Vector3(0.040, 0.0185, 0.0545), Vector3(0.068, 0.0215, 0.0530)], 0.0014, teras, 8, 4)
		m.loft([Muoto.soikio(Vector3(-0.0560, 0.0125, 0.0420), Vector3(0.0010, 0, -0.003), Vector3(0, 0.0004, 0), 14), Muoto.soikio(Vector3(-0.0500, 0.0112, 0.0435), Vector3(0.0018, 0, -0.0085), Vector3(0, 0.0007, 0), 14),
			Muoto.soikio(Vector3(-0.0400, 0.0110, 0.0460), Vector3(0.0020, 0, -0.0090), Vector3(0, 0.0007, 0), 14), Muoto.soikio(Vector3(-0.0300, 0.0125, 0.0480), Vector3(0.0004, 0, -0.0024), Vector3(0, 0.0010, 0), 14)], teras, true, 60.0))
	return n


## Leivoslautanen (juuri pohjassa, säde r): loiva reuna ja koristeraita.
static func leivoslautanen(r := 0.13, raita := Color(0.16, 0.28, 0.58)) -> Node3D:
	var n := Node3D.new()
	_osa(n, "leivoslautanen%.2f" % r, func(m: Muoto) -> void:
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0025), Vector2(r * 0.50, 0.0025), Vector2(r * 0.52, 0.0), Vector2(r * 0.57, 0.0), Vector2(r * 0.66, 0.0050), Vector2(r * 0.985, 0.0165), Vector2(r, 0.0185), Vector2(r * 0.985, 0.0200), Vector2(r * 0.65, 0.0090), Vector2(r * 0.58, 0.0065), Vector2(0, 0.0065)],
			_maali(Color(0.93, 0.92, 0.87), 0.14), 48, 60.0)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r * 0.915, 0.01775), Vector2(r * 0.955, 0.01905), Vector2(r * 0.955, 0.01930), Vector2(r * 0.915, 0.01800)], _maali(raita, 0.2), 48, 60.0))
	return n


## Pulla (halkaisija n. 8 cm): kiiltävä ruskea kuori, vaalea alareuna ja raesokeria päällä.
static func pulla(siemen := 0) -> Node3D:
	var n := Node3D.new()
	_osa(n, "pulla%d" % (siemen % 3), func(m: Muoto) -> void:
		var kuori := _maali(Color(0.60, 0.33, 0.12), 0.35)
		var renkaat := []
		for q: Array in [[0.0, 0.80], [0.004, 0.94], [0.012, 1.0], [0.020, 0.98], [0.030, 0.86], [0.038, 0.62], [0.043, 0.32], [0.0445, 0.06]]:
			var r := PackedVector3Array()
			for k in 28:
				var a := TAU * k / 28.0
				var s: float = 0.040 * q[1] * (1.0 + 0.030 * sin(a * 2.0 + siemen * 1.7) + 0.012 * sin(a * 5.0 + siemen))
				r.append(Vector3(cos(a) * s, q[0], sin(a) * s))
			renkaat.append(r)
		m.loft(renkaat.slice(0, 3), _maali(Color(0.80, 0.58, 0.30), 0.7), true, 70.0)
		m.loft(renkaat.slice(2), kuori, true, 70.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + siemen % 3
		var sokeri := _maali(Color(0.95, 0.94, 0.90), 0.4)
		for i in 34:
			var a := rng.randf() * TAU
			var u := sqrt(rng.randf()) * 0.80
			var y := 0.0445 - 0.0165 * u * u - 0.0035 * pow(u, 6.0)
			var p := Vector3(cos(a) * u * 0.0345, y, sin(a) * u * 0.0345)
			var k := rng.randf_range(0.0011, 0.0019)
			m.loft([PackedVector3Array([p + Vector3(-k, -k, -k), p + Vector3(k, -k, -k), p + Vector3(k, k, -k), p + Vector3(-k, k, -k)]), PackedVector3Array([p + Vector3(-k, -k, k), p + Vector3(k, -k, k), p + Vector3(k, k, k), p + Vector3(-k, k, k)])], sokeri, true, 20.0))
	return n


## Setelinippu (142 x 69 x 11 mm, juuri alapinnassa): vihertävät markat, reunassa arkkien raidat ja pankin paperivyö.
static func setelinippu(vari := Color(0.42, 0.52, 0.42)) -> Node3D:
	var n := Node3D.new()
	_osa(n, "setelinippu%s" % vari.to_html(), func(m: Muoto) -> void:
		var paperi := _maali(vari, 0.85)
		var syrja := Color(0.72, 0.72, 0.64).lerp(vari, 0.25)  # arkkien reunat: hento raita, joka ei rakeistu kaukaa
		var reuna := [_maali(syrja, 0.9), _maali(syrja.darkened(0.07), 0.9)]
		var pala := func(p: Vector3, k: Vector3, mat: Material) -> void:
			var h := k / 2.0
			m.loft([PackedVector3Array([p + Vector3(-h.x, -h.y, -h.z), p + Vector3(h.x, -h.y, -h.z), p + Vector3(h.x, h.y, -h.z), p + Vector3(-h.x, h.y, -h.z)]), PackedVector3Array([p + Vector3(-h.x, -h.y, h.z), p + Vector3(h.x, -h.y, h.z), p + Vector3(h.x, h.y, h.z), p + Vector3(-h.x, h.y, h.z)])], mat, true, 20.0)
		for k in 4:
			pala.call(Vector3(0, 0.0014 + k * 0.0027, 0), Vector3(0.142, 0.0027, 0.069), reuna[k % 2])
		var y := 0.0112
		pala.call(Vector3(0, y, 0), Vector3(0.142, 0.0003, 0.069), _maali(Color(0.83, 0.82, 0.74), 0.85))  # valkoinen reunus
		pala.call(Vector3(0, y + 0.0003, 0), Vector3(0.132, 0.0003, 0.059), paperi)
		pala.call(Vector3(0.040, y + 0.0006, 0), Vector3(0.034, 0.0003, 0.047), _maali(vari.darkened(0.35), 0.85))  # muotokuvan kenttä
		m.kansi(Muoto.soikio(Vector3(0.040, y + 0.0009, 0.002), Vector3(0.0105, 0, 0), Vector3(0, 0, 0.0150), 22), Vector3.UP, _maali(vari.lightened(0.35), 0.85))
		var o := m.tf
		m.tf = o * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)
		tasoteksti(m, "100", 0.0130, Vector3(-0.044, -0.018, y + 0.0007), _maali(vari.darkened(0.45), 0.85))
		m.tf = o
		pala.call(Vector3(-0.004, 0.0060, 0), Vector3(0.030, 0.0134, 0.0702), _maali(Color(0.86, 0.80, 0.62), 0.9)))  # vyö
	return n


## Peltinen öljytynnyri pystyssä (juuri pohjassa): pohja- ja kansivanne, kaksi vierintävannetta, painunut kansi tulppineen ja ruostetta.
static func peltitynnyri(vari := Color(0.18, 0.32, 0.25), r := 0.235, h := 0.66) -> Node3D:
	var n := Node3D.new()
	_osa(n, "peltitynnyri%s/%.3f/%.3f" % [vari.to_html(), r, h], func(m: Muoto) -> void:
		var maali := _maali(vari, 0.45)
		var ruoste := _maali(Color(0.30, 0.14, 0.07), 0.95)
		var prof := [Vector2(0, 0.012), Vector2(r - 0.008, 0.012), Vector2(r - 0.004, 0.0), Vector2(r + 0.004, 0.0), Vector2(r + 0.006, 0.006), Vector2(r + 0.004, 0.014), Vector2(r, 0.020)]
		for y0: float in [h * 0.345, h * 0.655]:
			for q: Array in [[-0.024, 0.0], [-0.014, 0.003], [-0.006, 0.0095], [0.0, 0.0115], [0.006, 0.0095], [0.014, 0.003], [0.024, 0.0]]:
				prof.append(Vector2(r + q[1], y0 + q[0]))
		prof.append_array([Vector2(r, h - 0.020), Vector2(r + 0.004, h - 0.014), Vector2(r + 0.006, h - 0.006), Vector2(r + 0.004, h), Vector2(r - 0.004, h), Vector2(r - 0.007, h - 0.014), Vector2(0, h - 0.014)])
		m.sorvi(Vector3.ZERO, Vector3.UP, prof, maali, 48, 35.0)
		for q: Array in [[0.62, 0.030], [-0.60, 0.019]]:  # täyttö- ja ilmatulppa
			m.sorvi(Vector3(r * q[0], h - 0.014, r * 0.15), Vector3.UP, [Vector2(0, 0), Vector2(q[1], 0), Vector2(q[1], 0.007), Vector2(q[1] * 0.85, 0.009), Vector2(q[1] * 0.80, 0.005), Vector2(0, 0.005)], _metalli(Color(0.52, 0.52, 0.52), 0.5), 24)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(vari.to_html())
		for i in 26:  # ruostelaikut vanteiden ja reunojen kohdalla
			var a := rng.randf() * TAU
			var y: float = [0.024, h * 0.345, h * 0.655, h - 0.024][i % 4] + rng.randf_range(-0.014, 0.014) * (1.0 if i % 4 in [0, 3] else 0.5)
			var rr := r + (0.0008 if i % 4 in [0, 3] else 0.0122)
			var w := rng.randf_range(0.010, 0.034) / r
			var k := rng.randf_range(0.004, 0.010)
			var piiri := []
			for j in 7:
				var t := j / 6.0 * 2.0 - 1.0
				var kk := k * sqrt(maxf(0.0, 1.0 - t * t)) * (1.0 + 0.4 * sin(j * 2.3 + i))
				piiri.append(PackedVector3Array([Vector3(cos(a + t * w) * rr, y - kk, sin(a + t * w) * rr), Vector3(cos(a + t * w) * rr, y + kk * 0.8, sin(a + t * w) * rr)]))
			m.avoin(piiri, ruoste, Vector3(cos(a), 0, sin(a)), 60.0))
	return n
