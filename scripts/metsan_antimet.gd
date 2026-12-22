extends RefCounted
## Mökin metsän ja soiden antimet (mokki.gd forage_visual, main.gd _forage_logic): sienet sammaleen seassa, hillat
## suomättäillä, marjapoimuri ja hyttysparvi. Kaikki mallit ovat pyörähdyskappaleita ja kolmioita yhdessä verkossa
## (pistevärit, B.vcol_srgb_mat), joten yksi paikka on muutama piirtokutsu.
##
## Esikuvat (yleistieto, sienikirjat): herkkutatilla ruskea lakki vaalealla reunalla, vaalea verkko jalan yläosassa ja
## valkoiset, vanhemmiten kellertävät pillit. Sappitatilla karkea tumma verkko koko jalassa ja pillit, jotka muuttuvat
## punertaviksi. Se ei ole myrkyllinen, mutta yksikin tekee koko pannullisesta karvaan. Hillalla on pysty varsi, pari
## pyöreäliuskaista lehteä ja yksi oranssi kerrannaismarja; raakana marja on punainen ja kova.

const B := preload("res://scripts/build.gd")

const PILLIT_HERKKU := Color(0.94, 0.91, 0.72)
const PILLIT_SAPPI := Color(0.87, 0.6, 0.57)
const JALKA_HERKKU := Color(0.84, 0.75, 0.6)
const JALKA_SAPPI := Color(0.72, 0.56, 0.32)
const VERKKO_HERKKU := Color(0.98, 0.95, 0.88)
const VERKKO_SAPPI := Color(0.33, 0.2, 0.09)
const KANTARELLI := Color(0.97, 0.66, 0.12)
const HILLA := Color(1.0, 0.56, 0.1)
const HILLA_RAAKA := Color(0.82, 0.16, 0.1)


# --- Verkon rakennus ----------------------------------------------------------------------------------------------

## Kolmio, jonka etupuoli on normaalin n puolella (Godotissa etupuoli = myötäpäivään).
static func _tri(st: SurfaceTool, p: Array, n: Array, c: Array) -> void:
	var face: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	var jarj := [0, 1, 2] if face.dot(n[0] + n[1] + n[2]) >= 0.0 else [0, 2, 1]
	for i: int in jarj:
		st.set_normal(n[i])
		st.set_color(c[i])
		st.add_vertex(p[i])


## Pyörähdyskappale pystyakselin ympäri: prof = [(säde, y)] alhaalta keskeltä reunan yli ylös keskelle.
## vari(kulma, i) = pisteen väri; muoto(kulma, i) = säteen kerroin (aaltoileva reuna).
static func _sorvi(st: SurfaceTool, prof: Array, tf: Transform3D, vari: Callable, seg := 14, muoto := Callable()) -> void:
	var pts := []
	var nrm := []
	var col := []
	for i in prof.size():
		var a: Vector2 = prof[maxi(0, i - 1)]
		var b: Vector2 = prof[mini(prof.size() - 1, i + 1)]
		var t := (b - a).normalized()
		var rp := PackedVector3Array()
		var rn := PackedVector3Array()
		var rc := PackedColorArray()
		for k in seg + 1:
			var kulma := TAU * (k % seg) / seg
			var r: float = prof[i].x * (float(muoto.call(kulma, i)) if muoto.is_valid() else 1.0)
			rp.append(tf * Vector3(cos(kulma) * r, prof[i].y, sin(kulma) * r))
			rn.append((tf.basis * Vector3(cos(kulma) * t.y, -t.x, sin(kulma) * t.y)).normalized())
			rc.append(vari.call(kulma, i))
		pts.append(rp)
		nrm.append(rn)
		col.append(rc)
	for i in prof.size() - 1:
		for k in seg:
			for q: Array in [[[i, k], [i + 1, k], [i + 1, k + 1]], [[i, k], [i + 1, k + 1], [i, k + 1]]]:
				var pp := q.map(func(v: Array) -> Vector3: return pts[v[0]][v[1]])
				if (pp[1] - pp[0]).cross(pp[2] - pp[0]).length_squared() < 1e-16:
					continue  # huipun ja pohjan surkastunut kolmio
				_tri(st, pp, q.map(func(v: Array) -> Vector3: return nrm[v[0]][v[1]]), q.map(func(v: Array) -> Color: return col[v[0]][v[1]]))


static func _pallo(st: SurfaceTool, keski: Vector3, koko: Vector3, vari: Color, seg := 7, renkaat := 4) -> void:
	var prof := []
	for i in renkaat + 1:
		var a := PI * i / renkaat
		prof.append(Vector2(sin(a), -cos(a)))
	_sorvi(st, prof, Transform3D(Basis.from_scale(koko), keski), func(_k: float, i: int) -> Color:
		return vari.darkened(0.22 * (1.0 - i / float(renkaat))), seg)


