extends RefCounted
## Kajaanin patsaat ja muistomerkit valmiina verkkoina (assets/kajaani/patsaat/<nimi>.res). Verkot veistää ja tallentaa
## tools/patsaat/veista.gd valokuvien mukaan, joten peli ei tee patsaista hahmoja eikä laske vaatteita. Täällä verkkojen
## pinnat saavat materiaalinsa pinnan nimen mukaan, ja patsas saa jalustansa, kiveyksensä, istutuksensa ja tekstinsä valokuvien
## mukaan (lähteet docs/tekijanoikeudet.md). Paikat: kajaani.gd _build_statues. b = patsaan juuri (StaticBody3D), +Z = katsojan puoli.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Muoto := preload("res://scripts/muoto.gd")
const TorinTavarat := preload("res://scripts/torin_tavarat.gd")
const KANSIO := "res://assets/kajaani/patsaat/"

## Pinnan nimi -> [varjostin, parametrit].
const PINNAT := {
	"pronssi": ["pronssi", {"savy": Color(0.27, 0.28, 0.25), "patina": Color(0.4, 0.46, 0.41), "maara": 0.6}],
	"pronssi_ruskea": ["pronssi", {"savy": Color(0.3, 0.22, 0.17), "patina": Color(0.36, 0.3, 0.27), "maara": 0.5}],
	"pronssi_vihrea": ["pronssi", {"savy": Color(0.27, 0.31, 0.28), "patina": Color(0.42, 0.52, 0.46), "maara": 0.7}],
	"pronssi_harmaa": ["pronssi", {"savy": Color(0.24, 0.25, 0.25), "patina": Color(0.36, 0.4, 0.38), "maara": 0.4}],
	"pronssi_tumma": ["pronssi", {"savy": Color(0.22, 0.215, 0.21), "patina": Color(0.33, 0.34, 0.33), "maara": 0.5}],
	"messinki": ["pronssi", {"savy": Color(0.42, 0.3, 0.2), "patina": Color(0.3, 0.25, 0.2), "maara": 0.3}],
	"teras": ["pronssi", {"savy": Color(0.55, 0.55, 0.57), "patina": Color(0.42, 0.4, 0.38), "maara": 0.5, "metalli": 0.7}],
	"graniitti": ["graniitti", {"savy": Color(0.43, 0.42, 0.405)}],
	"graniitti_vaalea": ["graniitti", {"savy": Color(0.55, 0.53, 0.51)}],
	"graniitti_tumma": ["graniitti", {"savy": Color(0.3, 0.3, 0.32)}],
	"graniitti_harmaa": ["graniitti", {"savy": Color(0.36, 0.38, 0.4), "kiilto": 0.6}],
	"graniitti_puna": ["graniitti", {"savy": Color(0.49, 0.29, 0.25)}],
	"graniitti_punakiilto": ["graniitti", {"savy": Color(0.43, 0.24, 0.2), "kiilto": 0.7}],
	"graniitti_musta": ["graniitti", {"savy": Color(0.13, 0.13, 0.14), "kiilto": 0.8, "rae": 0.7}],
	"liuske": ["graniitti", {"savy": Color(0.27, 0.27, 0.27), "rae": 0.5}],
	"lohkopinta": ["graniitti", {"savy": Color(0.2, 0.2, 0.21), "rae": 0.8}],
	"luonnonkivi_puna": ["luonnonkivi", {"savy": Color(0.42, 0.28, 0.24), "sammal": 0.1, "siemen": 3.0}],
	"terassi": ["graniitti", {"savy": Color(0.31, 0.29, 0.27), "rae": 0.55}],
	"nupukivi": ["noppakivi", {"savy": Color(0.42, 0.41, 0.39)}],
	"nupukivi_puna": ["noppakivi", {"savy": Color(0.44, 0.31, 0.27), "keha": 1.0}],
	"tiilikiveys": ["noppakivi", {"savy": Color(0.42, 0.22, 0.17), "sauma": Color(0.34, 0.3, 0.27), "kivi": Vector2(0.21, 0.1), "keha": 1.0, "vaihtelu": 0.2}],
	"kohokuva": ["graniitti", {"savy": Color(0.44, 0.42, 0.4), "rae": 0.6}],
	"luonnonkivi": ["luonnonkivi", {"savy": Color(0.34, 0.335, 0.33), "sammal": 0.15}],
	"hirsi": ["graniitti", {"savy": Color(0.29, 0.23, 0.19), "rae": 0.55}],
	"tammi": ["graniitti", {"savy": Color(0.24, 0.13, 0.12), "rae": 0.5}],
	"sauma": ["graniitti", {"savy": Color(0.15, 0.14, 0.13), "rae": 0.3}],
	"multa": ["graniitti", {"savy": Color(0.17, 0.11, 0.075), "rae": 0.6}],
	"reunakivi": ["graniitti", {"savy": Color(0.5, 0.39, 0.35)}],
	"tumma": ["graniitti", {"savy": Color(0.04, 0.04, 0.04), "rae": 0.0}],
}

