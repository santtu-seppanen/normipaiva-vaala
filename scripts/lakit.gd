extends RefCounted
## Virka- ja juhlapäähineet kaarevina malleina (muoto.gd), mitoitettuna hahmon omasta kallosta (looks.gd head_band) ja tukka
## painettuna alle: koppalakki, suikka, pipo, karvalakki, kokinhattu, olkihattu, huopahattu, kypara, kenttalakki, kaksikolkka. Kasvot -Z, origo reunuksen alareunan keskellä.
## Verkko on välimuistissa lajin ja pään mittojen mukaan. Kuvatesti: tools/testit/lakit_kuvat.gd. Ohje: docs/muoto.md.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const SEG := 40

## Koppalakit: kangas = kupu, nauha = reunus, tere = reunojen tereet, punos = lipan yläpuolen punos, merkki = kokardin laji
## tai "" (ei merkkiä), pehmea = matala pullea kupu (kipparin
## lakki) leveän jäykän laen sijaan.
const KOPAT := {
	"poliisi": {"kangas": Color(0.07, 0.085, 0.17), "nauha": Color(0.035, 0.04, 0.07), "tere": Color(0.07, 0.085, 0.17), "punos": Color(0.72, 0.73, 0.75), "merkki": "poliisi"},
	"nimismies": {"kangas": Color(0.07, 0.085, 0.17), "nauha": Color(0.035, 0.04, 0.07), "tere": Color(0.8, 0.62, 0.2), "punos": Color(0.8, 0.62, 0.2), "merkki": "poliisi"},
	"soittokunta": {"kangas": Color(0.45, 0.48, 0.47), "nauha": Color(0.3, 0.32, 0.32), "tere": Color(0.72, 0.74, 0.74), "punos": Color(0.75, 0.76, 0.78), "merkki": "kokardi"},
	"kapteeni": {"kangas": Color(0.93, 0.93, 0.91), "nauha": Color(0.03, 0.035, 0.06), "tere": Color(0.93, 0.93, 0.91), "punos": Color(0.8, 0.62, 0.2), "merkki": "ankkuri"},
	"konnari": {"kangas": Color(0.06, 0.08, 0.2), "nauha": Color(0.45, 0.07, 0.08), "tere": Color(0.8, 0.62, 0.2), "punos": Color(0.8, 0.62, 0.2), "merkki": "kokardi"},
	"laskumies": {"kangas": Color(0.1, 0.11, 0.14), "nauha": Color(0.05, 0.055, 0.07), "tere": Color(0.1, 0.11, 0.14), "punos": Color(0.05, 0.05, 0.05), "merkki": "", "pehmea": true},
}

static var _verkot := {}


static func _kangas(c: Color) -> StandardMaterial3D:
	return Vehicles._mat("lakki_kangas" + c.to_html(), c, 0.0, 0.92)


static func _metalli(c: Color) -> StandardMaterial3D:
	return Vehicles._mat("lakki_metalli" + c.to_html(), c, 0.45, 0.32)


static func _kiilto() -> StandardMaterial3D:
	return Vehicles._mat("lakki_lippa", Color(0.02, 0.02, 0.022), 0.1, 0.16)


## Sovitus hahmon päähän: reunan alareuna drop metriä laesta (10 cm:n kallonkorkeudella), vara = tukan ja kankaan vara,
## kallistus asteina (positiivinen = otsa ylös), sivulle = kallistus oikealle korvalle (negatiivinen). Tukka painetaan reunan alle. Palauttaa reunuksen puoliakselit rx ja rz,
## laen korkeuden d reunasta, paikan ja asennon.
static func _sovita(c: Node3D, drop: float, vara := 0.0065, kallistus := 0.0, sivulle := 0.0) -> Dictionary:
	var d := drop * float(Looks.skull_fit(c).r.y) / 0.1
	var hb := Looks.head_band(c, d)
	var s := {"rx": float(hb.rx) + vara, "rz": float(hb.rz) + vara, "d": maxf(d, float(Looks.skull_dims(c).top) - (hb.pos as Vector3).y + 0.002), "pos": hb.pos, "asento": Basis(Vector3.BACK, deg_to_rad(sivulle)) * Basis(Vector3.RIGHT, deg_to_rad(kallistus))}
	Looks.tuck_hair(c, {"taso": Plane((s.asento as Basis).y, hb.pos), "pos": hb.pos, "rx": float(s.rx) - 0.004, "rz": float(s.rz) - 0.004})
	return s


## Verkko välimuistista (laji ja pään mitat) ja solmu päähän.
static func _pue(c: Node3D, nimi: String, laji: String, s: Dictionary, tee: Callable) -> MeshInstance3D:
	var avain := "%s/%s/%.3f/%.3f/%.3f" % [nimi, laji, s.rx, s.rz, s.d]
	var m: ArrayMesh = Lukko.hae(_verkot, avain)
	if m == null:
		m = tee.call()
		Lukko.aseta(_verkot, avain, m)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = m
	c.attach("Head", mi, s.pos)
	mi.basis = mi.basis * (s.asento as Basis)  # attach asettaa solmun koko muunnoksen, joten kallistus vasta sen jälkeen
	return mi


## Koppalakki päähän (KOPAT): lippa hieman alaspäin.
static func koppalakki(c: Node3D, laji := "poliisi", drop := 0.084) -> Node3D:
	var s := _sovita(c, drop, 0.0065, 5.0)
	return _pue(c, "Koppalakki", laji, s, func() -> ArrayMesh: return _koppa(KOPAT[laji], s.rx, s.rz, s.d))


## Rengas pään ympäri: säteet kulman mukaan (0 = otsa -Z, 90° = oikea +X), korkeus y(th).
static func _rengas(rx: Callable, y: Callable, seg := SEG) -> PackedVector3Array:
	var q := PackedVector3Array()
	for i in seg:
		var th := TAU * i / seg
		var r: Vector2 = rx.call(th)
		q.append(Vector3(sin(th) * r.x, y.call(th), -cos(th) * r.y))
	return q


static func _koppa(o: Dictionary, rx: float, rz: float, drop: float) -> ArrayMesh:
	var u := Muoto.new()
	var kangas := _kangas(o.kangas)
	var nauha := _kangas(o.nauha)
	var etu := func(th: float) -> float: return 0.5 + 0.5 * cos(th)  # 1 otsalla, 0 niskassa
	var ren := func(lisa: float, y: float) -> PackedVector3Array:
		return _rengas(func(_t: float) -> Vector2: return Vector2(rx + lisa, rz + lisa), func(_t: float) -> float: return y)
	# Reunus: 4 cm korkea pystynauha, tereet ylhäällä ja alhaalla.
	var h := 0.04
	u.loft([ren.call(-0.003, 0.0), ren.call(0.0025, 0.0), ren.call(0.003, 0.003), ren.call(0.003, h - 0.002), ren.call(-0.002, h)], nauha, false)
	# Kupu: levenee ylös, etuosa korkeampi, laki loivasti kupera. top = laen korkeus pään päällä.
	var pehmea: bool = o.get("pehmea", false)
	var laki := maxf(drop + (0.012 if pehmea else 0.02), 0.085)
	var reuna_y := func(th: float) -> float: return laki - 0.012 + 0.016 * pow(etu.call(th), 1.5)
	var leve := func(th: float) -> float: return (0.02 if pehmea else 0.026) + 0.006 * absf(sin(th))
	var kupu := func(k: float, t: float, dy: float) -> PackedVector3Array:  # k = laajuus, t = korkeus reunuksesta reunaan
		return _rengas(func(th: float) -> Vector2: return Vector2(rx, rz) + Vector2.ONE * ((leve.call(th) as float) * k + 0.001),
			func(th: float) -> float: return lerpf(h - 0.002, reuna_y.call(th), t) + dy)
	var osat := [kupu.call(0.0, 0.0, 0.0), kupu.call(0.12, 0.16, 0.0), kupu.call(0.34, 0.4, 0.0), kupu.call(0.66, 0.7, 0.0), kupu.call(0.95, 0.94, 0.0), kupu.call(1.0, 1.0, 0.0)]
	if pehmea:  # pullein kohta heti reunuksen yllä, siitä pyöreästi lakeen
		osat = [kupu.call(0.0, 0.0, 0.0), kupu.call(0.45, 0.03, 0.0), kupu.call(0.85, 0.14, 0.0), kupu.call(1.0, 0.32, 0.0), kupu.call(1.0, 0.55, 0.0), kupu.call(0.8, 0.76, 0.0), kupu.call(0.4, 0.92, 0.0), kupu.call(-0.1, 1.0, 0.0)]
	for s: float in [0.96, 0.82, 0.6, 0.35, 0.1, 0.0005]:
		osat.append(_rengas(func(th: float) -> Vector2: return (Vector2(rx, rz) + Vector2.ONE * (leve.call(th) as float) * (-0.1 if pehmea else 1.0)) * s,
			func(th: float) -> float: return lerpf(laki + 0.004, reuna_y.call(th), pow(s, 2.0)) + 0.006 * (1.0 - pow(s, 6.0))))
	u.loft(osat, kangas, false, 60.0)
	var tere := []
	for i in SEG:
		var th := TAU * i / SEG
		var l: float = (leve.call(th) as float) + 0.0012
		tere.append(Vector3(sin(th) * (rx + l), reuna_y.call(th), -cos(th) * (rz + l)))
	if not pehmea:
		u.putki(tere, 0.0021, _kangas(o.tere), 6, 1, true)
	# Lippa: kiiltonahkaa, kaartuu otsan myötä ja laskee eteen.
	var lev := deg_to_rad(66.0)
	_lippa(u, rx, rz, 0.056, 66.0, 0.5, _kiilto())
	# Punos lipan juuressa ja napit sen päissä.
	var pts := []
	for i in 19:
		var a := lerpf(-lev * 0.98, lev * 0.98, i / 18.0)
		pts.append(Vector3(sin(a) * (rx + 0.0055), 0.0115, -cos(a) * (rz + 0.0055)))
	var punos := _metalli(o.punos)
	for v: float in [0.0, PI]:  # kaksi säiettä kiertää toisiaan
		var sae := []
		for i in 73:
			var f := i / 72.0 * 18.0
			var p: Vector3 = (pts[mini(int(f), 17)] as Vector3).lerp(pts[mini(int(f) + 1, 18)], f - int(f))
			var ul := Vector3(p.x, 0, p.z).normalized()
			sae.append(p + (Vector3.UP * cos(i * 0.9 + v) + ul * sin(i * 0.9 + v)) * 0.0016)
		u.putki(sae, 0.0021, punos, 5, 1)
	for p: Vector3 in [pts[0], pts[18]]:
		u.sorvi(p, Vector3(p.x, 0, p.z), [Vector2(0.0065, -0.002), Vector2(0.0065, 0.002), Vector2(0.004, 0.004), Vector2(0, 0.0045)], punos, 12)
	if o.merkki != "":
		_merkki(u, o.merkki, Vector3(0, h + 0.016, -(rz + 0.0145)), Vector3(0, -0.32, -1.0))
	return u.verkko()