static func _aloita() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _valmis(st: SurfaceTool, parent: Node3D, nimi: String, varjo := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	if not varjo:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Toistuvat osat (varputupsut, hillat, tupasvillat) tehdään kerran ja piirretään monena: sama verkko joka paikalla.
static var _valmiit := {}


static func _malli(nimi: String, tee: Callable) -> ArrayMesh:
	if not _valmiit.has(nimi):
		var st := _aloita()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(nimi)
		tee.call(st, rng)
		_valmiit[nimi] = st.commit()
	return _valmiit[nimi]


## Verkko moneen kohtaan yhtenä piirtokutsuna. Kaksipuolinen, joten lehdet ovat yksinkertaisia kolmioita.
static func _monta(parent: Node3D, nimi: String, mesh: ArrayMesh, kohdat: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = kohdat.size()
	for i in kohdat.size():
		mm.set_instance_transform(i, kohdat[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nimi
	mmi.multimesh = mm
	if not _valmiit.has("aine"):
		var m: StandardMaterial3D = B.vcol_srgb_mat().duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_valmiit["aine"] = m
	mmi.material_override = _valmiit["aine"]
	mmi.visibility_range_end = 60.0
	parent.add_child(mmi)
	return mmi


static func _kaanto(rng: RandomNumberGenerator, p: Vector3, pienin := 0.85, suurin := 1.2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(pienin, suurin)), p)


# --- Sienet -------------------------------------------------------------------------------------------------------

## Tatti: herkkutatti tai sappitatti (sappi). koko 1 = lakin leveys 15 cm. tarkka = lähikuvan malli, jossa jalan verkko ja
## pillien reiät näkyvät (main.gd _tatti_tutki). Origo jalan tyvessä.
static func tatti(st: SurfaceTool, tf: Transform3D, sappi: bool, rng: RandomNumberGenerator, tarkka := false) -> void:
	var jalka := JALKA_SAPPI if sappi else JALKA_HERKKU
	var verkko := VERKKO_SAPPI if sappi else VERKKO_HERKKU
	var pillit := PILLIT_SAPPI if sappi else PILLIT_HERKKU
	# Lakin sävy vaihtelee niin, ettei lajia tunnista pelkästä lakista.
	var lakki := (Color(0.56, 0.38, 0.2) if sappi else Color(0.47, 0.28, 0.14)).lightened(rng.randf_range(0.0, 0.1))
	var reuna := lakki.lerp(Color(0.86, 0.76, 0.58), 0.3 if sappi else 0.55)
	var seg := 64 if tarkka else 14
	var jp := [Vector2(0.0, -0.012), Vector2(0.03, -0.01), Vector2(0.041, 0.01), Vector2(0.043, 0.03), Vector2(0.038, 0.055),
		Vector2(0.031, 0.078), Vector2(0.028, 0.1)]
	var prof := []
	if tarkka:
		for i in 45:
			prof.append(_kayra(jp, i / 44.0))
	else:
		prof = jp
	_sorvi(st, prof, tf, func(kulma: float, i: int) -> Color:
		var y: float = prof[i].y
		var ala := 0.012 if sappi else 0.045  # herkkutatilla verkko vain yläosassa
		var pohja := jalka.darkened(0.18 * clampf(1.0 - y / 0.03, 0.0, 1.0))
		if not tarkka:
			return pohja.lerp(verkko, 0.35 if y > ala else 0.0)
		var u := kulma * 9.0 / TAU
		var v := y / 0.0135
		var viiva := minf(absf(fposmod(u + v, 1.0) - 0.5), absf(fposmod(u - v, 1.0) - 0.5))
		return pohja.lerp(verkko, (1.0 - smoothstep(0.05, 0.17, viiva)) * smoothstep(ala - 0.008, ala + 0.008, y)), seg)
	# Lakki: pillistö alla, pyöreä reuna ja kupera päällys.
	var lp := [Vector2(0.024, 0.092), Vector2(0.036, 0.087), Vector2(0.056, 0.086), Vector2(0.068, 0.092), Vector2(0.0755, 0.103),
		Vector2(0.074, 0.115), Vector2(0.063, 0.131), Vector2(0.042, 0.144), Vector2(0.02, 0.15), Vector2(0.0, 0.1515)]
	var lprof := lp
	var pilli_n := 3
	if tarkka:
		lprof = []
		for i in 41:
			lprof.append(_kayra(lp, i / 40.0))
		pilli_n = 13
	_sorvi(st, lprof, tf, func(kulma: float, i: int) -> Color:
		if i <= pilli_n:
			if not tarkka:
				return pillit
			var reika := 0.16 if (i + int(kulma / TAU * seg)) % 2 == 0 else 0.0  # pienet reiät
			return pillit.darkened(reika)
		if i <= pilli_n + (3 if tarkka else 1):
			return reuna
		return lakki.darkened(0.1 * sin(kulma * 3.0 + i) * sin(kulma * 7.0)), seg)


## Piste murtoviivalta p osuudella t (0–1), pehmennetty (Catmull-Rom).
static func _kayra(p: Array, t: float) -> Vector2:
	var f := t * (p.size() - 1)
	var i := mini(int(f), p.size() - 2)
	var u := f - i
	var p0: Vector2 = p[maxi(0, i - 1)]
	var p1: Vector2 = p[i]
	var p2: Vector2 = p[i + 1]
	var p3: Vector2 = p[mini(p.size() - 1, i + 2)]
	var q := 0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u)
	return Vector2(maxf(q.x, 0.0), q.y)


## Kantarelli: suppilo aaltoilevalla reunalla, poimut alapinnassa. koko 1 = lakin leveys 9 cm.
static func kantarelli(st: SurfaceTool, tf: Transform3D, rng: RandomNumberGenerator) -> void:
	var vaihe := rng.randf() * TAU
	var vari := KANTARELLI.lightened(rng.randf_range(0.0, 0.12))
	var prof := [Vector2(0.0, -0.01), Vector2(0.01, -0.008), Vector2(0.0115, 0.02), Vector2(0.017, 0.042), Vector2(0.03, 0.06),
		Vector2(0.044, 0.071), Vector2(0.046, 0.075), Vector2(0.036, 0.073), Vector2(0.018, 0.063), Vector2(0.0, 0.056)]
	_sorvi(st, prof, tf, func(kulma: float, i: int) -> Color:
		if i in [3, 4]:
			return vari.darkened(0.2 if int(kulma / TAU * 18.0 + 0.5) % 2 == 0 else 0.0)  # poimut
		return vari.darkened(0.12 if i > 7 else (0.06 if i < 3 else 0.0)), 18, func(kulma: float, i: int) -> float:
			return 1.0 + (0.14 * sin(kulma * 3.0 + vaihe) + 0.07 * sin(kulma * 5.0 - vaihe) if i >= 4 and i <= 7 else 0.0))


## Sammalkumpu, jonka pinnassa on versoja: matala epäsäännöllinen kupu maan sisästä alkaen.
static func _kumpu(st: SurfaceTool, keski: Vector3, r: float, h: float, rng: RandomNumberGenerator, vari: Color, versot := 110) -> void:
	var a := rng.randf() * TAU
	var muoto := func(kulma: float, _i: int) -> float:
		return 1.0 + 0.13 * sin(kulma * 2.0 + a) + 0.07 * sin(kulma * 5.0 - a)
	# Helma loivenee maahan (ei tyynymäistä pystyreunaa); laikut kahden aallon tulona.
	var prof := [Vector2(r * 1.05, -0.1), Vector2(r, -0.005)]
	for u: float in [0.86, 0.7, 0.52, 0.33, 0.15, 0.0]:
		prof.append(Vector2(r * u, h * _kumpu_h(u)))
	_sorvi(st, prof, Transform3D(Basis.IDENTITY, keski), func(kulma: float, i: int) -> Color:
		return vari.darkened(clampf(0.34 - 0.045 * i + 0.13 * sin(kulma * 3.0 + a + i) * sin(kulma * 5.0 - i * 1.7), 0.0, 0.6)), 20, muoto)
	for k in versot:
		var kulma := rng.randf() * TAU
		var u := sqrt(rng.randf()) * 0.97
		var rr: float = r * u * muoto.call(kulma, 0)
		var y := h * _kumpu_h(u)
		var p := keski + Vector3(cos(kulma) * rr, y - 0.004, sin(kulma) * rr)
		var suunta := Vector3(rng.randf_range(-0.5, 0.5) + cos(kulma) * u * 0.6, 1.0, rng.randf_range(-0.5, 0.5) + sin(kulma) * u * 0.6).normalized()
		_versot(st, p, suunta, rng.randf_range(0.022, 0.05), 0.012, vari.darkened(0.12).lightened(rng.randf_range(0.0, 0.26)), rng)


## Kummun korkeuskerroin etäisyydellä u (0 = huippu, 1 = reuna): kellokäyrä, joka päättyy nollaan.
static func _kumpu_h(u: float) -> float:
	return (0.5 + 0.5 * cos(PI * u)) * 0.75 + 0.25 * (1.0 - u * u)


## Terävä verso: kaksi ristikkäistä kapeaa kolmiota (näkyy joka suunnasta, normaali ylöspäin).
static func _versot(st: SurfaceTool, p: Vector3, suunta: Vector3, pituus: float, leveys: float, vari: Color, rng: RandomNumberGenerator) -> void:
	var s := suunta.cross(Vector3(cos(rng.randf() * TAU), 0.1, sin(rng.randf() * TAU))).normalized()
	for d: Vector3 in [s, suunta.cross(s).normalized()]:
		var k := [p - d * leveys / 2.0, p + d * leveys / 2.0, p + suunta * pituus]
		var c := [vari.darkened(0.3), vari.darkened(0.3), vari]
		for puoli: float in [1.0, -1.0]:
			var fn: Vector3 = d.cross(suunta).normalized() * puoli
			var n := (fn * 0.4 + Vector3.UP).normalized()
			var face: Vector3 = (k[2] - k[0]).cross(k[1] - k[0])
			var j := [0, 1, 2] if face.dot(fn) >= 0.0 else [0, 2, 1]
			for i: int in j:
				st.set_normal(n)
				st.set_color(c[i])
				st.add_vertex(k[i])


# --- Kangas: puolukan ja mustikan varvut ---------------------------------------------------------------------------

## Varpu: kaartuva varsi ja soikeita lehtiä vuorotellen. Puolukka on matala, tummanvihreä ja kiiltävä, mustikka korkeampi ja
## vaalean raikas. Palauttaa marjojen kohdat: puolukalla terttu latvassa, mustikalla marjoja lehtien hangoissa.
static func varpu(st: SurfaceTool, p: Vector3, kind: String, rng: RandomNumberGenerator) -> Array:
	var puolukka := kind == "puolukka"
	var h := rng.randf_range(0.09, 0.15) if puolukka else rng.randf_range(0.15, 0.25)
	var a0 := rng.randf() * TAU
	var kallis := Vector3(cos(a0), 0.0, sin(a0)) * h * rng.randf_range(0.1, 0.45)
	var varsi := Color(0.4, 0.28, 0.16) if puolukka else Color(0.42, 0.52, 0.2)
	var latva := p + kallis + Vector3(0, h, 0)
	_versot(st, p, (latva - p).normalized(), (latva - p).length(), 0.006, varsi, rng)
	var kohdat := []
	var n := 7 if puolukka else 9
	for k in n:
		var t := 0.3 + 0.7 * k / (n - 1.0)
		var q := p.lerp(latva, t)
		var a := a0 + k * 2.4  # kierteinen lehtiasento
		var ulos := Vector3(cos(a), rng.randf_range(0.15, 0.6), sin(a)).normalized()
		var vari := Color(0.13, 0.31, 0.1).lerp(Color(0.24, 0.42, 0.14), rng.randf()) if puolukka \
			else Color(0.27, 0.48, 0.14).lerp(Color(0.44, 0.56, 0.2), rng.randf())
		_lehti(st, q, ulos, rng.randf_range(0.024, 0.032), 0.5 if puolukka else 0.58, vari)
		if not puolukka and k > 1 and k % 3 == 0:
			kohdat.append(q + Vector3(cos(a + 1.2) * 0.014, -0.008, sin(a + 1.2) * 0.014))
	if puolukka:
		for k in rng.randi_range(4, 6):
			var a := a0 + k * 2.4
			kohdat.append(latva + kallis.normalized() * 0.01 + Vector3(cos(a) * 0.011, -0.004 - 0.005 * (k % 3), sin(a) * 0.011))
	return kohdat


## Soikea lehti kannasta p suuntaan ulos, keskisuoni notkolla.
static func _lehti(st: SurfaceTool, p: Vector3, ulos: Vector3, pituus: float, leveys: float, vari: Color) -> void:
	var sivu := ulos.cross(Vector3.UP).normalized()
	var yla := sivu.cross(ulos).normalized()
	var w := pituus * leveys * 0.5
	var karki := p + ulos * pituus
	for s: float in [1.0, -1.0]:
		var r1 := p + ulos * pituus * 0.3 + sivu * s * w * 0.9 + yla * w * 0.35
		var r2 := p + ulos * pituus * 0.72 + sivu * s * w * 0.8 + yla * w * 0.3
		var n := (yla - sivu * s * 0.35).normalized()
		_tri(st, [p, r1, r2], [n, n, n], [vari.darkened(0.25), vari, vari])
		_tri(st, [p, r2, karki], [n, n, n], [vari.darkened(0.25), vari, vari.lightened(0.08)])


## Varputupsu: varpuja tiheässä. Marjat erikseen samoilla kohdilla (marjat = true).
static func _tupsu(st: SurfaceTool, rng: RandomNumberGenerator, kind: String, marjat: bool) -> void:
	var varvut := _aloita()
	var kohdat := []
	for k in 13:
		var a := k * 2.4
		var d := 0.16 * sqrt((k + 0.5) / 13.0)
		var m := varpu(varvut if marjat else st, Vector3(cos(a) * d, -0.01, sin(a) * d), kind, rng)
		if k % 3 != 0:
			kohdat.append_array(m)
	if not marjat:
		return
	var vari := Color(0.78, 0.06, 0.07) if kind == "puolukka" else Color(0.2, 0.24, 0.46)
	for q: Vector3 in kohdat:  # hieman oikeaa isompia, että erottuvat pelikamerasta
		_pallo(st, q, Vector3.ONE * rng.randf_range(0.0085, 0.0105), vari.lightened(rng.randf_range(0.0, 0.1)), 5, 3)


## Varvikko juureen root: varvut jäävät, kun marjat ("sato") on poimittu. Kaksi erilaista tupsua sekaisin, reunoilla
## harvemmassa. Marjojen tupsussa varvut arvotaan samasta siemenestä, joten marjat osuvat varpujen latvoihin.
static func _varvikko(root: Node3D, kind: String, rng: RandomNumberGenerator, maa: Callable) -> void:
	var tf := [[], []]
	for k in 46:
		var a := k * 2.4 + rng.randf_range(-0.3, 0.3)
		var d := 1.5 * pow((k + 0.5) / 46.0, 0.6)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = maa.call(p.x, p.z)
		tf[k % 2].append(_kaanto(rng, p))
	var sato := Node3D.new()
	sato.name = "sato"
	root.add_child(sato)
	for i in 2:
		var siemen := hash("%s%d" % [kind, i])
		var tee := func(marjat: bool) -> Callable:
			return func(st: SurfaceTool, _r: RandomNumberGenerator) -> void:
				var oma := RandomNumberGenerator.new()
				oma.seed = siemen
				_tupsu(st, oma, kind, marjat)
		_monta(root, "varvut%d" % i, _malli("%s%d" % [kind, i], tee.call(false)), tf[i])
		_monta(sato, "marjat%d" % i, _malli("%s%d_marjat" % [kind, i], tee.call(true)), tf[i])


# --- Suo ----------------------------------------------------------------------------------------------------------

## Hilla: pysty varsi, pari pyöreäliuskaista lehteä ja yksi marja latvassa.
static func hilla(st: SurfaceTool, p: Vector3, rng: RandomNumberGenerator, raaka := false) -> void:
	var h := rng.randf_range(0.1, 0.16)
	var kallis := Vector3(rng.randf_range(-0.02, 0.02), h, rng.randf_range(-0.02, 0.02))
	var varsi := Color(0.45, 0.3, 0.16)
	var kanta := Transform3D(Basis(Quaternion(Vector3.UP, kallis.normalized())), p)
	_sorvi(st, [Vector2(0.0035, -0.02), Vector2(0.003, kallis.length() * 0.5), Vector2(0.0024, kallis.length())], kanta,
		func(_k: float, _i: int) -> Color: return varsi, 5)
	for l in 2:
		_hillan_lehti(st, p + kallis * (0.42 + 0.26 * l), rng.randf() * TAU, rng.randf_range(0.034, 0.05), rng)
	var latva := p + kallis
	var vari := HILLA_RAAKA if raaka else HILLA.lightened(rng.randf_range(0.0, 0.12))
	var r := 0.0085 if raaka else 0.0105
	for k in 3:  # verholehdet
		var a := TAU * k / 3.0
		_pallo(st, latva + Vector3(cos(a) * 0.012, 0.001, sin(a) * 0.012), Vector3(0.008, 0.003, 0.008), Color(0.62, 0.45, 0.2), 5, 2)
	for k in 6:
		var a := TAU * k / 6.0
		_pallo(st, latva + Vector3(cos(a) * r * 1.35, r * 0.75, sin(a) * r * 1.35), Vector3.ONE * r, vari.darkened(0.06 * (k % 2)), 6, 4)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		_pallo(st, latva + Vector3(cos(a) * r * 0.7, r * 2.0, sin(a) * r * 0.7), Vector3.ONE * r, vari.lightened(0.08), 6, 4)


static func _hillan_lehti(st: SurfaceTool, p: Vector3, suunta: float, r: float, rng: RandomNumberGenerator) -> void:
	var vihrea := Color(0.36, 0.47, 0.18).lerp(Color(0.6, 0.3, 0.14), rng.randf() * rng.randf())
	var ulos := Vector3(cos(suunta), 0.0, sin(suunta))
	var keski := p + ulos * r * 0.55
	var reuna := PackedVector3Array()
	for k in 21:
		var a := TAU * k / 20.0
		var liuska := 0.82 + 0.18 * absf(cos(a * 2.5))  # viisi pyöreää liuskaa
		if absf(wrapf(a - PI, -PI, PI)) < 0.35:
			liuska = 0.3  # sydänmäinen kanta varren kohdalla
		var o := Vector3(cos(suunta + a), 0.0, sin(suunta + a)) * r * liuska
		reuna.append(keski + o + Vector3(0, 0.22 * r * (0.4 + 0.6 * absf(sin(a * 2.5))), 0))
	for puoli: float in [1.0, -1.0]:
		for k in 20:
			var t := [keski, reuna[k], reuna[k + 1]]
			var n := Vector3.UP * puoli
			_tri(st, t, [n, n, n], [vihrea.darkened(0.25), vihrea, vihrea])


## Tupasvilla: tuppo vihreitä heiniä ja muutama korsi, joiden päässä on valkoinen villatupsu.
static func _tupasvilla(st: SurfaceTool, p: Vector3, rng: RandomNumberGenerator) -> void:
	for k in 16:
		var s := Vector3(rng.randf_range(-0.6, 0.6), 1.0, rng.randf_range(-0.6, 0.6)).normalized()
		_versot(st, p + Vector3(rng.randf_range(-0.05, 0.05), -0.01, rng.randf_range(-0.05, 0.05)), s, rng.randf_range(0.14, 0.26), 0.007,
			Color(0.45, 0.48, 0.22).lerp(Color(0.62, 0.5, 0.3), rng.randf()), rng)
	for k in rng.randi_range(3, 6):
		var s := Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3)).normalized()
		var h := rng.randf_range(0.26, 0.4)
		var q := p + Vector3(rng.randf_range(-0.04, 0.04), -0.01, rng.randf_range(-0.04, 0.04))
		_sorvi(st, [Vector2(0.0022, 0.0), Vector2(0.0016, h)], Transform3D(Basis(Quaternion(Vector3.UP, s)), q),
			func(_k: float, _i: int) -> Color: return Color(0.5, 0.5, 0.28), 4)
		_pallo(st, q + s * (h + 0.012), Vector3(0.017, 0.022, 0.017) * rng.randf_range(0.8, 1.15), Color(0.97, 0.97, 0.94), 7, 5)