static var _mat := {}


static func pinta(nimi: String) -> Material:
	if not _mat.has(nimi) or not is_instance_valid(_mat[nimi]):
		var o: Array = PINNAT[nimi]
		_mat[nimi] = B.shader_mat("res://shaders/%s.gdshader" % o[0], o[1])
	return _mat[nimi]


## Valmis verkko vanhemman alle. pronssi = pinnan "pronssi" korvaava sävy (esim. Brahen harmaa).
static func verkko(vanhempi: Node3D, nimi: String, paikka := Vector3.ZERO, skaala := 1.0, pronssi := "pronssi") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Patsas_" + nimi
	mi.mesh = load(KANSIO + nimi + ".res")
	for i in mi.mesh.get_surface_count():
		var n: String = (mi.mesh as ArrayMesh).surface_get_name(i)
		mi.set_surface_override_material(i, pinta(pronssi if n == "pronssi" else n))
	mi.position = paikka
	mi.scale = Vector3.ONE * skaala
	mi.set_meta("no_merge", true)
	vanhempi.add_child(mi)
	return mi


## Kivi- tai pronssilaatikko (jalusta, laatta, muuri).
static func lohko(vanhempi: Node3D, koko: Vector3, paikka: Vector3, nimi: String, kierto := Vector3.ZERO) -> MeshInstance3D:
	var mi := B.mesh(vanhempi, B.boxm(koko), paikka, Color.WHITE, kierto)
	mi.material_override = pinta(nimi)
	return mi


static func _tormays(b: Node3D, koko: Vector3, paikka: Vector3) -> void:
	b.add_child(B.box_shape(koko, paikka))


## Kiveen hakattu tai pronssiin valettu teksti: antiikva, sama valo kuin pinnassa, ei ääriviivaa.
static func _kaiverrus(p: Node3D, t: String, paikka: Vector3, lev: float, vari: Color, fontti := "antiikva") -> Label3D:
	return Kyltit.teksti(p, t, paikka, 24.0, vari, Kyltit.fontti(fontti), lev)


