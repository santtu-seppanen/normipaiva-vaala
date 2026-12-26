extends RefCounted
## 16 mm:n filmin teippipuristin (giljotiinimalli), filminauha ja projektoripöydän tavarat. Käyttäjät: kino_kalevala_interior.gd (pöytä)
## ja kino_liimaus_game.gd (peli). Esikuva: italialainen CIR-puristin (hopeanharmaa vasaralakattu valurunko, musta kaareva kahva takana
## olevalla akselilla, teippirulla haarukassa edessä, kohdistustapit) ja museoiden filmileikkurit, ks. docs/tekijanoikeudet.md.
## Puristimen kehys: origo on liitoskohta filmiuran pohjalla, +X filmin suunta oikealle, +Y ylös, +Z käyttäjään.

const B := preload("res://scripts/build.gd")
const Keikka := preload("res://scripts/keikkakamat.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const Tarvike := preload("res://scripts/perhotarvikkeet.gd")

const LEV := 0.016  # filmin leveys
const JAKO := 0.00762  # reikäväli = kuvaruudun pituus
const REIKA_Z := 0.00615  # reikärivin etäisyys keskeltä
const TAPIT := [-2.5, -1.5, 1.5, 2.5]  # kohdistustapit (reikävälejä liitoksesta); teipin alla on rei'ityksen vastinreiät ±0,5
const URA := 0.0088  # uran puolileveys
const RUNKO := Vector2(0.074, -0.052)  # rungon puolileveys ja takareuna
const KORKEUS := 0.046  # filmiuran pohja pöydästä
const RULLA := Vector3(0.0, -0.004, 0.090)  # teippirullan keskikohta
const RULLA_R := 0.0205
const TEIPPI := 0.019  # teipin leveys (filmin suunnassa)
const HUULI := Vector3(0.0, 0.0052, 0.0265)  # hammastettu huuli, jossa teipin pää odottaa
const NAPPI := Vector3(0.031, 0.0085, 0.0195)  # terän painikkeen pinta
const AKSELI := Vector3(0.0, 0.013, -0.040)  # kahvan akseli
const KAHVA_AUKI := -1.15  # rad
const KAHVA_PAA := Vector3(0.0, 0.040, 0.142)  # kahvan pään ote akselista (kahva alhaalla)

const VALU := Color(0.50, 0.52, 0.53)
const TERAS := Color(0.70, 0.71, 0.73)
const MUSTA := Color(0.035, 0.035, 0.04)

static var _vasara: StandardMaterial3D


## Vasaralakka: hopeanharmaa pinta, jossa on pieniä kuoppia.
static func vasaralakka() -> StandardMaterial3D:
	if _vasara == null:
		var kohina := FastNoiseLite.new()
		kohina.noise_type = FastNoiseLite.TYPE_CELLULAR
		kohina.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_DIV
		kohina.frequency = 0.075
		kohina.fractal_type = FastNoiseLite.FRACTAL_NONE
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.as_normal_map = true
		t.bump_strength = 3.0
		t.noise = kohina
		_vasara = StandardMaterial3D.new()
		_vasara.albedo_color = VALU
		_vasara.metallic = 0.55
		_vasara.roughness = 0.48
		_vasara.normal_enabled = true
		_vasara.normal_texture = t
		_vasara.normal_scale = 0.38
		_vasara.uv1_triplanar = true
		_vasara.uv1_scale = Vector3.ONE * 26.0
	return _vasara


static func _aine(c: Color, karheus := 0.5, metalli := 0.0) -> StandardMaterial3D:
	return Keikka.aine(c, karheus, metalli)


static func _levy(p: Node3D, pts: Array, y0: float, y1: float, a: Material, viiste := 0.0015) -> MeshInstance3D:
	return Tarvike._osa(p, Moottori.levy(PackedVector2Array(pts), y0, y1, viiste), Vector3.ZERO, a)


static func _suora(p: Node3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, a: Material, viiste := 0.001) -> MeshInstance3D:
	return _levy(p, [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)], y0, y1, a, viiste)