## Saramätäs: kellanvihreitä ja olkisia korsia.
static func _sara(st: SurfaceTool, _p: Vector3, rng: RandomNumberGenerator) -> void:
	for k in 26:
		var s := Vector3(rng.randf_range(-0.55, 0.55), 1.0, rng.randf_range(-0.55, 0.55)).normalized()
		_versot(st, Vector3(rng.randf_range(-0.11, 0.11), -0.02, rng.randf_range(-0.11, 0.11)), s, rng.randf_range(0.16, 0.36), 0.009,
			Color(0.5, 0.52, 0.2).lerp(Color(0.72, 0.6, 0.32), rng.randf()), rng)


## Suon kitukasvuinen mänty (1,6 m): kiero ohut runko ja harvoja neulastupsuja oksien päissä.
static func _kitumanty(st: SurfaceTool, _p: Vector3, rng: RandomNumberGenerator) -> void:
	var piste := Vector3(0, -0.05, 0)
	var kohdat := []
	for k in 6:
		var seur := piste + Vector3(rng.randf_range(-0.07, 0.07), 0.28, rng.randf_range(-0.07, 0.07))
		var d := seur - piste
		_sorvi(st, [Vector2(0.026 - 0.0036 * k, 0.0), Vector2(0.0224 - 0.0036 * k, d.length() + 0.01)],
			Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), piste), func(_k: float, _i: int) -> Color: return Color(0.42, 0.33, 0.25), 6)
		piste = seur
		if k > 0:
			for o in 3:
				var a := rng.randf() * TAU
				var ulos := Vector3(cos(a), rng.randf_range(0.1, 0.5), sin(a)).normalized()
				var pit := rng.randf_range(0.12, 0.34) * (1.15 - 0.13 * k)
				_versot(st, piste, ulos, pit, 0.014, Color(0.4, 0.32, 0.24), rng)
				kohdat.append(piste + ulos * pit * 0.75)
				kohdat.append(piste + ulos * pit)
	kohdat.append(piste)
	for q: Vector3 in kohdat:
		for k in 22:
			var s := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1.0), rng.randf_range(-1, 1)).normalized()
			_versot(st, q, s, rng.randf_range(0.1, 0.16), 0.016, Color(0.2, 0.3, 0.14).lerp(Color(0.42, 0.45, 0.2), rng.randf()), rng)