## Matala kiveys maassa: neliö (koko x × z) tai ympyrä (koko.x = säde).
## Kiveys seuraa maanpintaa, kun juurella on tieto "maa" (kajaani.gd _monument_root: paikallinen x, z -> maan korkeus juuresta):
## rinteessä tasainen levy jäisi toiselta reunalta nurmen alle. y = nosto maasta.
static func _kiveys(b: Node3D, koko: Vector2, nimi: String, ympyra := false, y := 0.05) -> void:
	if b.has_meta("maa"):
		var maa: Callable = b.get_meta("maa")
		var n := 48 if ympyra else 16
		var m := 8 if ympyra else 16
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var piste := func(i: int, j: int) -> Vector3:
			var q: Vector2
			if ympyra:
				q = Vector2.from_angle(TAU * i / n) * koko.x * minf(float(j) / m, 1.0)
			else:
				q = Vector2(clampf(float(i) / n, 0.0, 1.0) - 0.5, 0.5 - clampf(float(j) / m, 0.0, 1.0)) * koko
			var helma := j > m or (not ympyra and (i < 0 or i > n or j < 0))
			return Vector3(q.x, float(maa.call(q.x, q.y)) + y - (0.35 if helma else 0.0), q.y)
		var alku := 0 if ympyra else -1  # reunan ympäri helma maan sisään
		for i in range(alku, n if ympyra else n + 1):
			for j in range(alku, m + 1):
				var a: Vector3 = piste.call(i, j)
				var c: Vector3 = piste.call(i + 1, j + 1)
				for q: Vector3 in [a, piste.call(i, j + 1), c, a, c, piste.call(i + 1, j)]:
					st.add_vertex(q)
		st.generate_normals()
		var mv := MeshInstance3D.new()
		mv.mesh = st.commit()
		mv.material_override = pinta(nimi)
		mv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mv)
		return
	var mi := B.mesh(b, B.cyl(koko.x, koko.x, 0.4, 40) if ympyra else B.boxm(Vector3(koko.x, 0.4, koko.y)), Vector3(0, y - 0.2, 0), Color.WHITE)
	mi.material_override = pinta(nimi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _penkki(b: Node3D, koko: Vector2, paikka: Vector3, laji: String, reunus := "") -> void:
	var n := TorinTavarat.kukkapenkki(koko, laji)
	n.position = paikka
	b.add_child(n)
	if reunus != "":
		for s: float in [-1.0, 1.0]:
			lohko(b, Vector3(koko.x + 0.24, 0.5, 0.12), paikka + Vector3(0, -0.12, s * (koko.y / 2.0 + 0.06)), reunus)
			lohko(b, Vector3(0.12, 0.5, koko.y), paikka + Vector3(s * (koko.x / 2.0 + 0.06), -0.12, 0), reunus)


## Pietari Brahe (Yrjö Liipola 1954): kaksi harmaata graniittilohkoa ohuen laatan päällä, pronssilaatta, multapenkki punertavan
## reunakiven sisällä ja neliön muotoinen nupukiveys. Edessä kesäkukkia kuten Commonsin kuvassa.
static func brahe(b: Node3D) -> void:
	_kiveys(b, Vector2(6.4, 6.4), "nupukivi")
	var multa := lohko(b, Vector3(3.3, 0.4, 3.3), Vector3(0, -0.06, 0), "multa")
	multa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: float in [-1.0, 1.0]:
		lohko(b, Vector3(3.54, 0.5, 0.12), Vector3(0, -0.06, s * 1.71), "reunakivi")
		lohko(b, Vector3(0.12, 0.5, 3.3), Vector3(s * 1.71, -0.06, 0), "reunakivi")
	_penkki(b, Vector2(3.1, 0.62), Vector3(0, 0.06, 1.3), "oranssi")
	lohko(b, Vector3(1.75, 0.3, 1.75), Vector3(0, 0.09, 0), "graniitti")
	lohko(b, Vector3(1.24, 0.8, 1.24), Vector3(0, 0.64, 0), "graniitti")
	lohko(b, Vector3(1.2, 0.05, 1.2), Vector3(0, 1.054, 0), "tumma")  # sauma: 28 mm näkyy yhtenäisenä kauempaakin
	lohko(b, Vector3(1.24, 0.818, 1.24), Vector3(0, 1.477, 0), "graniitti")
	_kaiverrus(b, "PIETARI BRAHE", Vector3(0, 1.66, 0.62 + Kyltit.RAKO), 1.0, Color(0.23, 0.23, 0.23))
	lohko(b, Vector3(0.98, 0.07, 0.8), Vector3(0, 1.92, 0), "pronssi_harmaa")
	verkko(b, "brahe", Vector3(0, 1.955, 0), 1.18, "pronssi_harmaa")
	_tormays(b, Vector3(3.54, 0.38, 3.54), Vector3(0, 0.0, 0))
	_tormays(b, Vector3(1.24, 4.2, 1.24), Vector3(0, 2.1, 0))


## Eino Leino (Alpo ja Nina Sailo 1980): musta kiillotettu graniittikuutio leveämmän laatan päällä, pronssilaatta ja punertava pyöreä kiveys.
static func leino(b: Node3D) -> void:
	_kiveys(b, Vector2(2.4, 0.0), "nupukivi_puna", true, 0.13)  # puistokäytävän päällysteen (nosto 0,08) yläpuolella
	lohko(b, Vector3(1.45, 0.3, 1.45), Vector3(0, 0.15, 0), "graniitti_musta")
	lohko(b, Vector3(1.0, 1.1, 1.0), Vector3(0, 0.85, 0), "graniitti_musta")
	_kaiverrus(b, "EINO LEINO\n1878 – 1926", Vector3(0, 0.95, 0.5 + Kyltit.RAKO), 0.8, Color(0.78, 0.78, 0.75))
	lohko(b, Vector3(0.84, 0.12, 0.7), Vector3(0, 1.46, 0), "pronssi")
	verkko(b, "leino", Vector3(0, 1.52, 0), 1.14)
	_tormays(b, Vector3(1.45, 0.3, 1.45), Vector3(0, 0.15, 0))
	_tormays(b, Vector3(1.0, 3.7, 1.0), Vector3(0, 1.85, 0))


## Elias Lönnrot (Mauno Oittinen 1942): istuva hahmo matalalla pronssilaatalla leveän tumman kiviterassin vasemmassa päässä,
## takana pitkä matala kivimuuri, jossa nimi, pystyurat ja kantelekuvio; edessä kukkapenkki. Patsaan hatutus
## (rikos/temppu_patsas.gd) lukee terassin mitat juuren tiedoista "terassi" ja "lava".
static func lonnrot(b: Node3D) -> void:
	var yla := Rect2(-1.35, -1.15, 5.15, 2.45)
	var ala := Rect2(-0.1, -1.15, 4.35, 3.0)
	for o: Array in [[ala, 0.18], [yla, 0.36]]:
		var r: Rect2 = o[0]
		var y: float = o[1]
		var c := r.get_center()
		lohko(b, Vector3(r.size.x, y + 0.6, r.size.y), Vector3(c.x, y / 2.0 - 0.3, c.y), "terassi")
		_tormays(b, Vector3(r.size.x, y + 0.6, r.size.y), Vector3(c.x, y / 2.0 - 0.3, c.y))
		# Laattojen saumat.
		for k in range(1, roundi(r.size.x / 0.86)):
			lohko(b, Vector3(0.012, 0.004, r.size.y), Vector3(r.position.x + r.size.x * k / roundf(r.size.x / 0.86), y + 0.001, c.y), "sauma")
		lohko(b, Vector3(r.size.x, 0.004, 0.012), Vector3(c.x, y + 0.001, r.position.y + r.size.y * 0.52), "sauma")
	b.set_meta("terassi", [[yla, 0.36], [ala, 0.18]])
	b.set_meta("lava", {"half": -yla.position.x, "top": 0.36, "laatta": 0.52, "puoli": -1.0})
	# Muuri.
	var mz := -0.96
	lohko(b, Vector3(3.95, 0.8, 0.26), Vector3(0.75, 0.66, mz), "liuske")
	_tormays(b, Vector3(3.95, 0.8, 0.26), Vector3(0.75, 0.66, mz))
	_kaiverrus(b, "ELIAS LÖNNROT", Vector3(1.32, 0.93, mz + 0.13 + Kyltit.RAKO), 1.35, Color(0.5, 0.48, 0.45), "virallinen")
	for k in 14:
		lohko(b, Vector3(0.045, 0.3, 0.006), Vector3(0.72 + k * 0.092, 0.66, mz + 0.131), "terassi")
	var kantele := MeshInstance3D.new()
	var m := Muoto.new()
	m.tf = Transform3D(Basis(Vector3.BACK, 0.5) * Basis(Vector3.UP, -PI / 2.0), Vector3(2.36, 0.72, mz + 0.13))
	m.levy(PackedVector2Array([Vector2(-0.2, -0.09), Vector2(0.21, -0.03), Vector2(0.17, 0.05), Vector2(-0.17, 0.08)]), 0.022, 0.006, pinta("terassi"))
	m.tf = Transform3D(Basis.IDENTITY, Vector3(2.33, 0.715, mz + 0.152))
	m.sorvi(Vector3.ZERO, Vector3.BACK, [Vector2(0.034, 0.0), Vector2(0.03, 0.006), Vector2(0.022, 0.006), Vector2(0.018, 0.001), Vector2(0.0, 0.001)], pinta("liuske"), 16)
	kantele.mesh = m.verkko()
	b.add_child(kantele)
	# Pronssilaatta ja patsas.
	lohko(b, Vector3(1.04, 0.13, 1.36), Vector3(0, 0.425, -0.08), "pronssi")
	verkko(b, "lonnrot", Vector3(0, 0.49, 0), 1.0)
	_tormays(b, Vector3(1.04, 0.13, 1.36), Vector3(0, 0.425, -0.08))
	_tormays(b, Vector3(0.75, 1.5, 0.9), Vector3(0, 1.2, -0.1))
	_penkki(b, Vector2(2.6, 1.1), Vector3(-1.45, 0.0, 2.05), "begonia")


## Suuri aika, Urho Kekkosen muistomerkki (Pekka Kauhanen 1990, 8 m): kartio, joka kiertyy solmuun ja avautuu suppiloksi; teksti
## jalustan viisteessä kehää pitkin, pyöreä tiilikiveys, penkit ja lipputanko.
static func suuriaika(b: Node3D) -> void:
	_kiveys(b, Vector2(5.0, 0.0), "tiilikiveys", true)
	verkko(b, "suuriaika", Vector3(0, 0.04, 0))
	for o: Array in [["U.K.KEKKONEN", 0.38, 1.068, 0.155], ["1900–1986", 0.19, 1.174, 0.11]]:
		var t: String = o[0]
		var f := Kyltit.fontti("virallinen")
		var kulmat: Array[float] = []
		var a := 0.0
		for k in t.length():  # kirjainten leveydet kaarelle
			var w := Kyltit.tekstin_leveys(t[k], f, 64, Kyltit.PX * float(o[3]) * 160.0 / 64.0) + 0.018
			kulmat.append(a + w / 2.0)
			a += w
		for k in t.length():
			var kul := (kulmat[k] - a / 2.0) / float(o[2])
			var n := Node3D.new()
			n.transform = Transform3D(Basis(Vector3.UP, kul) * Basis(Vector3.RIGHT, -0.51), Vector3(sin(kul) * float(o[2]), float(o[1]) + 0.04, cos(kul) * float(o[2])))
			b.add_child(n)
			Kyltit.teksti(n, t[k], Vector3(0, 0, Kyltit.RAKO), float(o[3]) * 160.0, Color(0.5, 0.4, 0.32), f)
	_tormays(b, Vector3(2.1, 8.0, 2.1), Vector3(0, 4.0, 0))
	for k in 3:
		var a2 := PI * 0.75 + k * PI * 0.25
		var bn := TorinTavarat.penkki()
		bn.position = Vector3(cos(a2) * 4.3, 0.05, sin(a2) * 4.3)
		bn.rotation.y = atan2(-cos(a2), -sin(a2))
		b.add_child(bn)
	B.mesh(b, B.cyl(0.05, 0.07, 10.0, 12), Vector3(4.4, 5.0, -2.0), Color(0.95, 0.95, 0.95))
	B.mesh(b, B.sphere(0.09, 10), Vector3(4.4, 10.05, -2.0), Color(0.85, 0.7, 0.3))


## Vapaussodassa kaatuneiden muistomerkki (Graniitti Oy 1921): vaalea karkea paasi, kohokuvana ristikkäiset kiväärit, kypärä ja
## havuseppele, alla teksti; edessä ja sivuilla punainen kukkapenkki.
static func vapaus(b: Node3D) -> void:
	verkko(b, "vapaus")
	_kaiverrus(b, "KUNNIA SANKAREILLE\nISÄNMAA MUISTOANNE\nSIUNAA!", Vector3(0, 0.74, 0.362), 1.2, Color(0.24, 0.24, 0.24))
	_tormays(b, Vector3(1.6, 2.5, 0.7), Vector3(0, 1.25, 0))
	_penkki(b, Vector2(3.4, 0.9), Vector3(0, 0.0, 1.15), "puna", "graniitti")


## Hyvästijättö, sankarimuistomerkki (Jooseppi Manninen 1955): kaksi yhteen valettua hahmoa pronssilaatalla, punainen
## graniittiharkko, teksti etupinnan oikeassa yläkulmassa. Sivuilla Pirttijärven (1997) ja Karjalaan jääneiden (1995) laatat.
static func hyvasti(b: Node3D) -> void:
	lohko(b, Vector3(2.2, 1.5, 1.45), Vector3(0, 0.75, 0), "graniitti_punakiilto")
	_kaiverrus(b, "ISÄNMAAN\nPUOLESTA\n1939 – 1944", Vector3(0.52, 1.12, 0.725 + Kyltit.RAKO), 0.8, Color(0.2, 0.12, 0.1))
	lohko(b, Vector3(1.45, 0.08, 1.05), Vector3(0, 1.54, 0), "pronssi_tumma")
	verkko(b, "hyvasti", Vector3(0, 1.58, 0), 1.12, "pronssi_tumma")
	_tormays(b, Vector3(2.2, 1.5, 1.45), Vector3(0, 0.75, 0))
	for k in 2:
		var sl := Node3D.new()
		sl.position = Vector3(-4.5 + k * 9.0, 0, 2.0)
		b.add_child(sl)
		lohko(sl, Vector3(1.4, 0.35, 0.9), Vector3(0, 0.17, 0), "graniitti_vaalea" if k == 0 else "graniitti_musta", Vector3(-12, 0, 0))
		var t := _kaiverrus(sl, "SUOMEN VALTIO" if k == 0 else "KARJALAAN JÄÄNEET", Vector3(0, 0.37, 0.05), 1.2, Color(0.2, 0.2, 0.2) if k == 0 else Color(0.85, 0.72, 0.35))
		t.rotation.x = -PI / 2.0 + 0.2


## Veteraanimuistomerkki (Erkki Vähämaa 1990): liehuva kivilippu lohkotun graniittilaatan päällä.
static func lippu(b: Node3D) -> void:
	verkko(b, "lippu")
	_tormays(b, Vector3(3.7, 0.44, 2.0), Vector3(0, 0.22, 0))
	_tormays(b, Vector3(2.35, 2.35, 0.5), Vector3(0, 1.2, 0))


## Jääkärimuistomerkki (Ensio Seppänen 1983): harmaa viistetty jalusta, yksi iso karkea punagraniitti ja sen edessä alaspäin
## kapeneva kolmiolaatta (teksti ja jääkäriristi), päällä kaksi jääkäriä.
static func jaakarit(b: Node3D) -> void:
	verkko(b, "jaakarikivi")
	verkko(b, "jaakarit", Vector3(0, 2.97, 0), 1.04)
	var laatta := Node3D.new()
	laatta.transform = Transform3D(Basis(Vector3.RIGHT, -0.065), Vector3(0, 0, 0.79))
	b.add_child(laatta)
	var z := 0.07 + Kyltit.RAKO
	var tumma := Color(0.13, 0.13, 0.14)
	_kaiverrus(laatta, "JÄÄKÄRILIIKE\n1915 – 1918", Vector3(0, 2.78, z), 1.0, tumma)
	_kaiverrus(laatta, "ITSENÄISEN\nSUOMEN\nPUOLESTA", Vector3(0, 1.62, z), 0.42, tumma)
	# Jääkäriristi: neljä ulospäin levenevää sakaraa ja keskiympyrä.
	var m := Muoto.new()
	for k in 4:
		m.tf = Transform3D(Basis(Vector3.BACK, k * PI / 2.0) * Basis(Vector3.UP, -PI / 2.0), Vector3(0, 2.2, 0.075))
		m.levy(PackedVector2Array([Vector2(-0.035, 0.03), Vector2(0.035, 0.03), Vector2(0.105, 0.2), Vector2(-0.105, 0.2)]), 0.014, 0.004, pinta("pronssi"))
	m.tf = Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0.075))
	m.sorvi(Vector3.ZERO, Vector3.BACK, [Vector2(0.075, 0.0), Vector2(0.075, 0.02), Vector2(0.066, 0.026), Vector2(0.058, 0.02), Vector2(0.0, 0.022)], pinta("pronssi"), 24)
	var risti := MeshInstance3D.new()
	risti.mesh = m.verkko()
	laatta.add_child(risti)
	_tormays(b, Vector3(3.4, 0.5, 2.1), Vector3(0, 0.25, 0))
	_tormays(b, Vector3(2.4, 3.0, 1.5), Vector3(0, 1.5, 0))