## Puristin. Metat: "kahva" (rotation.x: 0 = alhaalla, KAHVA_AUKI = auki), "tera" (y 0 = piilossa, 0.010 = ylhäällä), "painike"
## (y painuu 0.003), "rulla" (pyörii X:n ympäri).
static func puristin() -> Node3D:
	var n := Node3D.new()
	n.name = "Filmipuristin"
	var lakka := vasaralakka()
	var teras := _aine(TERAS, 0.24, 0.95)
	var musta := _aine(MUSTA, 0.42)
	var kumi := _aine(Color(0.03, 0.03, 0.03), 0.9)
	var kx := RUNKO.x
	# Valurunko: laatikko, joka kapenee edessä teippirullan haarukaksi. Alareuna jatkuu jalkoina.
	# Kolme kuperaa levyä limittäin: koverassa muodossa viisteen kolmiot jättivät kulmiin reiät.
	for l: Array in [[RUNKO.y, kx, 0.030, kx, 0.034, 0.046], [0.018, 0.046, 0.033, 0.046, 0.046, 0.030], [0.034, 0.030, 0.045, 0.030, 0.062, 0.024]]:
		_levy(n, [Vector2(-l[1], l[0]), Vector2(l[1], l[0]), Vector2(l[3], l[2]), Vector2(l[5], l[4]), Vector2(-l[5], l[4]), Vector2(-l[3], l[2])],
			-KORKEUS + 0.006, -0.0022, lakka, 0.003)
	for s: float in [-1.0, 1.0]:
		_levy(n, [Vector2(s * 0.0135, 0.058), Vector2(s * 0.024, 0.058), Vector2(s * 0.0205, 0.116), Vector2(s * 0.0135, 0.116)], -KORKEUS + 0.006, -0.012, lakka, 0.0018)
		_levy(n, [Vector2(s * 0.0135, 0.078), Vector2(s * 0.0225, 0.078), Vector2(s * 0.0212, 0.101), Vector2(s * 0.0135, 0.101)], -0.014, 0.003, lakka, 0.002)  # rullan laakeri
		for z: float in [-0.042, 0.020]:
			Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.007, 0), Vector2(0.008, 0.002), Vector2(0.007, 0.0065), Vector2(0, 0.0065)], Vector3(s * 0.062, -KORKEUS, z), Vector3.UP, kumi, 16)
	_levy(n, [Vector2(-0.0205, 0.108), Vector2(0.0205, 0.108), Vector2(0.0195, 0.118), Vector2(-0.0195, 0.118)], -KORKEUS + 0.006, -0.012, lakka, 0.0018)
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.006, 0), Vector2(0.007, 0.002), Vector2(0.006, 0.0065), Vector2(0, 0.0065)], Vector3(0, -KORKEUS, 0.111), Vector3.UP, kumi, 16)
	# Kansi kahtena puolena filmiuran molemmin puolin, uran pohja ja reunalistat terästä. Terän rako liitoksen kohdalla.
	_suora(n, -kx + 0.001, kx - 0.001, RUNKO.y + 0.001, -URA - 0.0012, -0.004, 0.0016, lakka, 0.0014)
	_suora(n, -kx + 0.001, kx - 0.001, URA + 0.0012, 0.0295, -0.004, 0.0016, lakka, 0.0014)
	for s: float in [-1.0, 1.0]:
		_suora(n, s * 0.0005, s * (kx + 0.004), -URA, URA, -0.0045, -0.0001, teras, 0.0003)
		_suora(n, -kx - 0.004, kx + 0.004, s * URA, s * (URA + 0.0016), -0.0045, 0.0019, teras, 0.0003)
		_suora(n, s * (kx - 0.001), s * (kx + 0.004), -0.018, 0.018, -0.020, -0.0045, teras, 0.0008)  # päätylevy
		for r: float in [-0.013, 0.013]:
			Tarvike._osa(n, B.cyl(0.0021, 0.0021, 0.0014, 12), Vector3(s * (kx + 0.0044), -0.012, r), _aine(Color(0.4, 0.4, 0.42), 0.35, 0.9), Basis(Vector3.BACK, PI / 2.0))
	Tarvike._osa(n, B.boxm(Vector3(0.0012, 0.004, 0.019)), Vector3(0, -0.0045, 0), _aine(Color(0.02, 0.02, 0.02), 0.9))
	for t: float in TAPIT:
		for sz: float in [-1.0, 1.0]:
			Moottori.sorvi(n, [Vector2(0.00058, -0.001), Vector2(0.00058, 0.0011), Vector2(0.00035, 0.0017), Vector2(0, 0.0018)], Vector3(t * JAKO, 0, sz * REIKA_Z), Vector3.UP, teras, 10)
	for t: float in [-0.5, 0.5]:  # rei'ittimen vastinreiät
		for sz: float in [-1.0, 1.0]:
			Tarvike._osa(n, B.cyl(0.0009, 0.0009, 0.0003, 12), Vector3(t * JAKO, -0.0001, sz * REIKA_Z), _aine(Color(0.02, 0.02, 0.02), 0.9))
	# Teipin huuli: hammastettu teräsliuska.
	var hampaat := [Vector2(-0.0105, 0.0245), Vector2(0.0105, 0.0245)]
	for i in 15:
		var hx := lerpf(0.0105, -0.0105, i / 14.0)
		hampaat.append(Vector2(hx, 0.0282 if i % 2 == 0 else 0.0272))
	_levy(n, hampaat, 0.0016, 0.0050, teras, 0.0002)
	# Säätöruuvit rungon etukulmissa (kohdistustappien siirto).
	Tarvike._nuppi(n, Vector3(-0.058, -0.016, 0.0295), Vector3(0, 0, 1), 0.0062, 0.013, teras)
	Tarvike._nuppi(n, Vector3(0.058, -0.016, 0.0295), Vector3(0, 0, 1), 0.0062, 0.013, teras)
	# Kahvan laakeripukit ja akseli.
	for s: float in [-1.0, 1.0]:
		Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0105, 0), Vector2(0.0098, 0.013), Vector2(0.0098, 0.018), Vector2(0.0085, 0.0205), Vector2(0, 0.0212)], Vector3(s * 0.0265, 0.0008, AKSELI.z), Vector3.UP, lakka, 24)
	Tarvike._osa(n, B.cyl(0.003, 0.003, 0.074, 14), AKSELI, teras, Basis(Vector3.BACK, PI / 2.0))
	Tarvike._nuppi(n, Vector3(0.0365, AKSELI.y, AKSELI.z), Vector3.RIGHT, 0.0078, 0.012, musta)
	# Palautusjouset akselin ympärillä.
	for s: float in [-1.0, 1.0]:
		var jousi := []
		for i in 41:
			var w := TAU * i / 8.0
			jousi.append(AKSELI + Vector3(s * (0.0112 + 0.0045 * i / 40.0), sin(w) * 0.0052, cos(w) * 0.0052))
		Tarvike._lanka(n, jousi, 0.00055, 0.00055, _aine(Color(0.25, 0.25, 0.27), 0.35, 0.9), 6, 1)
	# Pieni kilpi takakannessa.
	var kilpi := B.sign_plate(n, "FILMILIITIN 16", Color(0.08, 0.08, 0.09), Color(0.85, 0.85, 0.82), 0.3, 44)
	kilpi.scale = Vector3.ONE * 0.026
	kilpi.position = Vector3(0.050, 0.0022, -0.030)
	kilpi.rotation_degrees.x = -90
	# Liikkuvat osat
	var tera := Node3D.new()
	Tarvike._osa(tera, B.boxm(Vector3(0.0005, 0.011, 0.0175)), Vector3(0, -0.0065, 0), _aine(Color(0.85, 0.86, 0.88), 0.12, 0.98))
	var painike := Node3D.new()
	painike.position = NAPPI
	Moottori.sorvi(painike, [Vector2(0.0030, -0.0075), Vector2(0.0030, -0.0028), Vector2(0.0068, -0.0026), Vector2(0.0072, -0.0012), Vector2(0.0060, -0.0002), Vector2(0, 0.0)], Vector3.ZERO, Vector3.UP, musta, 24)
	Moottori.sorvi(n, [Vector2(0.0036, 0.0), Vector2(0.0074, 0.0), Vector2(0.0074, 0.0012), Vector2(0.0036, 0.0014)], Vector3(NAPPI.x, 0.0014, NAPPI.z), Vector3.UP, teras, 24)
	var rulla := teippirulla()
	rulla.position = RULLA
	var kahva := _kahva(lakka, teras, musta)
	kahva.position = AKSELI
	kahva.rotation.x = KAHVA_AUKI
	for o: Array in [["tera", tera], ["painike", painike], ["rulla", rulla], ["kahva", kahva]]:
		(o[1] as Node3D).set_meta("liikkuu", true)
		n.add_child(o[1])
		n.set_meta(o[0], o[1])
	# Rullan akseli ja nuppi oikealla.
	Tarvike._osa(n, B.cyl(0.0022, 0.0022, 0.046, 12), RULLA + Vector3(0.002, 0, 0), teras, Basis(Vector3.BACK, PI / 2.0))
	Tarvike._nuppi(n, RULLA + Vector3(0.0225, 0, 0), Vector3.RIGHT, 0.0095, 0.013, musta)
	Keikka.tiivista(n)
	return n