## Hillapaikan ympäristö avosuoksi 16 metrin säteellä: saraa, rahkamättäitä, tupasvillaa ja kitumäntyjä.
## kelpaa(x, z) = onko kohta suota.
static func _suo(root: Node3D, rng: RandomNumberGenerator, maa: Callable, kelpaa: Callable) -> void:
	var arvo := func(n: int, lahin: float, kauin: float, pienin: float, suurin: float) -> Array:
		var tf := []
		for k in n:
			var a := rng.randf() * TAU
			var d := lerpf(lahin, kauin, sqrt(rng.randf()))
			var p := Vector3(cos(a) * d, 0, sin(a) * d)
			if kelpaa.call(p.x, p.z):
				p.y = maa.call(p.x, p.z)
				tf.append(_kaanto(rng, p, pienin, suurin))
		return tf
	_monta(root, "sara", _malli("sara", func(t: SurfaceTool, r: RandomNumberGenerator) -> void:
		_sara(t, Vector3.ZERO, r)), arvo.call(300, 1.3, 16.0, 0.7, 1.5))
	_monta(root, "tupasvilla", _malli("tupasvilla", func(t: SurfaceTool, r: RandomNumberGenerator) -> void:
		_tupasvilla(t, Vector3.ZERO, r)), arvo.call(45, 1.3, 13.0, 0.8, 1.25))
	var rahka := [Color(0.54, 0.52, 0.24), Color(0.58, 0.47, 0.26), Color(0.52, 0.34, 0.2)]
	for i in 3:
		_monta(root, "rahka%d" % i, _malli("rahka%d" % i, func(t: SurfaceTool, r: RandomNumberGenerator) -> void:
			_kumpu(t, Vector3.ZERO, 0.45, 0.13, r, rahka[i], 60)), arvo.call(18, 2.2, 14.0, 0.6, 1.8))
	_monta(root, "kitumannyt", _malli("kitumanty", func(t: SurfaceTool, r: RandomNumberGenerator) -> void:
		_kitumanty(t, Vector3.ZERO, r)), arvo.call(8, 4.5, 15.0, 0.6, 1.35))