## Saattue (Armas Hutri): pitkäkaulaisten lintujen tiivis pronssiryhmä.
static func saattue(b: Node3D) -> void:
	verkko(b, "saattue")
	_tormays(b, Vector3(2.9, 2.6, 1.4), Vector3(0, 1.3, 0))


## Hiljaiset päivät II (Harry Kivijärvi 1985): kaksi mustaa lohkopintaista graniittipylvästä mustalla laatalla.
static func hiljaiset(b: Node3D) -> void:
	verkko(b, "hiljaiset")
	_tormays(b, Vector3(2.2, 0.16, 1.4), Vector3(0, 0.08, 0))
	_tormays(b, Vector3(1.45, 2.5, 0.55), Vector3(0, 1.25, 0))


## Unkarilaisten ääni (Antal Krupiczer 1991): kaksi 10 m:n veistettyä pylvästä hirsiportaikon päällä, välissä kello.
static func unkari(b: Node3D) -> void:
	verkko(b, "unkari")
	for k in 4:
		_tormays(b, Vector3(3.9 - k * 0.5, 0.55, 3.1 - k * 0.6), Vector3(0, 0.25 + k * 0.5, 0))
	_tormays(b, Vector3(1.7, 7.8, 0.5), Vector3(0, 6.1, 0))