## Kahva akselin kehyksessä (alhaalla: -Z akselista poispäin on takana, +Z käyttäjään): valettu varsi, puristinpää terineen ja
## rei'ittimineen sekä pitkä musta kaareva vipu.
static func _kahva(lakka: Material, teras: Material, musta: Material) -> Node3D:
	var k := Node3D.new()
	var y0 := -AKSELI.y  # uran pohja tässä kehyksessä
	var z0 := -AKSELI.z  # liitoskohta
	for s: float in [-1.0, 1.0]:  # korvat akselilla
		Moottori.sorvi(k, [Vector2(0.0032, 0), Vector2(0.0078, 0), Vector2(0.0078, 0.0065), Vector2(0.0032, 0.0065)], Vector3(s * 0.0105 - 0.00325, 0, 0), Vector3.RIGHT, lakka, 20)
	# Pää: valettu lohko filmin yllä, alla teräslevy, leikkuuterät filmin reunoilla ja neljä rei'itystappia.
	_suora(k, -0.0125, 0.0125, 0.004, z0 + 0.0125, y0 + 0.0075, 0.0085, lakka, 0.0022)
	_suora(k, -0.0118, 0.0118, z0 - 0.0112, z0 + 0.0112, y0 + 0.0028, y0 + 0.0078, teras, 0.0004)
	for s: float in [-1.0, 1.0]:
		Tarvike._osa(k, B.boxm(Vector3(0.0225, 0.0032, 0.0006)), Vector3(0, y0 + 0.0024, z0 + s * 0.0084), _aine(Color(0.85, 0.86, 0.88), 0.12, 0.98))
		for t: float in [-0.5, 0.5]:
			Tarvike._osa(k, B.cyl(0.0007, 0.0007, 0.0034, 10), Vector3(t * JAKO, y0 + 0.0018, z0 + s * REIKA_Z), teras)
	# Vipu: litteä, kaareva ja päästä leveä, muovipinta.
	var reitti := [Vector3(0, 0.0075, 0.006), Vector3(0, 0.0125, 0.026), Vector3(0, 0.0165, 0.050), Vector3(0, 0.0240, 0.078), Vector3(0, 0.0345, 0.108), Vector3(0, 0.0405, 0.135), Vector3(0, 0.0410, 0.158)]
	var levyt := [0.0105, 0.0105, 0.0100, 0.0092, 0.0098, 0.0112, 0.0105]
	Tarvike._osa(k, _vipu(reitti, levyt, 0.0042), Vector3.ZERO, musta)
	return k