## Poliisin suikka (käyttäjän kaksi kuvaa 2026-12-22): tummansininen villa, edestä korkein ja takaa matala venemäinen kupu,
## jonka päällä kulkee pitkittäinen painauma, ja ylös käännetty laita, jonka sininen tere laskee edessä alas. Reuna istuu
## otsalla ja juuri korvien yllä. malli "metalli" = vanhempi: musta nahkahihna napista nappiin ja metallinen havuseppele;
## "kangas" = uudempi: ei hihnaa, kirjailtu kangasmerkki, jossa kokardi, seppele ja leijonakilpi.
## Kuvun poikkileikkaukset: (leveys, pituus, korkeus) osuuksina.
const SUIKKA_KUPU := [Vector3(1.0, 1.0, 0.0), Vector3(1.0, 1.0, 0.22), Vector3(0.985, 0.997, 0.42), Vector3(0.95, 0.99, 0.6), Vector3(0.885, 0.977, 0.76), Vector3(0.8, 0.957, 0.87),
	Vector3(0.69, 0.925, 0.945), Vector3(0.56, 0.86, 0.985), Vector3(0.42, 0.75, 1.0), Vector3(0.29, 0.58, 1.0), Vector3(0.17, 0.38, 1.0), Vector3(0.07, 0.17, 1.0), Vector3(0.0, 0.0, 1.0)]


## Kuvun koko (leveys, pituus) korkeusosuudella f.
static func _suikka_koko(f: float) -> Vector2:
	for i in SUIKKA_KUPU.size() - 1:
		var a: Vector3 = SUIKKA_KUPU[i]
		var b: Vector3 = SUIKKA_KUPU[i + 1]
		if f <= b.z:
			var t := (f - a.z) / (b.z - a.z)
			return Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t))
	return Vector2(0.42, 0.75)


## Korkeus pituussuunnassa (zn = -1 otsa, 1 niska): korkein edessä, laskee kaarella taakse.
static func _suikka_kaari(zn: float) -> float:
	return 1.0 - (0.2 * pow((zn + 0.4) / 1.4, 2.0) if zn > -0.4 else 0.05 * pow((zn + 0.4) / 0.6, 2.0))


static func suikka(c: Node3D, malli := "metalli") -> Node3D:
	var s := _sovita(c, 0.078, 0.0097, 9.0, -3.0)
	return _pue(c, "Suikka", malli, s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var vari := Color(0.085, 0.1, 0.19)
		var kangas := _kangas(vari)
		var laki := float(s.d) + 0.022
		var seg := 96
		var pinta := func(lisa: float, y: float, th: float) -> Vector3:  # seinän piste: y = korkeus ennen kaarta
			var k := _suikka_koko(clampf(y / laki, 0.0, 0.94))
			return Vector3(sin(th) * (rx * k.x + lisa), y * _suikka_kaari(-cos(th)), -cos(th) * (rz * k.y + lisa))
		var osat := []
		for v: Vector3 in SUIKKA_KUPU:
			var q := PackedVector3Array()
			var w := smoothstep(0.82, 1.0, v.z)
			for i in seg:
				var th := TAU * i / seg
				var p := Vector3(sin(th) * (rx * v.x + 0.001 * (1.0 - w)), 0, -cos(th) * (rz * v.y + 0.001 * (1.0 - w)))
				p.y = v.z * laki * _suikka_kaari(p.z / rz)
				p.y -= w * 0.0095 * exp(-pow(p.x / (rx * 0.17), 2.0)) * (1.0 - 0.75 * smoothstep(-0.25, 0.5, p.z / rz))  # takana tukka on lähellä: painauma loivenee
				q.append(p)
			osat.append(q)
		u.loft(osat, kangas, false, 55.0)
		# Käännetty laita: sivuilla korkea; edessä vanhemmassa S-kaari hihnan yläpuolelle, uudemmassa suora lasku merkin alle.
		var metalli := malli == "metalli"
		var reuna := func(th: float) -> float:
			var w := absf(wrapf(th, -PI, PI))
			return lerpf(0.0275, 0.066, smoothstep(0.52, 0.9, w)) if metalli else lerpf(0.02, 0.0665, smoothstep(0.2, 1.05, w))
		var laita := func(lisa: float, t: float) -> PackedVector3Array:
			var q := PackedVector3Array()
			for i in seg:
				var th := TAU * i / seg
				q.append(pinta.call(lisa, t * (reuna.call(th) as float), th))
			return q
		u.loft([laita.call(-0.003, 0.0), laita.call(0.0026, 0.0), laita.call(0.0038, 0.03), laita.call(0.0042, 0.3), laita.call(0.0042, 0.65), laita.call(0.0042, 0.98), laita.call(0.0032, 1.0), laita.call(0.0, 1.0)],
			kangas, false, 60.0)
		var kaari := []
		for i in seg:
			var th := TAU * i / seg
			kaari.append(pinta.call(0.0036, reuna.call(th), th))
		u.putki(kaari, 0.0018 if metalli else 0.0014, _kangas(Color(0.1, 0.42, 0.85) if metalli else Color(0.07, 0.24, 0.62)), 7, 1, true)
		if metalli:
			_suikan_hihna(u, pinta)
		# Merkki taivutetaan kuvun pintaan: merkin (x, y) kuvun kylkeä pitkin ja z siitä ulospäin.
		var m := Muoto.new()
		_merkki(m, "poliisi" if metalli else "poliisi_kangas", Vector3.ZERO, Vector3(0, 0, -1))
		var y0 := 0.0535 if metalli else 0.0455
		var pohja := 0.0022 if metalli else 0.005
		u.liita(m, func(p: Vector3, n: Vector3) -> Array:
			var y := y0 + p.y
			var k := _suikka_koko(clampf(y / laki, 0.0, 0.94))
			var th := asin(clampf(p.x / (rx * k.x), -0.95, 0.95))
			var a := atan2(sin(th) / (rx * k.x), cos(th) / (rz * k.y))
			var pp: Vector3 = pinta.call(pohja - p.z, y, th)
			return [pp, Vector3(n.x * cos(a) - n.z * sin(a), n.y, n.x * sin(a) + n.z * cos(a))])
		return u.verkko())


static func _suikan_hihna(u: Muoto, pinta: Callable) -> void:
	var hihna := []
	for i in 41:
		var th := lerpf(-1.72, 1.72, i / 40.0)
		var q := PackedVector3Array()
		for r: Vector2 in [Vector2(0.0036, 0.0085), Vector2(0.0056, 0.0085), Vector2(0.0062, 0.0105), Vector2(0.0062, 0.0205), Vector2(0.0056, 0.0225), Vector2(0.0036, 0.0225)]:
			q.append(pinta.call(r.x, r.y, th))
		hihna.append(q)
	u.loft(hihna, _kiilto(), true, 50.0)
	for sx: float in [-1.0, 1.0]:
		var solki := []
		for i in 4:
			var th := sx * lerpf(1.36, 1.42, i / 3.0)
			var q := PackedVector3Array()
			for r: Vector2 in [Vector2(0.0036, 0.0068), Vector2(0.008, 0.0068), Vector2(0.0086, 0.0085), Vector2(0.0086, 0.0225), Vector2(0.008, 0.0242), Vector2(0.0036, 0.0242)]:
				q.append(pinta.call(r.x, r.y, th))
			solki.append(q)
		u.loft(solki, _kiilto(), true, 50.0)
		var np: Vector3 = pinta.call(0.005, 0.0158, sx * 1.72)
		u.sorvi(np, Vector3(sx * 0.98, 0.0, 0.1), [Vector2(0.0088, -0.003), Vector2(0.0088, 0.0014), Vector2(0.0078, 0.0024), Vector2(0.0072, 0.0021), Vector2(0.0058, 0.0034), Vector2(0.003, 0.0046), Vector2(0, 0.005)],
			_metalli(Color(0.8, 0.81, 0.83)), 16)