# --- Poimintapaikka -----------------------------------------------------------------------------------------------

## Paikan mallit juureen root: sammal tai suomättäät (näkyvät aina) ja solmu "sato" (tatit ja sappitatit erikseen:
## "sato" ja "sappi"), jonka main.gd näyttää, kun sienet on löydetty eikä paikkaa ole poimittu. maa(x, z) = maan korkeus
## juureen nähden.
static func paikka(root: Node3D, kind: String, rng: RandomNumberGenerator, maa: Callable, kelpaa := Callable()) -> void:
	if kind in ["puolukka", "mustikka"]:
		_varvikko(root, kind, rng, maa)
		return
	var st := _aloita()
	var suo := kind == "hilla"
	var kummut := []  # [keski, säde, korkeus]
	for k in (9 if suo else 8):
		var a := TAU * k / 8.0 + rng.randf_range(-0.3, 0.3)
		var d := 0.0 if k == 0 else rng.randf_range(0.45, 1.15)
		var r := rng.randf_range(0.3, 0.48) if suo else rng.randf_range(0.24, 0.42)
		var h := rng.randf_range(0.12, 0.2) if suo else rng.randf_range(0.07, 0.13)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = maa.call(p.x, p.z)
		kummut.append([p, r, h])
		var vari: Color
		if suo:  # rahkasammal: vihertävää, ruskeaa ja punaista
			vari = [Color(0.54, 0.52, 0.24), Color(0.58, 0.47, 0.26), Color(0.52, 0.34, 0.2)][rng.randi() % 3]
		else:  # seinä- ja kerrossammal
			vari = Color(0.36, 0.46, 0.14).lerp(Color(0.5, 0.52, 0.2), rng.randf())
		_kumpu(st, p, r, h, rng, vari)
	_valmis(st, root, "sammal")
	if suo:
		_suo(root, rng, maa, kelpaa if kelpaa.is_valid() else func(_x: float, _z: float) -> bool: return true)
		var kohdat := [[], [], []]  # kaksi kypsää mallia ja raaka
		for k in 24:
			var m: Array = kummut[k % kummut.size()]
			var a := rng.randf() * TAU
			var u := rng.randf_range(0.0, 0.7)
			kohdat[2 if k % 6 == 5 else k % 2].append(_kaanto(rng,
				(m[0] as Vector3) + Vector3(cos(a) * u * m[1], m[2] * _kumpu_h(u) - 0.005, sin(a) * u * m[1])))
		var sato := Node3D.new()
		sato.name = "sato"
		root.add_child(sato)
		for i in 3:
			_monta(sato, "hilla%d" % i, _malli("hilla%d" % i, func(t: SurfaceTool, r: RandomNumberGenerator) -> void:
				hilla(t, Vector3.ZERO, r, i == 2)), kohdat[i])
		return
	# Sienet kumpujen reunoille: puoliksi sammaleen sisässä.
	var kohdat := []
	for k in 6:
		var m: Array = kummut[k]
		var a := rng.randf() * TAU
		var p: Vector3 = (m[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * float(m[1]) * 0.8
		p.y = maa.call(p.x, p.z) + float(m[2]) * 0.25
		kohdat.append([p, rng.randf_range(0.8, 1.25), Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.22))])
	for laji: String in (["herkku", "sappi"] if kind == "herkkutatti" else ["kantarelli"]):
		st = _aloita()
		for q: Array in kohdat:
			var b: Basis = (q[2] as Basis).scaled(Vector3.ONE * float(q[1]) * (1.25 if laji == "kantarelli" else 1.0))
			if laji == "kantarelli":
				kantarelli(st, Transform3D(b, q[0]), rng)
			else:
				tatti(st, Transform3D(b, q[0]), laji == "sappi", rng)
		_valmis(st, root, "sappi" if laji == "sappi" else "sato").visible = false