## Pyöristetty litteä tanko polkua pitkin (yz-taso): leveydet lev (puolikas) ja paksuus t (puolikas).
static func _vipu(reitti: Array, lev: Array, t: float) -> ArrayMesh:
	var p := []
	var w := []
	for i in reitti.size() - 1:
		for j in 6:
			var u := j / 6.0
			p.append((reitti[i] as Vector3).cubic_interpolate(reitti[i + 1], reitti[maxi(i - 1, 0)], reitti[mini(i + 2, reitti.size() - 1)], u))
			w.append(lerpf(lev[i], lev[i + 1], u))
	p.append(reitti[-1])
	w.append(lev[-1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sivut := 20
	var kehat := []
	for i in p.size():
		var d: Vector3 = ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
		var ylos := d.cross(Vector3.RIGHT).normalized()
		if ylos.y < 0.0:
			ylos = -ylos
		var paa := minf(1.0, minf(i, p.size() - 1 - i) / 2.0 * 0.45 + 0.55)  # päät pyöristyvät
		var r := []
		for k in sivut:
			var a := TAU * k / sivut
			var c := Vector2(cos(a), sin(a))
			var sup := Vector2(signf(c.x) * pow(absf(c.x), 0.55), signf(c.y) * pow(absf(c.y), 0.7))  # superellipsi
			r.append([(p[i] as Vector3) + Vector3.RIGHT * sup.x * float(w[i]) * paa + ylos * sup.y * t * paa,
				(Vector3.RIGHT * c.x / float(w[i]) + ylos * c.y / t).normalized()])
		kehat.append(r)
	for i in kehat.size() - 1:
		for k in sivut:
			var k2 := (k + 1) % sivut
			var q := [kehat[i][k], kehat[i][k2], kehat[i + 1][k2], kehat[i + 1][k]]
			for m: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[m][1])
				st.add_vertex(q[m][0])
	for paa: int in [0, kehat.size() - 1]:
		var nn: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).normalized() * (-1.0 if paa == 0 else 1.0)
		for k in sivut:
			var a: Array = [p[paa], kehat[paa][k][0], kehat[paa][(k + 1) % sivut][0]]
			if paa == 0:
				a.reverse()
			for v: Vector3 in a:
				st.set_normal(nn)
				st.add_vertex(v)
	var am := st.commit()
	return _kaanna(am)