## Lippa reunuksen etureunaan: pit = pituus keskellä, puoli = kaaren puolikas asteina, lasku = kaltevuus eteen.
static func _lippa(u: Muoto, rx: float, rz: float, pit0: float, puoli: float, lasku: float, mat: Material) -> void:
	var lev := deg_to_rad(puoli)
	var n := 24
	var g := []
	for i in n + 1:
		var a := lerpf(-lev, lev, float(i) / n)
		var s := float(i) / n * 2.0 - 1.0
		var pit := pit0 * pow(maxf(1.0 - pow(absf(s), 2.6), 0.0), 0.62)
		var juuri := Vector3(sin(a) * (rx + 0.001), 0.006, -cos(a) * (rz + 0.001))
		var ulos := Vector3(sin(a) * 0.45, 0, -cos(a)).normalized()
		var r := PackedVector3Array()
		for k in 6:
			var t := k / 5.0
			r.append(juuri + ulos * pit * t + Vector3(0, -lasku * pit * t - 0.16 * pit * t * t + 0.006 * (1.0 - s * s) * sin(PI * t), 0))
		for k in range(5, -1, -1):
			r.append(r[k] + Vector3(0, -0.0024, 0))
		g.append(r)
	u.loft(g, mat, true, 30.0)


## Kangasmerkin reunaviivan vasen puoli ylhäältä alas (m, keskipisteestä): pyöreä yläosa kokardille, olat ja kapeneva alaosa.
const KANGASMERKKI := [Vector2(-0.0022, 0.039), Vector2(-0.0072, 0.0372), Vector2(-0.0108, 0.0332), Vector2(-0.0122, 0.028), Vector2(-0.0122, 0.0215), Vector2(-0.0138, 0.0165), Vector2(-0.0185, 0.0125),
	Vector2(-0.0228, 0.0085), Vector2(-0.0248, 0.003), Vector2(-0.025, -0.008), Vector2(-0.0248, -0.02), Vector2(-0.0235, -0.0285), Vector2(-0.0195, -0.0345), Vector2(-0.012, -0.038), Vector2(-0.004, -0.0392)]
## Lakkimerkin havut oikealla puolella: [tyvi, kärki, puolileveys] merkin tasossa (m, keskipisteestä).
const HAVUT := [[Vector2(0.003, -0.0214), Vector2(0.0208, -0.0236), 0.0031], [Vector2(0.005, -0.0202), Vector2(0.0242, -0.0163), 0.0034],
	[Vector2(0.009, -0.0172), Vector2(0.0258, -0.0078), 0.0036], [Vector2(0.0128, -0.011), Vector2(0.0252, 0.0028), 0.0036], [Vector2(0.0104, -0.0145), Vector2(0.0122, 0.0025), 0.003],
	[Vector2(0.0154, -0.003), Vector2(0.0212, 0.0152), 0.0036], [Vector2(0.0152, -0.001), Vector2(0.0106, 0.0134), 0.0029], [Vector2(0.0142, 0.0092), Vector2(0.0026, 0.0222), 0.0033]]
## Vaakunaleijona yksinkertaistettuna katsojan vasemmalle (-x) päin, -1..1 kilven sisällä.
const LEIJONA := [Vector2(-0.42, 0.52), Vector2(-0.3, 0.7), Vector2(-0.02, 0.76), Vector2(0.16, 0.6), Vector2(0.3, 0.25), Vector2(0.26, -0.1), Vector2(0.34, -0.28), Vector2(0.52, -0.2), Vector2(0.48, 0.2),
	Vector2(0.58, 0.46), Vector2(0.78, 0.4), Vector2(0.66, 0.12), Vector2(0.72, -0.28), Vector2(0.46, -0.5), Vector2(0.52, -0.76), Vector2(0.16, -0.8), Vector2(0.2, -0.6), Vector2(0.02, -0.42), Vector2(-0.18, -0.54),
	Vector2(-0.3, -0.8), Vector2(-0.62, -0.76), Vector2(-0.44, -0.6), Vector2(-0.36, -0.32), Vector2(-0.12, -0.12), Vector2(-0.14, 0.06), Vector2(-0.44, -0.06), Vector2(-0.66, 0.08), Vector2(-0.54, 0.2), Vector2(-0.2, 0.26),
	Vector2(-0.22, 0.38), Vector2(-0.5, 0.4)]


## Yksi kuusenhavu: kapea tyvi, leveä pyöreä kärki ja harjanne keskellä.
static func _havu(u: Muoto, a: Vector2, b: Vector2, lev: float, mat: Material) -> void:
	var s := (b - a).normalized()
	var n := Vector2(-s.y, s.x)
	var r := []
	for t: Vector2 in [Vector2(0, 0.22), Vector2(0.2, 0.5), Vector2(0.45, 0.82), Vector2(0.68, 1.0), Vector2(0.85, 0.86), Vector2(0.95, 0.52), Vector2(1.0, 0.12)]:
		var p := a.lerp(b, t.x)
		r.append(Muoto.soikio(Vector3(p.x, p.y, -0.0008), Vector3(n.x, n.y, 0) * lev * t.y, Vector3(0, 0, -0.0022) * (0.35 + 0.65 * t.y), 8, 1.5))
	u.loft(r, mat, true, 50.0)