## Evakkokivi (1991): punainen luonnonkivi ja pronssilaatta.
static func evakko(b: Node3D) -> void:
	verkko(b, "evakko")
	var l := Node3D.new()
	l.transform = Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, 0.6, 0.425))
	b.add_child(l)
	_kaiverrus(l, "EVAKKOTIE\n1939 – 1944", Vector3(0, 0, 0.045 + Kyltit.RAKO), 0.46, Color(0.62, 0.55, 0.42))
	_tormays(b, Vector3(1.6, 1.15, 0.8), Vector3(0, 0.57, 0))


## Louis Sparren muistokivi (1980): litteä jäkäläinen luonnonkivi ja pronssilaatta, jonka teksti on valokuvan mukaan.
static func sparre(b: Node3D) -> void:
	verkko(b, "sparre")
	var l := Node3D.new()
	l.transform = Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0.06, 0.66, 0.235))
	b.add_child(l)
	var c := Color(0.42, 0.42, 0.42)
	_kaiverrus(l, "LOUIS SPARRE", Vector3(0, 0.118, 0.03 + Kyltit.RAKO), 0.32, c, "virallinen")
	_kaiverrus(l, "KAINUUSSA 1892–1894\nHÄN KUVASI KAINUUN\nKANSAN ELÄMÄÄ TERVA-\nKULTTUURIN AIKAKAU-\nDELLA.", Vector3(0, -0.026, 0.03 + Kyltit.RAKO), 0.33, c, "virallinen")
	_tormays(b, Vector3(1.4, 1.0, 0.5), Vector3(0, 0.5, 0))


## Kekkosen reliefi seinään (laatan keskipiste origossa, etu +Z, takapinta z = -0,03).
static func kekkonen(p: Node3D, koti: bool) -> void:
	verkko(p, "kekkonen")
	var c := Color(0.58, 0.63, 0.58)
	if koti:  # Matti Hynynen 1980, Kalliokatu 7: teksti valokuvan mukaan
		_kaiverrus(p, "TASAVALLAN PRESIDENTTI", Vector3(-0.19, 0.175, 0.046 + Kyltit.RAKO), 0.4, c, "virallinen")
		_kaiverrus(p, "URHO\nKEKKOSEN", Vector3(-0.19, 0.055, 0.046 + Kyltit.RAKO), 0.4, c)
		_kaiverrus(p, "KOTI OLI TÄSSÄ TALOSSA\nVUOSINA 1911–1926", Vector3(-0.19, -0.105, 0.046 + Kyltit.RAKO), 0.4, c, "virallinen")
	else:  # Matti Koskela 1975, Väinämöisenkatu 22
		_kaiverrus(p, "URHO\nKALEVA\nKEKKONEN", Vector3(-0.19, 0.0, 0.046 + Kyltit.RAKO), 0.4, c)