## Kiertosuunta normaalin mukaan (ks. CLAUDE.md: peilattu geometria kääntää kolmiot).
static func _kaanna(am: ArrayMesh) -> ArrayMesh:
	var o := am.surface_get_arrays(0)
	var v: PackedVector3Array = o[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = o[Mesh.ARRAY_NORMAL]
	for i in range(0, v.size(), 3):
		var g := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
		if g.dot(nn[i] + nn[i + 1] + nn[i + 2]) < 0.0:
			var a := v[i + 1]
			v[i + 1] = v[i + 2]
			v[i + 2] = a
			var b := nn[i + 1]
			nn[i + 1] = nn[i + 2]
			nn[i + 2] = b
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = nn
	var ulos := ArrayMesh.new()
	ulos.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	return ulos


## Teippirulla: kirkas kellertävä liitosteippi pahviholkissa, akseli X.
static func teippirulla() -> Node3D:
	var n := Node3D.new()
	var h := TEIPPI / 2.0
	var kirkas := _aine(Color(0.80, 0.70, 0.42), 0.18)
	Moottori.sorvi(n, [Vector2(0.0125, -h), Vector2(RULLA_R - 0.0004, -h), Vector2(RULLA_R, -h + 0.0004), Vector2(RULLA_R, h - 0.0004), Vector2(RULLA_R - 0.0004, h), Vector2(0.0125, h)], Vector3.ZERO, Vector3.RIGHT, kirkas, 40)
	for r: float in [0.0145, 0.0165, 0.0185]:  # kerrokset kyljessä
		for s: float in [-1.0, 1.0]:
			Moottori.sorvi(n, [Vector2(r, 0), Vector2(r + 0.0003, 0.00012), Vector2(r + 0.0006, 0)], Vector3(s * h, 0, 0), Vector3(s, 0, 0), _aine(Color(0.66, 0.56, 0.32), 0.3), 40)
	Moottori.sorvi(n, [Vector2(0.0100, h), Vector2(0.0100, -h), Vector2(0.0127, -h - 0.0002), Vector2(0.0127, h + 0.0002), Vector2(0.0100, h)], Vector3.ZERO, Vector3.RIGHT, _aine(Color(0.62, 0.47, 0.30), 0.85), 32)
	Moottori.sorvi(n, [Vector2(0.0024, -h), Vector2(0.0100, -h), Vector2(0.0100, h), Vector2(0.0024, h)], Vector3.ZERO, Vector3.RIGHT, _aine(MUSTA, 0.5), 24)
	return n


# --- Filmi ------------------------------------------------------------------------------------------------------------------

## Filminauha polkua pitkin (pisteet nauhan keskilinjalla, kulku kohti +X:ää liitoksessa). UV.x = kaaren pituus (m) alkaen arvosta u0, UV.y = 0..1
## leveyssuunnassa. sivut: leveyssuunta joka pisteessä (yksi arvo = sama kaikille); oikea puoli on sivu x kulku.
static func nauha(polku: PackedVector3Array, u0 := 0.0, sivut := PackedVector3Array([Vector3.BACK]), lev := LEV) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var ta := PackedFloat32Array()  # kulkusuunta: varjostin laskee siitä nauhan leveyssuunnan ja kiertää nauhaa
	var idx := PackedInt32Array()
	var u := u0
	for i in polku.size():
		if i > 0:
			u += polku[i].distance_to(polku[i - 1])
		var d := (polku[mini(i + 1, polku.size() - 1)] - polku[maxi(i - 1, 0)]).normalized()
		var sivu := sivut[mini(i, sivut.size() - 1)]
		var s := (sivu - d * sivu.dot(d)).normalized()
		for k in 2:
			v.append(polku[i] + s * (float(k) - 0.5) * lev)
			nn.append(s.cross(d))
			uv.append(Vector2(u, k))
			ta.append_array([d.x, d.y, d.z, 1.0])
		if i > 0:
			var a := (i - 1) * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = nn
	o[Mesh.ARRAY_TEX_UV] = uv
	o[Mesh.ARRAY_TANGENT] = ta
	o[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	return am


## Filmin reitti puristimen kehyksessä: [[piste, leveyssuunta], ...] kulkusuuntaan (+X) ja liitoskohdan järjestysnumero. Vasen pää tulee
## projektorin etukelalta lamppukotelon ohi, oikea valuu kärryn työntökahvan yli lattialle.
static func reitti(oikea: bool) -> Array:
	var z := Vector3.BACK
	if oikea:
		return [[[Vector3(-0.055, 0, 0), z], [Vector3(-0.025, 0, 0), z], [Vector3.ZERO, z], [Vector3(0.04, 0, 0), z], [Vector3(0.078, 0, 0), z], [Vector3(0.104, -0.004, 0), z], [Vector3(0.122, -0.013, 0), z],
			[Vector3(0.158, -0.044, 0), z], [Vector3(0.198, -0.066, 0), z], [Vector3(0.2175, -0.083, 0), z], [Vector3(0.222, -0.20, 0.004), z], [Vector3(0.216, -0.45, 0.01), z], [Vector3(0.245, -0.74, 0.02), z],
			[Vector3(0.30, -0.86, 0.03), z], [Vector3(0.39, -0.885, 0.04), z]], 2]
	var x := Vector3.RIGHT
	return [[[Vector3(-0.385, 0.60, -0.375), x], [Vector3(-0.300, 0.465, -0.25), Vector3(0.8, 0, 0.6)], [Vector3(-0.182, 0.27, -0.08), Vector3(0.3, 0, 0.95)], [Vector3(-0.106, 0.07, -0.012), z],
		[Vector3(-0.099, 0.018, -0.002), z], [Vector3(-0.078, 0, 0), z], [Vector3(-0.04, 0, 0), z], [Vector3.ZERO, z], [Vector3(0.025, 0, 0), z], [Vector3(0.055, 0, 0), z]], 7]


## Filmin verkko reitistä: UV.x = 0 liitoskohdassa.
static func filmiverkko(r: Array) -> ArrayMesh:
	var jako := 10
	var p := sileaksi(r[0], jako)
	return nauha(p[0], -pituus((p[0] as PackedVector3Array).slice(0, int(r[1]) * jako + 1)), p[1])


## Sileä polku pisteiden läpi: [[piste, leveyssuunta], ...] -> [pisteet, leveyssuunnat].
static func sileaksi(pts: Array, jako := 14) -> Array:
	var v := PackedVector3Array()
	var s := PackedVector3Array()
	for i in pts.size() - 1:
		for j in jako:
			var u := float(j) / jako
			v.append((pts[i][0] as Vector3).cubic_interpolate(pts[i + 1][0], pts[maxi(i - 1, 0)][0], pts[mini(i + 2, pts.size() - 1)][0], u))
			s.append((pts[i][1] as Vector3).lerp(pts[i + 1][1], smoothstep(0.0, 1.0, u)).normalized())
	v.append(pts[-1][0])
	s.append(pts[-1][1])
	return [v, s]


static func pituus(v: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, v.size()):
		l += v[i].distance_to(v[i - 1])
	return l


## Filmin aine: puoli -1 = vasen pää (filmiä on, kun f < leikkaus), +1 = oikea. f = ruutuja alkuperäisestä katkoksesta (+X oikealle).
static func filmiaine(puoli: float, palo: float, siemen: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/filmi16.gdshader")
	m.set_shader_parameter("puoli", puoli)
	m.set_shader_parameter("palo", palo)
	m.set_shader_parameter("siemen", siemen)
	m.set_shader_parameter("siirto", 0.0)
	m.set_shader_parameter("leikkaus", 0.0)
	m.set_shader_parameter("leikattu", 0.0)
	return m


# --- Kärryn tavarat ---------------------------------------------------------------------------------------------------------

## Työvalo: painava jalka, joutsenkaula ja pieni metallikupu; polttimo palaa. Origo jalan pohjassa, kupu osoittaa pisteeseen kohde.
## paa = kuvun juuri.
static func tyovalo(kohde: Vector3, paa: Vector3, teho := 0.5) -> Node3D:
	var n := Node3D.new()
	n.name = "Tyovalo"
	var musta := _aine(Color(0.05, 0.05, 0.055), 0.45, 0.2)
	var kromi := _aine(Color(0.72, 0.72, 0.74), 0.22, 0.95)
	var kupu_vari := _aine(Color(0.16, 0.24, 0.20), 0.35, 0.2)
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.004), Vector2(0.033, 0.014), Vector2(0.012, 0.019), Vector2(0.007, 0.027), Vector2(0, 0.027)], Vector3.ZERO, Vector3.UP, musta, 32)
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0045, 0), Vector2(0.0045, 0.006), Vector2(0.003, 0.009), Vector2(0, 0.009)], Vector3(0.018, 0.0165, 0.012), Vector3.UP, _aine(Color(0.6, 0.12, 0.08), 0.4), 14)
	var d := (kohde - paa).normalized()
	var juuri := paa
	var pts := [Vector3(0, 0.024, 0), Vector3(-paa.x * 0.06, 0.10, -paa.z * 0.06), Vector3(paa.x * 0.12, 0.21, paa.z * 0.12), juuri.lerp(Vector3(0, juuri.y, 0), 0.45) + Vector3(0, 0.035, 0), juuri - d * 0.03, juuri]
	Tarvike._lanka(n, pts, 0.0042, 0.0042, kromi, 10, 10)
	Moottori.sorvi(n, [Vector2(0.008, -0.006), Vector2(0.013, 0.0), Vector2(0.015, 0.016), Vector2(0.027, 0.034), Vector2(0.036, 0.058), Vector2(0.0372, 0.058), Vector2(0.0372, 0.0595), Vector2(0.0345, 0.0595), Vector2(0.026, 0.036), Vector2(0.013, 0.018), Vector2(0, 0.016)], juuri, d, kupu_vari, 36)
	var hehku := StandardMaterial3D.new()
	hehku.albedo_color = Color(1.0, 0.93, 0.78)
	hehku.emission_enabled = true
	hehku.emission = Color(1.0, 0.86, 0.62)
	hehku.emission_energy_multiplier = 3.0
	var pallo := Tarvike._osa(n, B.sphere(0.015, 20), juuri + d * 0.036, hehku)
	pallo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := SpotLight3D.new()
	l.name = "Valo"
	l.position = juuri + d * 0.05
	l.basis = Basis.looking_at(d, Vector3.RIGHT)
	l.light_color = Color(1.0, 0.88, 0.70)
	l.light_energy = teho
	l.light_specular = 0.25  # teräsura ei pala puhki lähikuvassa
	l.spot_range = 1.2
	l.spot_angle = 46.0
	l.spot_angle_attenuation = 0.7
	l.shadow_enabled = true
	l.shadow_bias = 0.01
	l.shadow_normal_bias = 0.4
	n.add_child(l)
	n.set_meta("valo", l)
	n.set_meta("hehku", hehku)
	return n