## Lähikuvan tatit sammaleella (main.gd _tatti_tutki): yksi pystyssä ja yksi kyljellään, jotta jalan verkko ja pillit
## näkyvät kameralle (kamera on +Z:n puolella).
static func lahikuva(sappi: bool, siemen: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var root := Node3D.new()
	var st := _aloita()
	for k in 7:
		var a := TAU * k / 6.0
		var p := Vector3.ZERO if k == 6 else Vector3(cos(a) * 0.3, -0.03, sin(a) * 0.3)
		_kumpu(st, p + Vector3(0, -0.05, 0), 0.25, 0.07, rng, Color(0.38, 0.47, 0.15).lerp(Color(0.5, 0.52, 0.2), rng.randf()), 170)
	_valmis(st, root, "sammal")
	st = _aloita()
	tatti(st, Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(-0.1, -0.005, -0.06)), sappi, rng, true)
	# Kaadettu kyljelleen: tyvi kameraan ja oikealle, lakki poispäin, joten pillit ja jalan verkko näkyvät. Tyven säde on
	# 43 mm ja lakin 75 mm, joten akseli nousee lakkia kohti sen verran, että molemmat lepäävät sammaleella.
	var akseli := Vector3(-0.6, 0.5, -0.62).normalized()
	tatti(st, Transform3D(Basis(Quaternion(Vector3.UP, akseli)), Vector3(0.15, 0.012, 0.11)), sappi, rng, true)
	_valmis(st, root, "tatit")
	return root