## Havuseppele ja leijonakilpi: seppeleen, reunuksen ja leijonan sekä kilven pohjan materiaali; ilman_tappia = kilpi kankaalla.
static func _seppele(u: Muoto, havu: Material, reunus: Material, pohja: Material, ilman_tappia: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for h: Array in HAVUT:
			_havu(u, Vector2(sx * h[0].x, h[0].y), Vector2(sx * h[1].x, h[1].y), h[2], havu)
		u.putki([Vector3(0, -0.0212, 0), Vector3(sx * 0.0075, -0.0182, 0), Vector3(sx * 0.0135, -0.0085, 0), Vector3(sx * 0.0158, 0.002, 0), Vector3(sx * 0.0135, 0.011, 0)], 0.001, havu, 6, 4)
	u.loft([Muoto.soikio(Vector3(-0.0032, -0.0212, -0.0006), Vector3(0, 0.0034, 0), Vector3(0, 0, 0.0026), 10, 3.0), Muoto.soikio(Vector3(0.0032, -0.0212, -0.0006), Vector3(0, 0.0034, 0), Vector3(0, 0, 0.0026), 10, 3.0)], havu)
	if ilman_tappia < 0.5:
		u.loft([Muoto.soikio(Vector3(0, -0.021, -0.0016), Vector3(0.0013, 0, 0), Vector3(0, 0, 0.0008), 6, 4.0), Muoto.soikio(Vector3(0, -0.008, -0.0016), Vector3(0.0013, 0, 0), Vector3(0, 0, 0.0008), 6, 4.0)], havu)
	u.loft([_kilpirengas(1.0, 0.0005), _kilpirengas(1.0, -0.0028), _kilpirengas(0.94, -0.0034)], reunus)
	u.loft([_kilpirengas(0.88, -0.003), _kilpirengas(0.88, -0.0037)], pohja)
	var leijona := []
	for z: float in [-0.0035, -0.0044]:
		var q := PackedVector3Array()
		for p: Vector2 in LEIJONA:
			q.append(Vector3(-p.x * 0.0072, 0.0018 + p.y * 0.0098, z))
		leijona.append(q)
	u.loft(leijona, reunus, true, 30.0)
	u.tanko(Vector3(0.0045, 0.0092, -0.004), Vector3(-0.0045, 0.0102, -0.004), 0.00045, reunus, 0.0003, 5)  # miekka pään yllä
	for r: Vector2 in [Vector2(-0.0058, 0.0088), Vector2(0.0058, 0.0078), Vector2(-0.0062, 0.0005), Vector2(0.0062, -0.001), Vector2(-0.0052, -0.0055), Vector2(0.005, -0.006)]:
		u.sorvi(Vector3(r.x, r.y, -0.0036), Vector3(0, 0, -1), [Vector2(0.0007, 0), Vector2(0.0005, 0.0005), Vector2(0, 0.0007)], reunus, 6)


## Kilven reunaviiva koossa k tasolla z: suora yläreuna, alareunassa kaari ja kärki.
static func _kilpirengas(k: float, z: float) -> PackedVector3Array:
	var q := PackedVector3Array()
	for p: Vector2 in [Vector2(-0.0086, 0.0132), Vector2(0.0086, 0.0132), Vector2(0.0086, 0.0), Vector2(0.0085, -0.0065), Vector2(0.0074, -0.0084), Vector2(0.0035, -0.0091), Vector2(0.0, -0.0104),
			Vector2(-0.0035, -0.0091), Vector2(-0.0074, -0.0084), Vector2(-0.0085, -0.0065), Vector2(-0.0086, 0.0)]:
		q.append(Vector3(p.x * k, 0.0014 + (p.y - 0.0014) * k, z))
	return q


## Lakkimerkki: poliisi = soikea hopeinen seppele, sininen kenttä ja kultainen miekka.
static func _merkki(u: Muoto, laji: String, p: Vector3, suunta: Vector3, k := 1.0) -> void:
	var vanha := u.tf
	var ak := suunta.normalized()
	var x := Vector3.UP.cross(-ak).normalized()
	u.tf = Transform3D(Basis(x, (-ak).cross(x), -ak) * Basis.from_scale(Vector3.ONE * k), p)  # merkin taso xy, ulospäin -z
	match laji:
		"poliisi":  # hopeinen havuseppele ja punainen leijonakilpi, n. 50 x 50 mm
			_seppele(u, _metalli(Color(0.74, 0.74, 0.73)), _metalli(Color(0.74, 0.74, 0.73)), _metalli(Color(0.72, 0.035, 0.03)), 0.0)
		"poliisi_kangas":  # kirjailtu kangasmerkki 50 x 78 mm: musta pohja, kokardi, valkohopeinen seppele ja kultaleijona
			var piiri := PackedVector3Array()
			for kk in KANGASMERKKI.size() * 2:
				var v: Vector2 = KANGASMERKKI[kk] if kk < KANGASMERKKI.size() else KANGASMERKKI[KANGASMERKKI.size() * 2 - 1 - kk] * Vector2(-1, 1)
				piiri.append(Vector3(v.x, v.y, 0))
			var tausta := []
			for r: Vector2 in [Vector2(1.0, 0.003), Vector2(1.0, -0.0006), Vector2(0.85, -0.0009), Vector2(0.6, -0.001), Vector2(0.35, -0.001), Vector2(0.12, -0.001), Vector2(0.0, -0.001)]:
				var q := PackedVector3Array()
				for v: Vector3 in piiri:
					q.append(Vector3(v.x * r.x, lerpf(-0.006, v.y, r.x), r.y))
				tausta.append(q)
			u.loft(tausta, _kangas(Color(0.045, 0.05, 0.085)), false, 60.0)
			u.putki(Array(piiri), 0.0013, _kangas(Color(0.02, 0.02, 0.024)), 6, 1, true)
			var lanka := _kangas(Color(0.84, 0.84, 0.82))
			var sm := u.tf
			u.tf = sm * Transform3D(Basis.from_scale(Vector3(0.84, 0.92, 0.8)), Vector3(0, -0.0125, -0.0012))
			_seppele(u, lanka, _metalli(Color(0.83, 0.63, 0.24)), _kangas(Color(0.4, 0.03, 0.03)), 1.0)
			u.tf = sm * Transform3D(Basis(), Vector3(0, 0.0265, -0.0012))
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0088, -0.0005), Vector2(0.0088, 0.0006), Vector2(0.0078, 0.0013), Vector2(0.0062, 0.0009)], lanka, 20)
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0063, 0.0007), Vector2(0.0054, 0.0013), Vector2(0.0044, 0.0009)], _kangas(Color(0.05, 0.25, 0.68)), 20)
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0046, 0.0008), Vector2(0.0025, 0.0014), Vector2(0, 0.0015)], lanka, 20)
			u.tf = sm
		"kokardi":  # sinivalkoinen kokardi hopeisella reunalla
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0135, -0.004), Vector2(0.0135, 0.001), Vector2(0.0122, 0.0022), Vector2(0.0105, 0.0022)], _metalli(Color(0.8, 0.81, 0.83)), 24)
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.011, 0.0015), Vector2(0.0078, 0.0024)], _kangas(Color(0.93, 0.93, 0.92)), 24)
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0078, 0.0024), Vector2(0.0042, 0.003)], _kangas(Color(0.06, 0.18, 0.55)), 24)
			u.sorvi(Vector3.ZERO, Vector3(0, 0, -1), [Vector2(0.0042, 0.003), Vector2(0.002, 0.0037), Vector2(0, 0.0038)], _kangas(Color(0.93, 0.93, 0.92)), 24)
		"ankkuri":  # kullattu ankkuri ja köysirengas
			var kulta := _metalli(Color(0.85, 0.66, 0.22))
			var keha := []
			for i in 24:
				var a := TAU * i / 24.0
				keha.append(Vector3(cos(a) * 0.0145, sin(a) * 0.0155, -0.001))
			u.putki(keha, 0.0017, kulta, 6, 1, true)
			u.tanko(Vector3(0, -0.0105, -0.002), Vector3(0, 0.007, -0.002), 0.0013, kulta, -1.0, 6)
			u.tanko(Vector3(-0.0045, 0.0045, -0.002), Vector3(0.0045, 0.0045, -0.002), 0.001, kulta, -1.0, 6)
			var silma := []
			for i in 10:
				var a := TAU * i / 10.0
				silma.append(Vector3(cos(a) * 0.0024, 0.0095 + sin(a) * 0.0024, -0.002))
			u.putki(silma, 0.0008, kulta, 5, 1, true)
			var kaari := []
			for i in 9:
				var a := lerpf(-PI * 0.92, -PI * 0.08, i / 8.0)
				kaari.append(Vector3(cos(a) * 0.008, -0.003 + sin(a) * 0.0078, -0.002))
			u.putki(kaari, 0.0013, kulta, 6, 1)
	u.tf = vanha


# --- Neulepipo ----------------------------------------------------------------------------------------------------------

## Neulottu pipo: resorikäänne, resorikupu, joka poimuttuu laelle, ja lankatupsu. o: kaanne = käänteen väri, tupsu = tupsun
## väri tai null (ei tupsua), raita = kuvun raidan väri.
static func pipo(c: Node3D, vari: Color, o := {}) -> Node3D:
	var s := _sovita(c, 0.088, 0.006, 9.0)
	var kaanne: Color = o.get("kaanne", vari.darkened(0.25))
	var tupsu: Variant = o.get("tupsu", Color(0.93, 0.91, 0.86))
	var raita: Variant = o.get("raita", null)
	var mi := _pue(c, "Pipo", "%s/%s/%s" % [vari.to_html(), kaanne.to_html(), raita], s,
		func() -> ArrayMesh: return _pipo_verkko(s.rx, s.rz, s.d, vari, kaanne, raita))
	if tupsu != null:
		_tupsu(mi, float(s.d) + 0.043, tupsu)
	return mi