static func sytyta(n: Node3D, palaa: bool) -> void:
	(n.get_meta("valo") as SpotLight3D).visible = palaa
	var h: StandardMaterial3D = n.get_meta("hehku")
	h.emission_energy_multiplier = 3.0 if palaa else 0.0
	h.albedo_color = Color(1.0, 0.93, 0.78) if palaa else Color(0.82, 0.81, 0.77)


## Lattialle purkautunut filmi: löysiä silmukoita kasassa.
static func filmikasa(siemen := 3) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var pts := []
	var w := 0.0
	for i in 90:
		w += rng.randf_range(0.55, 0.95)
		var r := rng.randf_range(0.07, 0.17)
		var kulma := rng.randf_range(-0.5, 0.5)
		pts.append([Vector3(cos(w) * r + sin(i * 0.31) * 0.05, 0.010 + 0.05 * rng.randf() * (1.0 - r / 0.22), sin(w) * r * 0.85 + cos(i * 0.23) * 0.04), Vector3(cos(w) * kulma, 1.0, sin(w) * kulma).normalized()])
	var p := sileaksi(pts, 6)
	var mi := MeshInstance3D.new()
	mi.name = "Filmikasa"
	mi.mesh = nauha(p[0], 0.0, p[1])
	mi.material_override = tumma_filmi()
	return mi