# --- Poimuri ------------------------------------------------------------------------------------------------------

const POIMURI_KAHVA_R := 0.014
## Marjapoimuri: punainen muovikouru, piikit edessä ja kahva päällä. Origo kahvan keskellä, +Y = eteen (kahvan suunta,
## peukalon puoli). Oikean käden sylinteriotteessa (Ote.hold) sormien suunta on -X, joten kouru on kahvan alla -X:ssä.
static func poimuri() -> Node3D:
	var esine := Node3D.new()
	var root := Node3D.new()  # rakennetaan kehyksessä +Z = alas
	root.rotation.y = -PI / 2.0
	esine.add_child(root)
	var muovi := Color(0.8, 0.1, 0.08)
	var tumma := muovi.darkened(0.25)
	var pala := func(koko: Vector3, p: Vector3, c: Color, rot := Vector3.ZERO) -> void:
		B.mesh(root, B.boxm(koko), p, c, rot)
	B.mesh(root, B.cyl(POIMURI_KAHVA_R, POIMURI_KAHVA_R, 0.13, 14), Vector3.ZERO, Color(0.13, 0.13, 0.14))
	for y: float in [-0.07, 0.07]:  # kahvan jalat kouruun
		pala.call(Vector3(0.022, 0.014, 0.05), Vector3(0, y - 0.018, 0.018), tumma)
	# Kouru: lyhyt katto, perä, pohja ja kyljet, joiden etureuna viistää katosta pohjaan (suu auki eteen ja ylös).
	pala.call(Vector3(0.15, 0.085, 0.004), Vector3(0, -0.048, 0.044), muovi)
	pala.call(Vector3(0.15, 0.004, 0.075), Vector3(0, -0.09, 0.08), muovi)
	pala.call(Vector3(0.15, 0.13, 0.004), Vector3(0, -0.027, 0.117), tumma)
	var st := _aloita()
	var kylki := [Vector2(-0.092, 0.042), Vector2(-0.004, 0.042), Vector2(0.045, 0.072), Vector2(0.06, 0.119), Vector2(-0.092, 0.119)]
	for x: float in [-0.077, 0.077]:
		for d: float in [-0.002, 0.002]:
			var n := Vector3(signf(d), 0, 0)
			for k in range(1, kylki.size() - 1):
				var q := [kylki[0], kylki[k], kylki[k + 1]].map(func(v: Vector2) -> Vector3: return Vector3(x + d, v.x, v.y))
				_tri(st, q, [n, n, n], [muovi, muovi, muovi])
		for k in kylki.size():  # reunan paksuus
			var a: Vector2 = kylki[k]
			var b: Vector2 = kylki[(k + 1) % kylki.size()]
			var n := Vector3(0, a.y - b.y, b.x - a.x).normalized()
			if n.dot(Vector3(0, (a.x + b.x) / 2.0 + 0.02, (a.y + b.y) / 2.0 - 0.085)) < 0.0:
				n = -n
			var v := func(p: Vector2, d: float) -> Vector3: return Vector3(x + d, p.x, p.y)
			var c := muovi.lightened(0.15)
			_tri(st, [v.call(a, -0.002), v.call(a, 0.002), v.call(b, 0.002)], [n, n, n], [c, c, c])
			_tri(st, [v.call(a, -0.002), v.call(b, 0.002), v.call(b, -0.002)], [n, n, n], [c, c, c])
	_valmis(st, root, "kyljet")
	for k in 13:  # piikit pohjan jatkeena
		B.mesh(root, B.cyl(0.0012, 0.0018, 0.085, 5), Vector3(-0.069 + k * 0.0115, 0.08, 0.114), Color(0.78, 0.79, 0.8), Vector3(-6, 0, 0))
	return esine