static func _pipo_verkko(rx: float, rz: float, d: float, vari: Color, kaanne: Color, raita: Variant) -> ArrayMesh:
	var u := Muoto.new()
	var kylkia := 44  # resorin kylkiä pään ympäri
	var seg := kylkia * 4
	var ren := func(lisa: float, k: float, y: float, resori: float, poimu: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for i in seg:
			var th := TAU * i / seg
			var r := 1.0 + poimu * (0.5 * cos(th * 9.0) + 0.5 * cos(th * 14.0 + 1.0))
			var l := lisa + resori * cos(th * kylkia)
			q.append(Vector3(sin(th) * (rx + l) * k * r, y + poimu * 0.012 * cos(th * 9.0), -cos(th) * (rz + l) * k * r))
		return q
	# Käänne: kaksinkertainen resori, pyöreä ala- ja yläreuna.
	var h := 0.05
	u.loft([ren.call(-0.0008, 1.0, 0.004, 0.0, 0.0), ren.call(0.001, 1.0, 0.0, 0.0008, 0.0), ren.call(0.0055, 1.0, 0.002, 0.0015, 0.0), ren.call(0.0075, 1.0, 0.009, 0.0017, 0.0),
		ren.call(0.008, 1.0, h * 0.5, 0.0017, 0.0), ren.call(0.0075, 1.0, h - 0.008, 0.0017, 0.0), ren.call(0.005, 1.0, h - 0.001, 0.0014, 0.0), ren.call(0.0005, 1.0, h, 0.0005, 0.0)], _kangas(kaanne), false, 80.0)
	# Kupu: pään myötäinen, vähän väljä, resori kapenee laelle ja neule poimuttuu tupsun juureen.
	var laki := d + 0.022
	var osat := []
	for i in 15:
		var a := lerpf(0.0, PI * 0.5, i / 14.0)
		var k := maxf(pow(cos(a), 0.68), 0.003)
		osat.append(ren.call(0.0035, k, lerpf(h - 0.006, laki, sin(a)), 0.0011 * minf(1.0, k * 1.6), 0.09 * smoothstep(0.55, 1.4, a)))
	if raita == null:
		u.loft(osat, _kangas(vari), false, 80.0)
	else:
		u.loft(osat.slice(0, 3), _kangas(vari), false, 80.0)
		u.loft(osat.slice(2, 6), _kangas(raita), false, 80.0)
		u.loft(osat.slice(5), _kangas(vari), false, 80.0)
	return u.verkko()


## Lankatupsu laelle: pallo langanpäitä samoina kerroksina kuin karvalakin turkis.
static func _tupsu(p: Node3D, y: float, vari: Color) -> void:
	var m: ArrayMesh = Lukko.hae(_verkot, "tupsu")
	if m == null:
		var g := []
		for i in 11:
			var ps := lerpf(-PI * 0.5, PI * 0.5, i / 10.0)
			g.append(_rengas(func(_t: float) -> Vector2: return Vector2.ONE * 0.022 * maxf(cos(ps), 0.02), func(_t: float) -> float: return 0.02 * sin(ps), 20))
		m = _turkis(g, 0.013, 8, 0.003, 0.0)
		Lukko.aseta(_verkot, "tupsu", m)
	var t := MeshInstance3D.new()
	t.name = "Tupsu"
	t.mesh = m
	t.material_override = _karvat(vari.darkened(0.12), vari.lightened(0.3), 0.003)
	t.position = Vector3(0, y, 0)
	p.add_child(t)


static func _karvat(juuri: Color, karki: Color, ruutu := 0.0015) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/turkis.gdshader")
	mat.set_shader_parameter("juuri", juuri)
	mat.set_shader_parameter("karki", karki)
	mat.set_shader_parameter("ruutu", ruutu)
	return mat


# --- Karvalakki ---------------------------------------------------------------------------------------------------------

## Karvalakki korvaläpät ylhäällä: turkisreunus (otsaläppä ja sivuläpät), kangas- tai nahkakupu ja nauha solmittuna laelle.
## turkis = karvan väri, kangas = kuvun väri, merkki = "" tai lakkimerkin laji (poliisi).
static func karvalakki(c: Node3D, turkis: Color, kangas := Color(0.16, 0.12, 0.09), merkki := "") -> Node3D:
	var s := _sovita(c, 0.082, 0.007, 6.0)
	var mi := _pue(c, "Karvalakki", "%s/%s" % [kangas.to_html(), merkki], s, func() -> ArrayMesh: return _karva_kupu(s.rx, s.rz, s.d, kangas, merkki))
	var avain := "turkis/%.3f/%.3f/%.3f" % [s.rx, s.rz, s.d]
	var m: ArrayMesh = Lukko.hae(_verkot, avain)
	if m == null:
		m = _turkis(_karva_reunus(s.rx, s.rz, s.d), 0.017)
		Lukko.aseta(_verkot, avain, m)
	var t := MeshInstance3D.new()
	t.name = "Turkis"
	t.mesh = m
	t.material_override = _karvat(turkis.darkened(0.55), turkis.lightened(0.25))
	mi.add_child(t)
	return mi


static func _karva_kupu(rx: float, rz: float, d: float, kangas: Color, merkki: String) -> ArrayMesh:
	var u := Muoto.new()
	var laki := d + 0.02
	var osat := []
	for i in 11:
		var a := lerpf(0.0, PI * 0.5, i / 10.0)
		var k := maxf(pow(cos(a), 0.6), 0.004)
		osat.append(_rengas(func(_t: float) -> Vector2: return Vector2(rx + 0.004, rz + 0.004) * k, func(_t: float) -> float: return lerpf(0.004, laki, pow(sin(a), 0.9))))
	u.loft(osat, _kangas(kangas), false, 60.0)
	# Läppien nauha: solmu ja kaksi lenkkiä laella.
	var musta := _kangas(Color(0.04, 0.035, 0.03))
	for sx: float in [-1.0, 1.0]:
		u.putki([Vector3(sx * rx * 1.0, laki - 0.03, 0.014), Vector3(sx * rx * 0.82, laki - 0.006, 0.01), Vector3(sx * rx * 0.45, laki + 0.003, 0.004), Vector3(0, laki + 0.004, 0)], 0.0022, musta, 6)
		u.putki([Vector3(0, laki + 0.005, 0), Vector3(sx * 0.016, laki + 0.012, -0.012), Vector3(sx * 0.03, laki + 0.007, -0.006), Vector3(sx * 0.016, laki + 0.004, 0.004), Vector3(0, laki + 0.005, 0)], 0.0018, musta, 6)
	u.sorvi(Vector3(0, laki + 0.001, 0), Vector3.UP, [Vector2(0.005, 0), Vector2(0.006, 0.003), Vector2(0.004, 0.007), Vector2(0, 0.008)], musta, 10)
	if merkki != "":
		_merkki(u, merkki, Vector3(0, 0.04, -(rz + 0.038)), Vector3(0, 0.12, -1.0))
	return u.verkko()


## Turkisreunuksen poikkileikkaus kierrettynä pään ympäri: otsaläppä edessä, sivuläpät korkeampina ja laelle kääntyvinä,
## välissä lovi. Renkaat sisäreunan alta ulkokautta sisäreunan päälle.
static func _karva_reunus(rx: float, rz: float, d: float) -> Array:
	var g := []
	var n := 14
	for i in n + 1:
		var t := float(i) / n
		g.append(_rengas(func(th: float) -> Vector2:
			var w := absf(wrapf(th, -PI, PI))
			var lovi := 1.0 - 0.6 * exp(-pow((w - 0.9) / 0.13, 2.0))
			var a := lerpf(-PI * 0.62, PI * 0.95, t)
			var sivu := smoothstep(0.8, 1.0, w)
			return Vector2(rx, rz) + Vector2.ONE * (0.012 + 0.02 * cos(a) * lovi - 0.02 * sivu * smoothstep(0.75, 1.0, t)),
			func(th: float) -> float:
				var w := absf(wrapf(th, -PI, PI))
				var sivu := smoothstep(0.8, 1.0, w)
				var lovi := 1.0 - 0.25 * exp(-pow((w - 0.9) / 0.13, 2.0))
				var h := lerpf(0.066, d + 0.006, sivu) * lovi
				return -0.004 + h * (0.5 + 0.5 * sin(lerpf(-PI * 0.5, PI * 0.5, t)))))
	return g


## Turkis: pinnan renkaat (i pitkin poikkileikkausta, j ympäri) kerroksina ulospäin karvan pituuden verran. Karvat laskeutuvat
## kärjestä alaspäin. UV ruutuina (1,5 mm = yksi karva), väri r = kerroksen korkeus (turkis.gdshader).
static func _turkis(g: Array, pituus: float, kerroksia := 12, ruutu := 0.0015, lasku := 0.45) -> ArrayMesh:
	var ni := g.size()
	var nj: int = (g[0] as PackedVector3Array).size()
	var normaalit := []
	for i in ni:
		var rivi := PackedVector3Array()
		for j in nj:
			var di: Vector3 = g[mini(i + 1, ni - 1)][j] - g[maxi(i - 1, 0)][j]
			var dj: Vector3 = g[i][(j + 1) % nj] - g[i][(j - 1 + nj) % nj]
			rivi.append(di.cross(dj).normalized())
		normaalit.append(rivi)
	var keski := (g[ni / 2] as PackedVector3Array)
	if (normaalit[ni / 2][0] as Vector3).dot(keski[0]) < 0.0:
		for i in ni:
			for j in nj:
				normaalit[i][j] = -normaalit[i][j]
	var ymparys := 0.0
	for j in nj:
		ymparys += keski[j].distance_to(keski[(j + 1) % nj])
	var ru := roundf(ymparys / ruutu)
	var v := PackedFloat32Array([0.0])
	for i in range(1, ni):
		v.append(v[i - 1] + (g[i][nj / 4] as Vector3).distance_to(g[i - 1][nj / 4]) / ruutu)
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for k in kerroksia:
		var h := float(k) / (kerroksia - 1)
		var alku := pts.size()
		for i in ni:
			for j in nj + 1:
				var n: Vector3 = normaalit[i][j % nj]
				pts.append((g[i][j % nj] as Vector3) + (n + Vector3(0, -lasku, 0) * h).normalized() * pituus * h)
				nor.append(n)
				uv.append(Vector2(ru * j / nj, v[i]))
				col.append(Color(h, 0, 0))
		for i in ni - 1:
			for j in nj:
				var a := alku + i * (nj + 1) + j
				idx.append_array([a, a + 1, a + nj + 2, a, a + nj + 2, a + nj + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# --- Kokinhattu, olkihattu, huopahattu ----------------------------------------------------------------------------------

## Kokin korkea hattu: tärkätty reunus ja laskostettu, ylöspäin levenevä kupu.
static func kokinhattu(c: Node3D) -> Node3D:
	var s := _sovita(c, 0.08, 0.006, 9.0)
	return _pue(c, "Kokinhattu", "", s, func() -> ArrayMesh:
		var u := Muoto.new()
		var laskoksia := 30
		var seg := laskoksia * 4
		var ren := func(lisa: float, k: float, y: float, lask: float) -> PackedVector3Array:
			var q := PackedVector3Array()
			for i in seg:
				var th := TAU * i / seg
				var l: float = lisa + lask * [0.0, 1.0, 0.75, 0.2][i % 4]
				q.append(Vector3(sin(th) * (float(s.rx) + l) * k, y, -cos(th) * (float(s.rz) + l) * k))
			return q
		var valk := _kangas(Color(0.95, 0.95, 0.94))
		u.loft([ren.call(-0.003, 1.0, 0.003, 0.0), ren.call(0.003, 1.0, 0.0, 0.0), ren.call(0.0038, 1.0, 0.004, 0.0), ren.call(0.0045, 1.0, 0.056, 0.0), ren.call(0.003, 1.0, 0.06, 0.0), ren.call(-0.001, 1.0, 0.06, 0.0)], valk, false)
		var osat := []
		for i in 9:
			var t := i / 8.0
			osat.append(ren.call(lerpf(-0.001, 0.034, pow(t, 0.8)), 1.0, lerpf(0.057, 0.205, t), 0.006 * smoothstep(0.0, 0.3, t)))
		for i in range(1, 7):  # laki: laskokset keskelle, painunut hieman kuopalle
			var t := i / 6.0
			osat.append(ren.call(0.034, maxf(1.0 - t, 0.004), 0.205 + 0.006 * sin(PI * minf(t * 3.0, 1.0)) - 0.02 * smoothstep(0.1, 1.0, t), 0.006 * (1.0 - t)))
		u.loft(osat, valk, false, 28.0)
		return u.verkko())


## Leveälierinen olkihattu: punottu kierre erottuu harjanteina, lieri aaltoilee, nauha ja rusetin päät takana.
static func olkihattu(c: Node3D, nauha := Color(0.75, 0.04, 0.1), oljet := Color(0.86, 0.74, 0.47)) -> Node3D:
	var s := _sovita(c, 0.072, 0.007, 9.0)
	var mi := _pue(c, "Olkihattu", "%s/%s" % [nauha.to_html(), oljet.to_html()], s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var olki := _kangas(oljet)
		var lieri_y := func(th: float, l: float) -> float:  # l = etäisyys kuvusta
			var t := l / 0.17
			return 0.004 - 0.016 * t * t + 0.012 * t * sin(th * 2.0 + 0.7) + 0.006 * t * sin(th * 3.0 + 2.0)
		var g := []
		var lapia := 19
		for i in lapia * 2 + 1:
			var l := 0.17 * i / (lapia * 2.0)
			g.append(_rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l), func(th: float) -> float: return lieri_y.call(th, l) + (0.0011 if i % 2 == 1 else 0.0)))
		for l: float in [0.171, 0.169, 0.12, 0.06, -0.003]:
			g.append(_rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l), func(th: float) -> float: return lieri_y.call(th, l) - (0.0012 if l > 0.17 else 0.0028)))
		# Punos kulkee kierteenä: joka toinen kierros on tummempi, muuten lieri näyttää kaukaa sileältä levyltä.
		var olki2 := _kangas(oljet.darkened(0.16))
		u.loft(g, olki, false, 70.0, olki2)
		var laki := maxf(float(s.d) + 0.018, 0.09)
		var k := []
		for i in 41:
			var t := i / 40.0
			var y := laki * minf(t * 1.55, 1.0) if t < 0.62 else laki - 0.004 * smoothstep(0.62, 1.0, t)
			var r := lerpf(1.0, 0.9, minf(t * 1.55, 1.0)) if t < 0.62 else 0.9 * maxf(1.0 - pow((t - 0.62) / 0.38, 1.3), 0.003)
			var harja := 0.0011 if i % 2 == 1 else 0.0
			k.append(_rengas(func(_t: float) -> Vector2: return Vector2(rx + 0.002, rz + 0.002) * r + Vector2.ONE * (harja if t < 0.62 else 0.0), func(_t: float) -> float: return y + (harja if t >= 0.62 else 0.0)))
		u.loft(k, olki, false, 70.0, olki2)
		_nauha(u, rx + 0.0035, rz + 0.0035, 0.006, 0.034, 0.96, nauha, true)
		return u.verkko())
	mi.set_meta("hattu", true)  # leveä lierihattu: Contact.fit_back saa kallistaa sitä nojaa vasten
	return mi