static func tumma_filmi() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.062, 0.04)
	m.roughness = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Liimausteipin nauha polkua pitkin (leveys X:n suunnassa).
static func teippiaine() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/liimausteippi.gdshader")
	return m


## Liitoksessa oleva teippipala filmin pinnan kehyksessä (y ylös): puristuksen jälkeen reunat filmin mukaan ja reiät auki.
static func teippipala() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(TEIPPI, LEV)
	mi.mesh = q
	var m := teippiaine()
	m.set_shader_parameter("pala", 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- Pöytä salissa ----------------------------------------------------------------------------------------------------------

const PAIKKA := Vector3(0.45, 0.903, 3.565)  # liitoskohta salissa: projektorikärryn kannella (y 0,857) oikealla edessä


## Liimauspöytä salin kehyksessä: puristin, työvalo, varateippi, sakset ja katkennut filmi. Metat "osat": puristin, valo, vasen ja oikea
## (filmin päät) ja kasa. Katkennut filmi näkyy vain katkon aikana (katko()).
static func poyta(p: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Liimauspoyta"
	n.position = PAIKKA
	n.set_meta("liikkuu", true)  # sisustus.gd yhdista ei sulauta
	p.add_child(n)
	var pur := puristin()
	n.add_child(pur)
	var valo := tyovalo(Vector3(-0.035, KORKEUS, 0.335), Vector3(0.165, 0.33, 0.185), 0.9)
	valo.position = Vector3(0.035, -KORKEUS, -0.335)
	n.add_child(valo)
	# Varateippi lappeellaan ja sakset puristimen takana.
	var vara := teippirulla()
	vara.name = "Varateippi"
	vara.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.055, -KORKEUS + TEIPPI / 2.0 + 0.0004, -0.115))
	n.add_child(vara)
	var sakset := Tarvike.sakset()
	sakset.transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.030, -KORKEUS + 0.004, -0.150))
	n.add_child(sakset)
	var osat := {"puristin": pur, "valo": valo}
	for o: bool in [false, true]:
		var mi := MeshInstance3D.new()
		mi.name = "Filmi_oikea" if o else "Filmi_vasen"
		mi.mesh = filmiverkko(reitti(o))
		mi.material_override = filmiaine(1.0 if o else -1.0, 2.6, 7.0 if o else 1.0)
		n.add_child(mi)
		osat["oikea" if o else "vasen"] = mi
	var kasa := filmikasa()
	kasa.position = Vector3(0.42, -PAIKKA.y, 0.035)
	n.add_child(kasa)
	osat.kasa = kasa
	var riippu := MeshInstance3D.new()  # takakelalta lattialle
	var q := sileaksi([[Vector3(0.055, 1.66, 3.845), Vector3.RIGHT], [Vector3(0.056, 1.2, 3.87), Vector3.RIGHT], [Vector3(0.065, 0.5, 3.875), Vector3.RIGHT], [Vector3(0.085, 0.06, 3.89), Vector3.RIGHT], [Vector3(0.16, 0.013, 3.88), Vector3(0.6, 0, 0.8)],
		[Vector3(0.50, 0.013, 3.79), Vector3(0.4, 0, 0.9)], [Vector3(0.81, 0.02, 3.64), Vector3(0.4, 0, 0.9)]])
	riippu.mesh = nauha(q[0], 0.0, q[1])
	riippu.material_override = tumma_filmi()
	riippu.position = -Vector3(kasa.position.x + PAIKKA.x, 0, kasa.position.z + PAIKKA.z)
	kasa.add_child(riippu)
	n.set_meta("osat", osat)
	palauta(osat)
	katko(osat, false)
	return osat


## Katkennut filmi ja työvalo esiin tai pois.
static func katko(osat: Dictionary, on: bool) -> void:
	for k: String in ["vasen", "oikea", "kasa"]:
		(osat[k] as Node3D).visible = on
	sytyta(osat.valo, on)


## Filmin päät ja puristin alkuasentoon.
static func palauta(osat: Dictionary) -> void:
	for o: bool in [false, true]:
		var mi: MeshInstance3D = osat["oikea" if o else "vasen"]
		mi.mesh = filmiverkko(reitti(o))
		mi.position = Vector3.ZERO
		var m := filmiaine(1.0 if o else -1.0, 2.6, 7.0 if o else 1.0)
		m.set_shader_parameter("siirto", (1.6 if o else -1.3) * JAKO)
		m.set_shader_parameter("nosto", 0.0024)
		mi.material_override = m
	var pur: Node3D = osat.puristin
	(pur.get_meta("kahva") as Node3D).rotation.x = KAHVA_AUKI
	(pur.get_meta("tera") as Node3D).position.y = 0.0
	(pur.get_meta("painike") as Node3D).position = NAPPI