# --- Hyttyset -----------------------------------------------------------------------------------------------------

## Hyttysparvi pään ympärillä: tummia pisteitä, jotka poukkoilevat, ja ininä.
static func hyttyset() -> Node3D:
	var root := Node3D.new()
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 1.1
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.9
	p.radial_accel_min = -2.4
	p.radial_accel_max = -0.6
	p.tangential_accel_min = -2.0
	p.tangential_accel_max = 2.0
	var pm := BoxMesh.new()
	pm.size = Vector3(0.024, 0.011, 0.011)  # oikeaa isompi: pelikamera on yli 4 m:n päässä
	pm.material = B.unshaded(Color(0.08, 0.07, 0.07))
	p.mesh = pm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.angle_min = 0.0
	p.angle_max = 360.0
	root.add_child(p)
	var ininat := AudioStreamPlayer.new()
	ininat.stream = _inina()
	ininat.volume_db = -26.0
	ininat.bus = "SFX"
	ininat.autoplay = true
	root.add_child(ininat)
	return root


static var _inina_wav: AudioStreamWAV

## Hyttysen ininä (syntetisoitu): kaksi korkeaa siipiääntä, jotka lähestyvät ja etääntyvät. 2 s silmukka, taajuudet ja
## huojunta kokonaisia jaksoja, joten sauma ei naksu.
static func _inina() -> AudioStreamWAV:
	if _inina_wav != null:
		return _inina_wav
	var rate := 11025
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var a := TAU * 560.0 * t + 6.0 * sin(TAU * 1.5 * t)
		var b := TAU * 640.0 * t + 9.0 * sin(TAU * 1.0 * t + 1.0)
		var s := (sin(a) + 0.5 * sin(2.0 * a) + 0.25 * sin(3.0 * a)) * (0.5 + 0.5 * sin(TAU * 0.5 * t)) \
			+ (sin(b) + 0.4 * sin(2.0 * b)) * (0.5 - 0.5 * sin(TAU * 0.5 * t + 0.6))
		data.encode_s16(i * 2, int(clampf(s * 0.4, -1.0, 1.0) * 16000.0))
	_inina_wav = AudioStreamWAV.new()
	_inina_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_inina_wav.mix_rate = rate
	_inina_wav.data = data
	_inina_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_inina_wav.loop_end = n
	return _inina_wav