## Hattunauha kuvun juuressa (y0..y1, yläreuna kapenee suhteella k) ja takana rusetti riippuvin päin.
static func _nauha(u: Muoto, rx: float, rz: float, y0: float, y1: float, k: float, vari: Color, rusetti: bool) -> void:
	var m := _kangas(vari)
	var ren := func(l: float, t: float) -> PackedVector3Array:
		var q := lerpf(1.0, k, t)
		return _rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l) * q, func(_t: float) -> float: return lerpf(y0, y1, t))
	u.loft([ren.call(-0.003, 0.0), ren.call(0.0, 0.0), ren.call(0.0008, 0.1), ren.call(0.0008, 0.9), ren.call(0.0, 1.0), ren.call(-0.003, 1.0)], m, false)
	if not rusetti:
		return
	var p := Vector3(0, (y0 + y1) * 0.5, rz + 0.003)
	for sx: float in [-1.0, 1.0]:
		var lenkki := []  # silmukka: litteä putki
		for i in 9:
			var t := i / 8.0
			var a := t * TAU
			lenkki.append(Muoto.soikio(p + Vector3(sx * 0.021 * (1.0 - cos(a)), 0.004 * sin(a) - 0.004 * (1.0 - cos(a)), 0.006 + 0.007 * sin(a)), Vector3(0, 0.0115 - 0.004 * absf(cos(a * 0.5)), 0), Vector3(sin(a * 0.5) * 0.0012, 0, 0.0012), 8))
		u.loft(lenkki, m, true)
		var paa := []  # riippuva pää
		for i in 5:
			var t := i / 4.0
			paa.append(Muoto.soikio(p + Vector3(sx * (0.004 + 0.018 * t), -0.004 - 0.016 * t, 0.007 + 0.075 * t), Vector3(0.0095, 0, 0), Vector3(0, 0.0009, 0.0), 8))
		u.loft(paa, m, true)
	u.runko([[p.z + 0.001, p.y + 0.007, p.y - 0.007, 0.005], [p.z + 0.009, p.y + 0.0085, p.y - 0.0085, 0.0065], [p.z + 0.013, p.y + 0.006, p.y - 0.006, 0.004]], m, 12)


## Huopahattu: pyöreä kupu loivalla painaumalla, kapea lieri (reuna rullattu) ja nauha rusetteineen kyljessä. Permanentin päällä
## (Looks.add_perm, meta "permis") hattu istuu korkeammalla ja on väljempi kuin paljaassa päässä.
static func huopahattu(c: Node3D, vari: Color, k := 1.0) -> Node3D:
	var permis := c.has_meta("permis")
	# MPFB-mummon permanentti (kampaus.gd "mummo") painuu hatun alle, mutta tuuhea tukka vaatii väljemmän hatun.
	var s := _sovita(c, 0.046 if permis else 0.074, 0.02 if c.get("kampaus") == "mummo" else 0.011, 3.0)
	if permis:
		s.rx = maxf(s.rx, 0.103 * k)
		s.rz = maxf(s.rz, 0.106 * k)
	return _pue(c, "Huopahattu", vari.to_html(), s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var huopa := _kangas(vari)
		var laki := maxf(float(s.d) + 0.02, 0.078)
		var ren := func(l: float, q: float, y: float, kaltevuus: float) -> PackedVector3Array:
			return _rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l) * q, func(th: float) -> float: return y - kaltevuus * (0.6 + 0.4 * cos(th)))
		u.loft([ren.call(0.0, 0.985, 0.0, 0.0), ren.call(0.002, 1.0, 0.002, 0.0), ren.call(0.012, 1.0, 0.002, 0.002), ren.call(0.024, 1.0, -0.001, 0.005), ren.call(0.033, 1.0, -0.004, 0.009), ren.call(0.036, 1.0, -0.005, 0.0085),
			ren.call(0.0365, 1.0, -0.0075, 0.0095), ren.call(0.033, 1.0, -0.009, 0.0105), ren.call(0.02, 1.0, -0.004, 0.005), ren.call(-0.002, 1.0, -0.002, 0.0)], huopa, false, 60.0)
		var osat := []
		for i in 15:
			var a := lerpf(0.0, PI * 0.5, i / 14.0)
			var q := maxf(pow(cos(a), 0.45), 0.003)
			osat.append(ren.call(0.002, q * lerpf(1.0, 0.94, sin(a)), laki * pow(sin(a), 0.95) - 0.008 * smoothstep(0.7, 0.15, q), 0.0))
		u.loft(osat, huopa, false, 60.0)
		_nauha(u, rx + 0.0035, rz + 0.0035, 0.003, 0.024, 0.985, vari.darkened(0.65), false)
		for sx: float in [-1.0, 1.0]:  # litteä rusetti oikeassa kyljessä
			u.runko([[0.0, 0.0205, 0.0065, 0.0], [0.004, 0.0215, 0.0055, 0.003], [0.016, 0.0235, 0.0035, 0.0035], [0.019, 0.022, 0.005, 0.0015]].map(func(o: Array) -> Array: return [o[0] * sx + 0.012, o[1], o[2], o[3]]),
				_kangas(vari.darkened(0.65)), 10, 2.6, rx + 0.0065)
		return u.verkko())


# --- Laavun porukan päähineet (porukan_asu.gd) ---------------------------------------------------------------------------

static func _pinta_aine(laji: int, vari: Color, vari2: Color, karheus: float, raja := 0.0) -> ShaderMaterial:
	return load("res://scripts/porukan_varusteet.gd")._aine(laji, vari, vari2, karheus, raja)


## Jonin tweed-lätsä: kahdeksan kiilaa, laki valuu eteen lyhyen lipan päälle ja nappi keskellä.
static func latsa(c: Node3D) -> Node3D:
	var s := _sovita(c, 0.072, 0.0075, 7.0)
	return _pue(c, "Latsa", "tweed", s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var tweed := _pinta_aine(6, Color(0.34, 0.30, 0.20), Color(0.115, 0.115, 0.075), 0.95, 0.012)
		var laki := float(s.d) + 0.013
		var k2 := func(th: float) -> float: return pow(0.5 + 0.5 * cos(th), 2.0)
		# Rengas: lisa = levennys sivuille ja taakse, etu = lisäksi eteen, y sivuilla ja y edessä.
		var ren := func(q: float, lisa: float, etu: float, y0: float, y1: float) -> PackedVector3Array:
			return _rengas(func(th: float) -> Vector2: return Vector2(rx + lisa, rz + lisa * 0.8 + etu * float(k2.call(th))) * q,
				func(th: float) -> float: return lerpf(y0, y1, float(k2.call(th))) + 0.0010 * sin(th * 5.0 + 0.6) * smoothstep(0.0, 0.02, lisa), 48)
		var osat := [ren.call(1.0, 0.0002, 0.0, 0.0, 0.0), ren.call(1.0, 0.0012, 0.0, 0.0, 0.0), ren.call(1.0, 0.0030, 0.004, 0.006, 0.0050),
			ren.call(1.0, 0.0110, 0.022, 0.016, 0.0060), ren.call(1.0, 0.0185, 0.038, 0.026, 0.0085), ren.call(1.0, 0.0215, 0.044, 0.034, 0.0125),
			ren.call(1.0, 0.0205, 0.043, 0.041, 0.0180)]
		for i in 12:  # laki: reunalta keskelle, edestä loivasti nouseva
			var t := (i + 1) / 12.0
			var q := maxf(1.0 - pow(t, 1.35), 0.004)
			var nousu := sin(t * PI * 0.5)
			osat.append(ren.call(q, 0.0205, 0.043, lerpf(0.041, laki, pow(nousu, 0.8)), lerpf(0.018, laki, pow(nousu, 1.05))))
		u.loft(osat, tweed, false, 65.0)
		_lippa(u, rx + 0.001, rz + 0.001, 0.056, 62.0, 0.24, tweed)
		u.sorvi(Vector3(0, laki - 0.001, 0), Vector3.UP, [Vector2(0.0092, 0.0), Vector2(0.0096, 0.0022), Vector2(0.0070, 0.0046), Vector2(0.0, 0.0056)], tweed, 14, 60.0)
		# Vuori ja hikinauha alhaalta katsottuna.
		u.loft([ren.call(1.0, 0.0002, 0.0, 0.0, 0.0), ren.call(1.0, 0.0018, 0.0, 0.020, 0.018)], _kangas(Color(0.05, 0.045, 0.04)), false)
		return u.verkko())


## Esan erähattu: pehmeä huopahattu, etulaki nipistetty, aaltoileva lieri, punottu nahkanauha, metson sulka ja perho.
static func erahattu(c: Node3D) -> Node3D:
	var s := _sovita(c, 0.084, 0.0085, 6.0, 2.0)
	return _pue(c, "Erahattu", "huopa", s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var huopa := _pinta_aine(7, Color(0.215, 0.175, 0.098), Color(0.145, 0.105, 0.055), 0.97, 0.027)
		var laki := maxf(float(s.d) + 0.030, 0.108)
		# Lieri: sivut nousevat, etu ja taka laskevat, käytössä syntynyt epätasaisuus.
		var aalto := func(th: float) -> float: return 0.30 * pow(sin(th), 2.0) - 0.20 * pow(cos(th), 2.0) + 0.05 * sin(3.0 * th + 1.1) + 0.03 * sin(5.0 * th)
		var ren := func(l: float, y: float) -> PackedVector3Array:
			return _rengas(func(th: float) -> Vector2: return Vector2.ONE * l * (1.0 + 0.10 * cos(th)) + Vector2(rx, rz),
				func(th: float) -> float: return y + maxf(l, 0.0) * float(aalto.call(th)) * smoothstep(0.0, 0.03, l), 56)
		u.loft([ren.call(0.0002, 0.0), ren.call(0.004, 0.0), ren.call(0.016, 0.0002), ren.call(0.030, 0.0005), ren.call(0.044, 0.0010), ren.call(0.054, 0.0016), ren.call(0.0565, 0.0026),
			ren.call(0.0560, 0.0046), ren.call(0.0535, 0.0052), ren.call(0.044, 0.0044), ren.call(0.030, 0.0038), ren.call(0.016, 0.0042), ren.call(0.007, 0.0062), ren.call(0.0028, 0.0100)], huopa, false, 70.0)
		var osat := []
		for i in 20:  # kupu: nipistys edestä ja painuma pituussuuntaan
			var a := lerpf(0.0, PI * 0.5, i / 19.0)
			var q := maxf(pow(cos(a), 0.40), 0.003)
			var nou := pow(sin(a), 0.96)
			osat.append(_rengas(func(th: float) -> Vector2:
					var nip := 0.17 * pow(maxf(cos(th * 1.0), 0.0), 1.0) * pow(absf(sin(th)), 0.8) * smoothstep(0.35, 0.95, nou)
					return Vector2((rx + 0.0025) * (1.0 - nip) * (1.0 - 0.07 * nou), (rz + 0.0025) * (1.0 - 0.05 * nou)) * q,
				func(th: float) -> float:
					var x := sin(th) * q
					var z := cos(th) * q
					var vako := 0.024 * exp(-pow(x / 0.30, 2.0)) * smoothstep(1.0, 0.72, q) * (0.75 + 0.25 * z)
					return 0.005 + (laki - 0.005) * nou * (1.0 + 0.035 * z) - vako * smoothstep(0.5, 0.95, nou), 56))
		u.loft(osat, huopa, false, 70.0)
		u.loft([ren.call(0.0002, 0.0), ren.call(0.0012, 0.028)], _kangas(Color(0.10, 0.06, 0.035)), false)  # hikinauha
		# Nahkanauha: kaksi punosta ja solmu vasemmalla.
		var na: Material = load("res://scripts/porukan_varusteet.gd").nahka(Color(0.20, 0.090, 0.036))
		for vaihe: float in [0.0, PI]:
			var pol := []
			for i in 57:
				var th := TAU * i / 56.0
				var pu := sin(th * 14.0 + vaihe)
				var l := 0.0062 + 0.0012 * cos(th * 14.0 + vaihe)
				pol.append(Vector3(sin(th) * (rx + l), 0.0190 + 0.0034 * pu, -cos(th) * (rz + l)))
			u.putki(pol, 0.0031, na, 6, 2, false)
		var kylki := Vector3(-(rx + 0.0085), 0.0190, 0.006)
		u.sorvi(kylki + Vector3(0.002, 0, 0), Vector3.LEFT, [Vector2(0.0064, 0.0), Vector2(0.0060, 0.0040), Vector2(0.0, 0.0056)], na, 12)
		for e: Array in [[-0.010, -0.018], [0.009, -0.020]]:  # nauhan päät
			u.putki([kylki, kylki + Vector3(-0.004, -0.004, float(e[0]) * 0.6), kylki + Vector3(-0.010, float(e[1]) + 0.012, float(e[0]) * 1.5)], 0.0021, na, 5)
		# Perho: koukku, punainen runko ja vaalea siipi.
		var pk := kylki + Vector3(0.0, 0.004, -0.034)
		var teras := _metalli(Color(0.75, 0.72, 0.62))
		u.putki([pk + Vector3(-0.002, 0.004, 0.010), pk + Vector3(-0.004, 0.002, -0.004), pk + Vector3(-0.006, -0.006, -0.009), pk + Vector3(-0.005, -0.011, -0.003), pk + Vector3(-0.004, -0.007, 0.002)], 0.0007, teras, 5)
		u.putki([pk + Vector3(-0.003, 0.0044, 0.009), pk + Vector3(-0.0045, 0.0030, -0.003)], 0.0022, _kangas(Color(0.62, 0.05, 0.04)), 7)
		for i in 7:
			var a := lerpf(-0.7, 0.7, i / 6.0)
			u.tanko(pk + Vector3(-0.004, 0.0044, 0.008), pk + Vector3(-0.008 - 0.004 * cos(a * 2.0), 0.0060 + 0.012 * sin(a), 0.017), 0.0005, _kangas(Color(0.78, 0.70, 0.48)), 0.0003, 4)
		var m := u.verkko()
		_sulka(m, kylki + Vector3(-0.0015, -0.002, 0.006), Vector3(-0.16, 0.86, 0.60).normalized(), 0.150, 0.0125)
		_sulka(m, kylki + Vector3(-0.0030, -0.002, 0.003), Vector3(-0.30, 0.94, 0.30).normalized(), 0.098, 0.0105)
		return m)


## Sulka verkon omaksi pinnaksi: taipuisa lehti, UV.x = -1..1 poikki ja UV.y = 0..1 tyvestä kärkeen.
static func _sulka(m: ArrayMesh, tyvi: Vector3, suunta: Vector3, pituus: float, puolilev: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var sivu := suunta.cross(Vector3.LEFT).normalized()
	var ulos := sivu.cross(suunta).normalized()
	var piste := func(i: int, j: int) -> Array:
		var f := i / 16.0
		var x := j / 2.0 - 1.0
		var lev := puolilev * pow(sin(PI * clampf(0.06 + 0.93 * f, 0.0, 1.0)), 0.55) * smoothstep(0.02, 0.16, f) + 0.0006
		var taipuma := sivu * (0.10 * pituus * f * f) + ulos * (0.0025 * (1.0 - x * x) - 0.05 * pituus * f * f)
		return [tyvi + suunta * pituus * f + taipuma + sivu * lev * x, Vector2(x, f)]
	for puoli in 2:
		for i in 16:
			for j in 4:
				var a: Array = piste.call(i, j)
				var b: Array = piste.call(i, j + 1)
				var cc: Array = piste.call(i + 1, j + 1)
				var d: Array = piste.call(i + 1, j)
				for p: Array in ([a, b, cc, a, cc, d] if puoli == 0 else [a, cc, b, a, d, cc]):
					st.set_uv(p[1])
					st.set_smooth_group(puoli)
					st.add_vertex((p[0] as Vector3) + ulos * (0.0002 if puoli == 0 else -0.0002))
	st.generate_normals()
	var arr := st.commit_to_arrays()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(m.get_surface_count() - 1, _pinta_aine(8, Color(0.055, 0.050, 0.050), Color(0.46, 0.40, 0.30), 0.7))


# --- Sotilaan päähineet ja kaksikolkka ----------------------------------------------------------------------------------

## Kypärä: matala kupu, ulospäin kaartuva reuna ja sisäverhous.
static func kypara(c: Node3D, vari: Color) -> Node3D:
	var s := _sovita(c, 0.086, 0.006, 8.0)
	return _pue(c, "Kypara", vari.to_html(), s, func() -> ArrayMesh:
		var u := Muoto.new()
		var pelti := Vehicles._mat("lakki_kypara" + vari.to_html(), vari, 0.15, 0.6)
		var laki := float(s.d) + 0.03
		var ren := func(l: float, q: float, y: float) -> PackedVector3Array:
			return _rengas(func(_t: float) -> Vector2: return Vector2(float(s.rx) + l, float(s.rz) + l + 0.004) * q,
				func(th: float) -> float: return y - 0.012 * pow(sin(th), 2.0) * (1.0 - clampf(y / 0.07, 0.0, 1.0)))
		var osat := [ren.call(0.012, 1.0, 0.03), ren.call(0.021, 1.0, 0.003), ren.call(0.034, 1.0, -0.003), ren.call(0.037, 1.0, -0.002), ren.call(0.0365, 1.0, 0.0005), ren.call(0.029, 1.0, 0.006), ren.call(0.024, 1.0, 0.016)]
		for i in 14:
			var a := lerpf(0.0, PI * 0.5, i / 13.0)
			osat.append(ren.call(0.0225, maxf(pow(cos(a), 0.86), 0.003), lerpf(0.03, laki, sin(a))))
		u.loft(osat, pelti, false, 45.0)
		u.loft([ren.call(0.004, 1.0, 0.002), ren.call(0.013, 1.0, 0.006), ren.call(0.013, 1.0, 0.03)], _kangas(Color(0.1, 0.09, 0.07)), false)
		return u.verkko())


## Sotilaan kenttälakki: pystyreunus alas käännetyllä läpällä, matala pehmeä kupu, lyhyt kangaslippa ja kaksi nappia.
static func kenttalakki(c: Node3D, vari: Color) -> Node3D:
	var s := _sovita(c, 0.082, 0.006, 6.0)
	return _pue(c, "Kenttalakki", vari.to_html(), s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var kangas := _kangas(vari)
		var laki := float(s.d) + 0.022
		var etu := func(th: float) -> float: return 0.5 + 0.5 * cos(th)
		var ren := func(l: float, q: float, y: float, e: float) -> PackedVector3Array:
			return _rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l) * q, func(th: float) -> float: return y + e * (etu.call(th) as float))
		var osat := [ren.call(-0.002, 1.0, 0.0, 0.0), ren.call(0.003, 1.0, 0.0, 0.0), ren.call(0.0035, 1.0, 0.03, 0.0)]
		for i in 10:
			var a := lerpf(0.0, PI * 0.5, i / 9.0)
			osat.append(ren.call(0.004, maxf(pow(cos(a), 0.42), 0.003), lerpf(0.045, laki - 0.006, pow(sin(a), 1.1)), 0.014 * cos(a * 0.6)))
		u.loft(osat, kangas, false, 50.0)
		# Läppä: kaksinkertainen kangas reunuksen ympärillä, edessä matalampi V-aukko nappien kohdalla.
		var lappa_y := func(th: float) -> float: return 0.05 - 0.022 * exp(-pow(wrapf(th, -PI, PI) / 0.2, 2.0))
		var lap := func(l: float, t: float) -> PackedVector3Array:
			return _rengas(func(_t: float) -> Vector2: return Vector2(rx + l, rz + l), func(th: float) -> float: return lerpf(0.004, lappa_y.call(th), t))
		u.loft([lap.call(0.003, 0.0), lap.call(0.0065, 0.0), lap.call(0.0075, 0.5), lap.call(0.0075, 0.96), lap.call(0.006, 1.0), lap.call(0.003, 1.0)], _kangas(vari.darkened(0.08)), false, 50.0)
		_lippa(u, rx, rz, 0.05, 58.0, 0.35, _kangas(vari.darkened(0.12)))
		for sx: float in [-0.011, 0.011]:
			u.sorvi(Vector3(sx, 0.034, -(rz + 0.0035)), Vector3(0, 0, -1), [Vector2(0.0048, 0), Vector2(0.0048, 0.002), Vector2(0.003, 0.0032), Vector2(0, 0.0034)], _metalli(Color(0.55, 0.5, 0.38)), 12)
		return u.verkko())


## Kaksikolkkahattu pitkittäin: kaksi ylös käännettyä lieriä, kultapunos reunassa, kokardi ja valkoinen töyhtö.
static func kaksikolkka(c: Node3D) -> Node3D:
	var s := _sovita(c, 0.07, 0.0095, 9.0)
	var mi := _pue(c, "Kaksikolkka", "", s, func() -> ArrayMesh:
		var u := Muoto.new()
		var rx := float(s.rx)
		var rz := float(s.rz)
		var musta := _kangas(Color(0.03, 0.03, 0.035))
		var kulta := _metalli(Color(0.85, 0.66, 0.22))
		var osat := []
		for i in 10:
			var a := lerpf(0.0, PI * 0.5, i / 9.0)
			osat.append(_rengas(func(_t: float) -> Vector2: return Vector2(rx + 0.003, rz + 0.003) * maxf(pow(cos(a), 0.6), 0.003), func(_t: float) -> float: return lerpf(-0.002, float(s.d) + 0.012, sin(a))))
		u.loft(osat, musta, false, 50.0)
		var pit := rz + 0.085
		var kor := float(s.d) + 0.075
		for sx: float in [-1.0, 1.0]:
			var g := []
			var reuna := []
			var n := 28
			for i in n + 1:  # sarakkeet kärjestä kärkeen
				var t := float(i) / n * 2.0 - 1.0
				var z := t * pit
				var pohja := 0.012 + 0.03 * pow(absf(t), 2.2)
				var yla := pohja + (kor - pohja) * pow(maxf(1.0 - pow(absf(t), 2.4), 0.0), 0.75) + 0.004
				var vali := sqrt(maxf(1.0 - pow(minf(absf(z) / (rz + 0.006), 1.0), 2.0), 0.0)) * (rx + 0.005)  # kuvun vieressä irti, kärjissä yhdessä
				var x0 := maxf(vali, 0.006 + 0.004 * (1.0 - absf(t)))
				var x1 := maxf(vali * 0.62, 0.008) + 0.012 * (1.0 - t * t)
				var q := PackedVector3Array()
				for k in 9:
					var f := k / 8.0
					q.append(Vector3(sx * (lerpf(x0, x1, f) + 0.012 * sin(PI * f) * (1.0 - t * t)), lerpf(pohja, yla, f), z))
				for k in range(8, -1, -1):
					q.append(q[k] - Vector3(sx * 0.0035, 0, 0))
				g.append(q)
				reuna.append(q[8] + Vector3(-sx * 0.0017, 0.001, 0))
			u.loft(g, musta, true, 40.0)
			u.putki(reuna, 0.0032, kulta, 6)
		var kp := Vector3(rx * 0.62 + 0.026, float(s.d) * 0.5 + 0.03, -0.045)
		_merkki(u, "kokardi", kp, Vector3(1.0, 0.25, 0))
		u.putki([kp + Vector3(0.002, -0.01, 0), kp + Vector3(0.004, -0.045, 0.004)], 0.003, kulta, 6)
		return u.verkko())
	# Töyhtö: valkoisia höyheniä samoina kerroksina kuin turkis, tyvestä leveneväksi ja kärjestä taaksepäin kaartuvaksi.
	var m: ArrayMesh = Lukko.hae(_verkot, "toyhto")
	if m == null:
		var g := []
		for i in 13:
			var t := i / 12.0
			var sade := 0.011 * pow(sin(PI * clampf(0.12 + t * 0.88, 0.0, 1.0)), 0.6) + 0.0004
			var q := PackedVector3Array()
			for p in _rengas(func(_t: float) -> Vector2: return Vector2.ONE * sade, func(_t: float) -> float: return 0.12 * t, 18):
				q.append(p + Vector3(0, 0, 0.035 * t * t))
			g.append(q)
		m = _turkis(g, 0.013, 8, 0.0026, -0.7)
		Lukko.aseta(_verkot, "toyhto", m)
	var ty := MeshInstance3D.new()
	ty.name = "Toyhto"
	ty.mesh = m
	ty.material_override = _karvat(Color(0.8, 0.8, 0.78), Color(1, 1, 0.98), 0.0026)
	ty.position = Vector3(0.012, float(s.d) + 0.055, -0.045)
	mi.add_child(ty)
	return mi
