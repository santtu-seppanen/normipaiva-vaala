extends RefCounted
## Talbot Horizonin moottoritila (vehicles.gd horizon(romu = true), horizon_korjaus_game.gd): Simcan Poissy-moottori poikittain ja 28° taakse
## kallellaan. Esikuvat: valokuvat Horizonin konetilasta (docs/minipelien-grafiikka.md "Horizonin korjaus"). Keulan edestä katsoen vasemmalla
## (+X) on hihnapää, pissapoika ja paisuntasäiliö, oikealla (-X) vaihteisto ja etukulmassa akku. Takana poikittain musta ilmanputsarin lieriö,
## kannen päällä kaasuttimen vohvelikuvioinen koppa. Tulpat ovat kannen etukyljessä ja jakaja lohkon edessä, johdot nousevat viuhkana.
## Koordinaatit ovat auton kehyksessä (keula -Z, +Y ylös). Moottorin omat osat ovat kehyksessä E: +Y sylinterien suunta, -Z tulppien puoli.
## Liikkuvat osat (akut, kengät, tulpanjohdot, laturi, hihna, tuuletin) palautetaan sanakirjana, ja se on myös auton metassa "moottoritila".

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Lukko := preload("res://scripts/lukko.gd")

const POHJA := 0.28  # tilan pohja
const Z0 := -1.79  # etureuna (lukkopalkin takana)
const Z1 := -0.87  # takareuna (tuulilasin alapalkki)
const X := 0.62  # puolileveys
const E := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.88295, 0.46947), Vector3(0, -0.46947, 0.88295)), Vector3(0.08, 0.40, -1.36))

const PELTI_SARANA := Vector3(0, 0.94, -0.85)  # avoin konepelti: sarana, avauskulma ja pituus (vehicles.gd horizon)
const PELTI_KULMA := 0.9076
const PELTI_PIT := 1.05

const SYTYTYS := [1, 3, 4, 2]  # jakajan navat myötäpäivään ykkösestä -> sylinteri
const AKKU := Vector3(-0.455, 0.55, -1.655)  # akun pohjan keskikohta telineessä
const AKKU_KOKO := Vector3(0.24, 0.19, 0.172)
const NAPA_X := 0.084  # navat akun kehyksessä: plus +x (moottorin puolella), miinus -x
const NAPA_Z := 0.052
const JAKAJA := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0.75, -0.6614), Vector3(0, -0.6614, -0.75)), Vector3(0.13, 0.5, -1.432))  # +Y kannen suuntaan
const KANSI_Y := 0.112  # jakajan kannen pohja jakajan akselilla
const NAPA_R := 0.0215
const LATURI_NIVEL := Vector3(0.0, 0.378, -1.488)
const HIHNA_X := 0.358
const KAMPI := [Vector2(-1.36, 0.40), 0.064]  # hihnapyörät (z, y), säde
const PUMPPU := [Vector2(-1.3384, 0.5471), 0.05]
const LATURI_C := Vector3(0.0, 0.094, -0.062)  # laturin akseli nivelestä
const LATURI_R := 0.034
const KIREYS_KULMA := 0.17  # laturin kääntö (rad) löysästä kireään
const RAUTA_TUKI := Vector3(0.27, 0.5, -1.47)  # vääntökangen tukipiste (kangen keskilinja) laturin ja lohkon välissä
const LEPO_X := [0.21, -0.03, -0.14, 0.09]  # irti olevien tulpanhattujen paikat jäähdyttimen päällä (navan k mukaan): johdot ristissä

const LIKA := """
shader_type spatial;
uniform vec4 vari : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float karheus = 0.5;
uniform float metalli = 0.0;
uniform float lika = 0.5;
uniform float ruoste = 0.0;
uniform float koko = 22.0;
varying vec3 p;
varying vec3 n;
float h(vec3 q) { q = fract(q * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.x + q.y) * q.z); }
float k(vec3 q) {
	vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	float a = k(p * koko) * 0.55 + k(p * koko * 2.7 + 7.1) * 0.3 + k(p * koko * 7.3 + 3.3) * 0.15;
	float b = k(p * koko * 0.45 + 19.0) * 0.6 + k(p * koko * 1.7 + 5.0) * 0.4;
	vec3 c = vari.rgb * (0.86 + 0.28 * a);
	float g = smoothstep(0.62 - 0.3 * lika, 0.86, b * 0.75 + a * 0.35 + 0.08 * (1.0 - n.y)) * lika;
	c = mix(c, vec3(0.013, 0.0105, 0.008), g * 0.8);
	float poly = smoothstep(0.3, 1.0, n.y) * lika * 0.22 * (0.4 + a);
	c = mix(c, vec3(0.17, 0.14, 0.1), poly);
	float r = smoothstep(0.7 - 0.42 * ruoste, 0.78 - 0.3 * ruoste, a * 0.6 + b * 0.5) * step(0.001, ruoste);
	c = mix(c, mix(vec3(0.045, 0.014, 0.005), vec3(0.17, 0.062, 0.02), a), r);
	ALBEDO = c;
	METALLIC = metalli * (1.0 - g) * (1.0 - r) * (1.0 - poly);
	ROUGHNESS = clamp(mix(karheus + (a - 0.5) * 0.22, 0.93, max(max(g * 0.7, r), poly)), 0.12, 1.0);
	SPECULAR = 0.42;
}
"""

static var _aineet := {}
static var _sh: Shader


## Likainen konepinta: lika = öljyistä pölyä koloissa, ruoste = ruosteläikkien osuus.
static func aine(c: Color, karheus := 0.55, metalli := 0.0, lika := 0.5, ruoste := 0.0, koko := 22.0) -> ShaderMaterial:
	var k := "%s|%.2f|%.2f|%.2f|%.2f|%.0f" % [c.to_html(), karheus, metalli, lika, ruoste, koko]
	var m: ShaderMaterial = Lukko.hae(_aineet, k)
	if m == null:
		if _sh == null:
			_sh = Shader.new()
			_sh.code = LIKA
		m = ShaderMaterial.new()
		m.shader = _sh
		m.set_shader_parameter("vari", c)
		m.set_shader_parameter("karheus", karheus)
		m.set_shader_parameter("metalli", metalli)
		m.set_shader_parameter("lika", lika)
		m.set_shader_parameter("ruoste", ruoste)
		m.set_shader_parameter("koko", koko)
		Lukko.aseta(_aineet, k, m)
	return m


static func kumi() -> ShaderMaterial:
	return aine(Color(0.05, 0.05, 0.052), 0.62, 0.0, 0.35)


static func muovi() -> ShaderMaterial:
	return aine(Color(0.045, 0.046, 0.05), 0.42, 0.0, 0.4)


static func alu() -> ShaderMaterial:
	return aine(Color(0.53, 0.53, 0.515), 0.5, 0.5, 0.75)


static func teras(ruoste := 0.1) -> ShaderMaterial:
	return aine(Color(0.5, 0.505, 0.52), 0.38, 0.7, 0.35, ruoste)


# --- Muodot ------------------------------------------------------------------------------------------------------------

## Pehmeä käyrä pisteiden läpi tasavälein.
static func kayra(pts: Array, vali := 0.008) -> PackedVector3Array:
	var c := Curve3D.new()
	c.bake_interval = 0.004
	for i in pts.size():
		var t := Vector3.ZERO
		if i > 0 and i < pts.size() - 1:
			var a: Vector3 = pts[i] - pts[i - 1]
			var b: Vector3 = pts[i + 1] - pts[i]
			t = (a.normalized() + b.normalized()).normalized() * minf(a.length(), b.length()) * 0.36
		c.add_point(pts[i], -t, t)
	var l := c.get_baked_length()
	var n := maxi(2, ceili(l / vali))
	var out := PackedVector3Array()
	for i in n + 1:
		out.append(c.sample_baked(l * i / n, true))
	return out


## Letku tai putki pisteiden läpi. rypyt > 0: haitariletku, jonka rypyt ovat näin syviä (väli 7 mm).
static func letku(p: Node3D, pts: Array, r: float, mat: Material, sivut := 14, rypyt := 0.0) -> MeshInstance3D:
	var q := kayra(pts, 0.0035 if rypyt > 0.0 else 0.009)
	var am := ArrayMesh.new()
	if rypyt <= 0.0:
		Kamat.johtoverkko(am, q, r, sivut)
	else:
		var n := q.size()
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		var sivu := Vector3.ZERO
		for i in n:
			var t := (q[mini(i + 1, n - 1)] - q[maxi(i - 1, 0)]).normalized()
			if sivu == Vector3.ZERO:
				sivu = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
			sivu = (sivu - t * sivu.dot(t)).normalized()
			var yla := sivu.cross(t)
			for k in sivut:
				var a := TAU * k / sivut
				v.append(q[i] + (sivu * cos(a) + yla * sin(a)) * (r + (rypyt if i % 2 == 0 else -rypyt)))
		for i in n - 1:
			for k in sivut:
				var a := i * sivut + k
				var b := i * sivut + (k + 1) % sivut
				ix.append_array([a, b, a + sivut, b, b + sivut, a + sivut])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in v:
			st.add_vertex(x)
		for x in ix:
			st.add_index(x)
		st.generate_normals()
		am = st.commit()
	return S.osa(p, am, Vector3.ZERO, mat)


## Letkunkiristin: metallipanta pisteessä c akselin d ympärillä ja ruuvi.
static func kiristin(p: Node3D, c: Vector3, d: Vector3, r: float) -> void:
	var n := Node3D.new()
	n.transform = Transform3D(_akselille(d), c)
	p.add_child(n)
	S.osa(n, Kivi.sorvi([Vector2(r, -0.005), Vector2(r + 0.0016, -0.005), Vector2(r + 0.0016, 0.005), Vector2(r, 0.005)], 28), Vector3.ZERO, teras(0.25))
	S.osa(n, S.pehmuste(Vector3(0.011, 0.009, 0.015), 0.0015), Vector3(r + 0.005, 0, 0), teras(0.25))
	S.osa(n, B.cyl(0.0035, 0.0035, 0.022, 8), Vector3(r + 0.006, 0, 0.003), teras(0.1), Vector3(90, 0, 0))


## Kanta, jonka +Y on suuntaan d.
static func _akselille(d: Vector3) -> Basis:
	d = d.normalized()
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, d, x.cross(d))


## Kanta, jonka +Z on suuntaan d ja +Y mahdollisimman ylös.
static func _kohti(d: Vector3) -> Basis:
	d = d.normalized()
	var x := Vector3.UP.cross(d).normalized()
	return Basis(x, d.cross(x), d)


## Sorvattu kappale pisteessä c akselin d suuntaan; profiili (säde, korkeus).
static func sorvi(p: Node3D, prof: Array, c: Vector3, d: Vector3, mat: Material, seg := 24) -> MeshInstance3D:
	var m := S.osa(p, Kivi.sorvi(prof, seg), c, mat)
	m.basis = _akselille(d)
	return m


## Viistottu levy, jonka ääriviiva on xz-tasossa (Vector2(x, z)), y0..y1.
static func levy(ulko: PackedVector2Array, y0: float, y1: float, viiste := 0.004) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(ulko):
		ulko.reverse()
	var sisa_l := Geometry2D.offset_polygon(ulko, -viiste, Geometry2D.JOIN_ROUND)
	var sisa: PackedVector2Array = sisa_l[0] if not sisa_l.is_empty() else ulko
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kolmio := func(a: Vector3, b: Vector3, c: Vector3, ulos: Vector3) -> void:
		var nn := (b - a).cross(c - a)
		if nn.length() < 1e-12:
			return
		nn = nn.normalized()
		if nn.dot(ulos) > 0.0:  # Godotissa etupuoli on myötäpäivään: normaali vastakkaiseen suuntaan kuin ristitulo
			var t := b
			b = c
			c = t
		else:
			nn = -nn
		for q: Vector3 in [a, b, c]:
			st.set_normal(nn)
			st.add_vertex(q)
	for sivu: Array in [[y1, Vector3.UP], [y0, Vector3.DOWN]]:
		var tri := Geometry2D.triangulate_polygon(sisa)
		for i in range(0, tri.size(), 3):
			kolmio.call(Vector3(sisa[tri[i]].x, sivu[0], sisa[tri[i]].y), Vector3(sisa[tri[i + 1]].x, sivu[0], sisa[tri[i + 1]].y),
				Vector3(sisa[tri[i + 2]].x, sivu[0], sisa[tri[i + 2]].y), sivu[1])
	var renkaat := [[sisa, y0], [ulko, y0 + viiste], [ulko, y1 - viiste], [sisa, y1]]
	for r in 3:
		var a: PackedVector2Array = renkaat[r][0]
		var b: PackedVector2Array = renkaat[r + 1][0]
		# Eri pistemäärät: molemmat kierretään kulman mukaan samasta alkupisteestä.
		var na := 48
		var ka := _tasavali(a, na)
		var kb := _tasavali(b, na)
		var paras := 0
		for s in na:
			if kb[s].distance_to(ka[0]) < kb[paras].distance_to(ka[0]):
				paras = s
		for i in na:
			var j := (i + 1) % na
			var p0 := Vector3(ka[i].x, renkaat[r][1], ka[i].y)
			var p1 := Vector3(ka[j].x, renkaat[r][1], ka[j].y)
			var q0 := Vector3(kb[(i + paras) % na].x, renkaat[r + 1][1], kb[(i + paras) % na].y)
			var q1 := Vector3(kb[(j + paras) % na].x, renkaat[r + 1][1], kb[(j + paras) % na].y)
			var suunta := (ka[j] - ka[i]).normalized()
			var ulos := Vector3(suunta.y, [-0.7, 0.0, 0.7][r], -suunta.x)
			kolmio.call(p0, p1, q0, ulos)
			kolmio.call(p1, q1, q0, ulos)
	return st.commit()


static func _tasavali(a: PackedVector2Array, n: int) -> PackedVector2Array:
	var l := 0.0
	for i in a.size():
		l += a[i].distance_to(a[(i + 1) % a.size()])
	var out := PackedVector2Array()
	var i := 0
	var kuljettu := 0.0
	for k in n:
		var s := l * k / n
		while kuljettu + a[i].distance_to(a[(i + 1) % a.size()]) < s and i < a.size() - 1:
			kuljettu += a[i].distance_to(a[(i + 1) % a.size()])
			i += 1
		out.append(a[i].lerp(a[(i + 1) % a.size()], clampf((s - kuljettu) / maxf(a[i].distance_to(a[(i + 1) % a.size()]), 1e-6), 0.0, 1.0)))
	return out


static func pultti(p: Node3D, c: Vector3, d: Vector3, r := 0.006, ruoste := 0.35) -> void:
	var n := Node3D.new()
	n.transform = Transform3D(_akselille(d), c)
	p.add_child(n)
	S.osa(n, B.cyl(r * 1.55, r * 1.55, r * 0.25, 16), Vector3(0, r * 0.12, 0), teras(ruoste))
	S.osa(n, B.cyl(r, r, r * 0.9, 6), Vector3(0, r * 0.65, 0), teras(ruoste))


# --- Kokoaminen --------------------------------------------------------------------------------------------------------

const NAKYY := 30.0  # metriä: osat piirretään tätä lähempää


## Koko moottoritila autoon. kori = pellin väri. Uuden akun laji vaihdetaan vaihda_uusi:lla.
static func rakenna(auto: Node3D, kori := Color(0.71, 0.64, 0.47)) -> Dictionary:
	var juuri := Node3D.new()
	juuri.name = "Moottoritila"
	auto.add_child(juuri)
	var kiintea := Node3D.new()
	kiintea.name = "Kiintea"
	juuri.add_child(kiintea)
	_pellit(kiintea, kori)
	_jaahdytin(kiintea)
	_apulaitteet(kiintea, kori)
	_konepelti(kiintea, kori)
	var kone := Node3D.new()
	kone.name = "Kone"
	juuri.add_child(kone)
	_lohko(kone)
	_imu(kone)
	_jakaja(kone)
	var d := {"juuri": juuri, "kone": kone}
	d.laturi = _laturi(kone)
	d.pyorat = [_pyora(kone, KAMPI, 0.022, 5), _pyora(kone, PUMPPU, 0.02, 4), (d.laturi as Node3D).get_meta("pyora")]
	var hihna := MeshInstance3D.new()
	hihna.name = "Hihna"
	hihna.mesh = ArrayMesh.new()
	hihna.material_override = aine(Color(0.055, 0.055, 0.055), 0.7, 0.0, 0.3)
	hihna.set_meta("liikkuu", true)
	kone.add_child(hihna)
	d.hihna = hihna
	d.tuuletin = _tuuletin(kiintea)
	d.johdot = []
	for k in 4:
		var j := Johto.new()
		kone.add_child(j)
		j.alusta(k)
		d.johdot.append(j)
	d.vanha = akku("vanha")
	d.uusi = akku("ostettu")
	for n: Node3D in [d.vanha, d.uusi]:
		juuri.add_child(n)
		n.position = AKKU
	d.kengat = {}
	for napa: String in ["plus", "miinus"]:
		var kk := Kenka.new()
		juuri.add_child(kk)
		kk.alusta(napa)
		d.kengat[napa] = kk
	Kamat.tiivista(kiintea)
	Kamat.tiivista(kone)
	for gi: GeometryInstance3D in juuri.find_children("*", "GeometryInstance3D", true, false):
		gi.visibility_range_end = NAKYY  # pihan toiselta laidalta konehuoneesta ei erota osia
	aseta(d, 0)
	auto.set_meta("moottoritila", d)
	return d


## Moottoritila siihen tilaan, johon korjaus on edennyt (0 = mitään ei ole tehty, 1 = akku, 2 = tulpanjohdot, 3 = hihna).
static func aseta(d: Dictionary, korjattu: int) -> void:
	(d.vanha as Node3D).visible = korjattu < 1
	(d.uusi as Node3D).visible = korjattu >= 1
	for n: Node3D in [d.vanha, d.uusi]:
		n.transform = Transform3D(Basis.IDENTITY, AKKU)
		kahva(n, 0.0)
	for napa: String in d.kengat:
		var k: Kenka = d.kengat[napa]
		k.asento(napakohta(napa), 0.0, 1.0)
		k.puhdista(1.0 if korjattu >= 1 else 0.0)
	for k in 4:
		var j: Johto = d.johdot[k]
		j.hattu(tulppa(SYTYTYS[k]) if korjattu >= 2 else lepo(k))
		j.sylinteri = SYTYTYS[k] if korjattu >= 2 else -1
		j.heti()
	kireys(d, 0.63 if korjattu >= 3 else 0.12)


## Navan kohta auton kehyksessä (+Y ylös), akku telineessä.
static func napakohta(napa: String) -> Transform3D:
	return Transform3D(Basis.IDENTITY, AKKU + Vector3(NAPA_X if napa == "plus" else -NAPA_X, AKKU_KOKO.y, NAPA_Z))


## Tulppa (sylinteri 1..4): +Z ulos kannesta. Ykkönen vauhtipyörän päässä (-X).
static func tulppa(c: int) -> Transform3D:
	var d := (E.basis * Vector3(0, 0.35, -1.0)).normalized()
	return Transform3D(_kohti(d), E * Vector3(-0.1425 + 0.095 * (c - 1), 0.245, -0.085) + d * 0.026)


## Jakajan napa k myötäpäivään ykkösestä (pelaajan suunnasta): +Z ulos kannesta.
static func napa(k: int) -> Transform3D:
	var a := deg_to_rad(-45.0 + 90.0 * k)
	# Jakajan kehyksessä +X on ruudun oikealle ja -Z:n puoli ruudun ylös (kannen +Y katsojaan).
	var q := JAKAJA * Vector3(sin(a) * NAPA_R, KANSI_Y + 0.047, -cos(a) * NAPA_R)
	var d := JAKAJA.basis.y
	return Transform3D(_kohti(d), q)


## Irti olevan hatun lepopaikka jäähdyttimen yläsäiliön päällä: hatun suu nojaa peltiin, ja jäykkä johto pitää toisen pään koholla.
static func lepo(k: int) -> Transform3D:
	var d := Vector3(0.12 * (k - 1.5) / 1.5, 0.55, 1.0).normalized()
	return Transform3D(_kohti(d), Vector3(LEPO_X[k], 0.7885, -1.772))


static func laturin_tila(d: Dictionary) -> Transform3D:
	return (d.laturi as Node3D).transform


## Kiristyspultin kanta auton kehyksessä: +Z ulos moottorista (+X), +Y alas (räikän varsi ylös).
static func kiristyspultti(d: Dictionary) -> Transform3D:
	var l: Node3D = d.laturi
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), l.transform * (l.get_meta("mutteri") as Node3D).position)


## Vääntökanki laturin takana kireydellä k: kärki painaa kuorta eteen (-Z), kanki tukeutuu valukorvaan ja kahva kääntyy taakse. Origo = kärki,
## varsi -Y (tyokalu("rauta")).
static func kanki(d: Dictionary) -> Transform3D:
	var c := laturin_tila(d) * (LATURI_C + Vector3(RAUTA_TUKI.x, 0, 0))
	var karki := Vector3(RAUTA_TUKI.x - 0.02, 0.445, 0.0)
	karki.z = c.z + sqrt(maxf(0.0602 * 0.0602 - pow(karki.y - c.y, 2.0), 0.0)) + 0.0065
	var y := (karki - RAUTA_TUKI).normalized()
	var z := (Vector3(0, 0, 1) - y * y.z).normalized()
	return Transform3D(Basis(y.cross(z), y, z), karki)


## Akun kahva: u 0 = taitettu kannen etureunaan, 1 = pystyssä.
static func kahva(akku_n: Node3D, u: float) -> void:
	var k := akku_n.get_node("Kahva") as Node3D
	var a := -deg_to_rad(66.0) * (1.0 - u)
	var y0: Vector3 = akku_n.get_meta("kahva")
	var nivel := y0 - Vector3(0, 0.078, 0)
	k.transform = Transform3D(Basis(Vector3.RIGHT, a), nivel) * Transform3D(Basis.IDENTITY, Vector3(0, 0.078, 0))


## Uuden akun ulkonäkö sen mukaan, mistä se hankittiin ("ostettu" tai "loytynyt").
static func vaihda_uusi(d: Dictionary, laji: String) -> void:
	var vanha: Node3D = d.uusi
	if vanha.name == "Akku_" + laji:
		return
	var n := akku(laji)
	vanha.get_parent().add_child(n)
	n.transform = vanha.transform
	n.visible = vanha.visible
	vanha.queue_free()
	d.uusi = n


## Hihnan kireys 0..1 (0,55–0,72 on hyvä): laturi kääntyy nivelen ympäri ja hihna oikenee. vaihe = hihnan kulma käydessä, lepatus = metriä.
static func kireys(d: Dictionary, k: float, vaihe := 0.0, lepatus := 0.0) -> void:
	var l: Node3D = d.laturi
	l.rotation.x = -KIREYS_KULMA * (k - 0.5)
	var c := l.transform * LATURI_C
	hihnaverkko((d.hihna as MeshInstance3D).mesh, [KAMPI, PUMPPU, [Vector2(c.z, c.y), LATURI_R]], clampf(1.0 - k / 0.62, 0.0, 1.0), vaihe, lepatus)
	d.kireys = k


# --- Kori ja apulaitteet -----------------------------------------------------------------------------------------------

static func _pellit(p: Node3D, kori: Color) -> void:
	var pelti := aine(kori.darkened(0.12), 0.55, 0.0, 0.8, 0.42, 9.0)
	var tumma := aine(Color(0.06, 0.055, 0.05), 0.9, 0.0, 0.6)
	var musta := kumi()
	var kz := (Z0 + Z1) / 2.0
	S.laatikko(p, Vector3(X * 2.0, 0.012, Z1 - Z0), Vector3(0, POHJA + 0.006, kz), tumma)
	# Etupalkin takaseinä jäähdyttimen ympärillä ja runkopalkit.
	S.laatikko(p, Vector3(X * 2.0, 0.24, 0.01), Vector3(0, POHJA + 0.12, Z0 + 0.012), tumma)
	for s: float in [-1.0, 1.0]:
		# Sisälokasuoja ja sen yläreunan laippa seuraavat lokasuojan taivutettua reunaa (auto_muoto.gd).
		for k in 8:
			var a := reuna(lerpf(Z0, Z1, k / 8.0))
			var b := reuna(lerpf(Z0, Z1, (k + 1) / 8.0))
			var c := (a + b) / 2.0
			var kulma := rad_to_deg(atan2(b.x - a.x, b.z - a.z)) * s
			var pit := a.distance_to(b) + 0.002
			S.laatikko(p, Vector3(0.008, c.y - 0.03 - POHJA, pit), Vector3(s * (c.x - 0.003), (c.y - 0.03 + POHJA) / 2.0, c.z), pelti, Vector3(0, kulma, 0))
			var l := S.laatikko(p, Vector3(0.03, 0.003, pit), Vector3(s * (c.x - 0.013), c.y - 0.026, c.z), pelti)
			l.basis = Basis.looking_at(Vector3(s * (a.x - b.x), a.y - b.y, a.z - b.z), Vector3.UP)
			if k % 2 == 1:
				pultti(p, Vector3(s * (c.x - 0.013), c.y - 0.0245, c.z), Vector3(0, 1, -0.1), 0.005, 0.6)
		S.osa(p, S.pehmuste(Vector3(0.07, 0.06, Z1 - Z0 - 0.02), 0.008), Vector3(s * 0.425, POHJA + 0.035, kz), pelti)
		# Pyöräkotelo työntyy tilaan, ja sen päällä iskunvaimentimen torni.
		sorvi(p, [Vector2(0.0, 0.0), Vector2(0.345, 0.0), Vector2(0.362, 0.014), Vector2(0.362, 0.14), Vector2(0.0, 0.14)], Vector3(s * 0.466, 0.335, -1.285), Vector3(s, 0, 0), pelti, 44)
		sorvi(p, [Vector2(0.095, -0.05), Vector2(0.078, 0.0), Vector2(0.07, 0.045), Vector2(0.058, 0.055), Vector2(0.0, 0.055)], Vector3(s * 0.555, 0.665, -1.2), Vector3(0, 1, 0), pelti, 32)
		sorvi(p, [Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.034, 0.007), Vector2(0.02, 0.012), Vector2(0.0, 0.012)], Vector3(s * 0.555, 0.72, -1.2), Vector3(0, 1, 0), musta)
		pultti(p, Vector3(s * 0.555, 0.732, -1.2), Vector3(0, 1, 0), 0.009, 0.7)
	# Tulipelti: prässäykset, eristematto, kumitiiviste ja johtosarja.
	S.laatikko(p, Vector3(X * 2.0, 0.62, 0.012), Vector3(0, POHJA + 0.31, Z1 + 0.004), pelti)
	S.osa(p, S.pehmuste(Vector3(0.9, 0.24, 0.02), 0.008), Vector3(0, 0.62, Z1 - 0.008), aine(Color(0.09, 0.085, 0.08), 0.95, 0.0, 0.5))
	for k in 5:
		S.osa(p, S.pehmuste(Vector3(0.17, 0.018, 0.012), 0.005), Vector3(-0.44 + 0.22 * k, 0.8, Z1 - 0.006), pelti)
	letku(p, [Vector3(-0.6, 0.905, Z1 - 0.004), Vector3(-0.2, 0.908, Z1 - 0.004), Vector3(0.2, 0.908, Z1 - 0.004), Vector3(0.6, 0.905, Z1 - 0.004)], 0.009, musta, 10)
	letku(p, [Vector3(0.52, 0.875, Z1 - 0.012), Vector3(0.4, 0.866, Z1 - 0.018), Vector3(0.12, 0.86, Z1 - 0.018), Vector3(-0.15, 0.858, Z1 - 0.018), Vector3(-0.42, 0.84, Z1 - 0.03),
		Vector3(-0.585, 0.78, -1.05), Vector3(-0.592, 0.735, -1.2), Vector3(-0.588, 0.712, -1.38), Vector3(-0.578, 0.66, -1.5), Vector3(-0.575, 0.58, -1.53)], 0.008, aine(Color(0.04, 0.04, 0.045), 0.8, 0.0, 0.4), 9)
	for k in 5:  # johtosarjan pannat
		S.laatikko(p, Vector3(0.008, 0.024, 0.02), Vector3(-0.3 + 0.18 * k, 0.859, Z1 - 0.014), teras(0.4))
	# Etupalkki: konepellin lukko, tyyppikilvet, tarra ja maalarinteippi, johon sytytysjärjestys on kirjoitettu.
	var lk := palkki(0.0)
	S.osa(p, S.pehmuste(Vector3(0.1, 0.005, 0.066), 0.002), lk + Vector3(0, 0.002, 0), teras(0.5))
	sorvi(p, [Vector2(0.011, 0.0), Vector2(0.02, 0.0), Vector2(0.02, 0.005), Vector2(0.011, 0.005), Vector2(0.011, 0.0)], lk + Vector3(0, 0.004, 0), Vector3(0, 1, 0), teras(0.3))
	S.osa(p, B.cyl(0.0112, 0.0112, 0.001, 20), lk + Vector3(0, 0.0047, 0), aine(Color(0.01, 0.01, 0.01), 0.9))
	for s: float in [-1.0, 1.0]:
		pultti(p, lk + Vector3(s * 0.037, 0.0045, 0), Vector3(0, 1, 0), 0.005, 0.6)
	var kilpi := palkki(0.46)
	var kal := Vector3(0, 0, -1.8)
	S.osa(p, S.pehmuste(Vector3(0.115, 0.0016, 0.05), 0.0006), kilpi + Vector3(0, 0.0012, 0), aine(Color(0.03, 0.03, 0.035), 0.35, 0.3, 0.2), kal)
	for r in 3:
		Kamat.merkinta(p, ["TALBOT", "TYPE 2 AGL   1442 cm³", "VF3 2AG 0104 1996"][r], kilpi + Vector3(0, 0.0032, 0.0135 - 0.0135 * r), 0.007 if r == 0 else 0.0045, Color(0.8, 0.8, 0.78), Vector3(-90, 180, 0) + kal)
	var lappu := palkki(-0.33)
	S.osa(p, S.pehmuste(Vector3(0.07, 0.0014, 0.036), 0.0005), lappu + Vector3(0, 0.0012, 0), aine(Color(0.85, 0.82, 0.7), 0.7, 0.0, 0.35), -kal)
	Kamat.merkinta(p, "PAKKASNESTE", lappu + Vector3(0, 0.003, 0.008), 0.0055, Color(0.1, 0.2, 0.5), Vector3(-90, 180, 0) - kal)
	Kamat.merkinta(p, "-35 °C  9/94", lappu + Vector3(0, 0.003, -0.006), 0.0065, Color(0.15, 0.15, 0.2), Vector3(-90, 180, 0) - kal, "kasin")
	# Konepellin tukitanko oikeassa lokasuojassa akun takana (ei käsien tiellä): pää pellin reunapalkin kolossa.
	var u := Vector3(0, sin(PELTI_KULMA), -cos(PELTI_KULMA))
	var ylh := PELTI_SARANA + u * 0.6 + Vector3(0, -cos(PELTI_KULMA), -sin(PELTI_KULMA)) * 0.052 + Vector3(-0.545, 0, 0)
	var alh := reuna(-1.36) * Vector3(-1, 1, 1) + Vector3(0.016, -0.022, 0)
	letku(p, [alh, alh + Vector3(0, 0.018, 0.004), ylh - (ylh - alh).normalized() * 0.03, ylh], 0.0048, aine(Color(0.12, 0.12, 0.125), 0.5, 0.4, 0.4, 0.3), 10)
	S.osa(p, S.pehmuste(Vector3(0.03, 0.01, 0.024), 0.003), alh + Vector3(0, -0.001, 0), kumi())


## Etupalkin (lukkopalkin) yläpinnan keskilinja x:n kohdalla: korin taivutus (auto_muoto.gd) holvaa ja työntää sitä keskeltä eteen.
static func palkki(x: float) -> Vector3:
	var e := 1.0 - pow(x / 0.81, 2.0)
	return Vector3(x, 0.8 + 0.0217 * e, -1.86 - 0.045 * e)


## Lokasuojan yläreunan sisäsärmä z:n kohdalla (x positiivisena).
static func reuna(z: float) -> Vector3:
	var u := clampf((-1.0 - z) / 0.95, 0.0, 1.0)
	var y := lerpf(0.8, 0.865, (z + 1.92) / 0.52) if z < -1.4 else lerpf(0.865, 0.93, (z + 1.4) / 0.58)
	return Vector3(X - 0.042 * u * u, y + 0.01, z)


## Avoimen konepellin sisäpuoli (vehicles.gd: sarana, 52° auki, pituus 1,05 m): vahvikekehys, lukon tappi, pesurin letku ja huoltolappu.
static func _konepelti(p: Node3D, kori: Color) -> void:
	var n := Node3D.new()
	var u := Vector3(0, sin(PELTI_KULMA), -cos(PELTI_KULMA))  # saranasta kärkeen
	var ala := u.cross(Vector3.RIGHT).normalized()
	if ala.y > 0.0:
		ala = -ala
	# n: +Y pellin kärkeen, +Z pellistä moottoriin päin, +X ruudun oikealle.
	n.transform = Transform3D(Basis(u.cross(ala), u, ala), PELTI_SARANA + ala * 0.015)
	p.add_child(n)
	var pelti := aine(kori.darkened(0.2), 0.6, 0.0, 0.85, 0.35, 8.0)
	var l := PELTI_PIT
	S.osa(n, S.pehmuste(Vector3(1.17, l - 0.05, 0.012), 0.005), Vector3(0, l / 2.0, 0.018), pelti)
	var m := n
	n = Node3D.new()  # vahvikkeet ja osat sisäpellin pinnassa
	n.position.z = 0.02
	m.add_child(n)
	for s: float in [-1.0, 1.0]:  # reunapalkit ja vinot vahvikkeet
		S.osa(n, S.pehmuste(Vector3(0.075, l - 0.06, 0.03), 0.01), Vector3(s * 0.575, l / 2.0, 0.012), pelti)
		var pit := Vector2(0.5, l - 0.22).length()
		S.osa(n, S.pehmuste(Vector3(0.05, pit, 0.022), 0.009), Vector3(s * 0.285, l / 2.0 + 0.01, 0.008), pelti, Vector3(0, 0, s * rad_to_deg(atan2(0.5, l - 0.22)) * -1.0))
		for k in 3:
			S.osa(n, B.cyl(0.011, 0.011, 0.006, 16), Vector3(s * 0.575, 0.2 + 0.3 * k, 0.027), kumi(), Vector3(90, 0, 0))
		S.osa(n, S.pehmuste(Vector3(0.05, 0.13, 0.03), 0.006), Vector3(s * 0.52, 0.07, 0.022), teras(0.7))  # sarana
		for k in 2:
			pultti(n, Vector3(s * 0.52, 0.045 + 0.05 * k, 0.037), Vector3(0, 0, 1), 0.0075, 0.6)
	S.osa(n, S.pehmuste(Vector3(1.2, 0.09, 0.032), 0.01), Vector3(0, l - 0.055, 0.013), pelti)
	S.osa(n, S.pehmuste(Vector3(1.2, 0.06, 0.028), 0.01), Vector3(0, 0.045, 0.011), pelti)
	# Lukon tappi, jousi ja varmistinkoukku etureunassa.
	S.osa(n, B.cyl(0.03, 0.03, 0.006, 24), Vector3(0, l - 0.058, 0.032), teras(0.5), Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.006, 0.006, 0.055, 12), Vector3(0, l - 0.058, 0.06), teras(0.2), Vector3(90, 0, 0))
	for k in 5:
		var rengas := TorusMesh.new()
		rengas.inner_radius = 0.011
		rengas.outer_radius = 0.0145
		rengas.rings = 18
		rengas.ring_segments = 7
		S.osa(n, rengas, Vector3(0, l - 0.058, 0.039 + 0.0075 * k), teras(0.4), Vector3(90, 0, 0))
	S.osa(n, S.pehmuste(Vector3(0.016, 0.012, 0.075), 0.003), Vector3(0.075, l - 0.05, 0.062), teras(0.5))
	# Lasinpesurin letku T-haaroineen suuttimille ja huoltolappu.
	letku(n, [Vector3(-0.44, 0.05, 0.03), Vector3(-0.3, 0.16, 0.022), Vector3(0.0, 0.2, 0.022), Vector3(0.25, 0.17, 0.022)], 0.003, kumi(), 7)
	letku(n, [Vector3(0.0, 0.2, 0.022), Vector3(-0.06, 0.13, 0.022), Vector3(-0.25, 0.1, 0.022)], 0.003, kumi(), 7)
	S.osa(n, S.pehmuste(Vector3(0.15, 0.1, 0.0016), 0.0006), Vector3(0.0, 0.42, 0.0048), aine(Color(0.86, 0.83, 0.7), 0.75, 0.0, 0.4), Vector3(0, 0, 3))
	for r in 4:
		Kamat.merkinta(n, ["ÖLJYNVAIHTO", "87 400 km", "KORJ. HUOPANEN", "seur. 97 400"][r], Vector3(0.0, 0.452 - 0.021 * r, 0.0062), 0.0115, Color(0.12, 0.16, 0.35) if r % 2 == 1 else Color(0.2, 0.15, 0.12), Vector3(0, 0, 3), "kasin" if r % 2 == 1 else "virallinen")


## Jäähdytin mustalla kuorella: yläsäiliö, kennosto, korkki ja letkuliitännät.
static func _jaahdytin(p: Node3D) -> void:
	var musta := aine(Color(0.05, 0.05, 0.052), 0.55, 0.15, 0.55, 0.3)
	S.osa(p, S.pehmuste(Vector3(0.56, 0.05, 0.05), 0.008), Vector3(0.03, 0.752, -1.752), musta)
	S.osa(p, S.pehmuste(Vector3(0.56, 0.05, 0.05), 0.008), Vector3(0.03, 0.405, -1.752), musta)
	for s: float in [-1.0, 1.0]:
		S.laatikko(p, Vector3(0.016, 0.32, 0.046), Vector3(0.03 + s * 0.272, 0.578, -1.752), musta)
	S.laatikko(p, Vector3(0.53, 0.3, 0.018), Vector3(0.03, 0.578, -1.75), aine(Color(0.035, 0.035, 0.037), 0.9, 0.0, 0.3))
	var era := S.Era.new()
	for k in 34:
		era.laatikko(Vector3(0.003, 0.3, 0.03), Vector3(0.03 - 0.255 + k * 0.01545, 0.578, -1.75), Color(0.13, 0.13, 0.13) if k % 2 == 0 else Color(0.2, 0.17, 0.13))
	era.valmis(p, "Kenno")
	for k in 5:
		pultti(p, Vector3(0.03 - 0.24 + k * 0.12, 0.7765, -1.752), Vector3(0, 1, 0), 0.004, 0.7)
	# Korkki oikealla (vihreä sinetti) ja ylivuotoletku paisuntasäiliöön.
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.021, 0.012), Vector2(0.0, 0.012)], Vector3(-0.215, 0.775, -1.752), Vector3(0, 1, 0), musta)
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.026, 0.004), Vector2(0.024, 0.012), Vector2(0.014, 0.014), Vector2(0.0, 0.014)], Vector3(-0.215, 0.786, -1.752), Vector3(0, 1, 0), teras(0.25), 12)


## Sähkötuuletin jäähdyttimen takana: kehikko ja pyörivä siipipyörä. Palauttaa siipipyörän.
static func _tuuletin(p: Node3D) -> Node3D:
	var c := Vector3(-0.1, 0.572, -1.69)
	var m := muovi()
	S.osa(p, Kivi.sorvi([Vector2(0.142, -0.026), Vector2(0.15, -0.026), Vector2(0.15, 0.024), Vector2(0.144, 0.028), Vector2(0.142, 0.024), Vector2(0.142, -0.026)], 44), c, m, Vector3(90, 0, 0))
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		S.laatikko(p, Vector3(0.014, 0.12, 0.006), c + Vector3(cos(a) * 0.09, sin(a) * 0.09, 0.024), m, Vector3(0, 0, rad_to_deg(a) - 90.0))
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.038, 0.0), Vector2(0.04, 0.004), Vector2(0.04, 0.05), Vector2(0.034, 0.058), Vector2(0.0, 0.058)], c + Vector3(0, 0, 0.012), Vector3(0, 0, 1), aine(Color(0.12, 0.12, 0.125), 0.5, 0.4, 0.5, 0.2))
	var t := Node3D.new()
	t.name = "Tuuletin"
	t.set_meta("liikkuu", true)
	t.position = c
	p.add_child(t)
	S.osa(t, B.cyl(0.034, 0.034, 0.03, 20), Vector3.ZERO, m, Vector3(90, 0, 0))
	for k in 6:
		var lapa := Node3D.new()
		lapa.rotation.z = k * TAU / 6.0
		t.add_child(lapa)
		S.osa(lapa, S.pehmuste(Vector3(0.052, 0.104, 0.003), 0.0012), Vector3(0, 0.084, 0), m, Vector3(0, 28, 0))
	return t


static func _apulaitteet(p: Node3D, kori: Color) -> void:
	var musta := kumi()
	var valko := aine(Color(0.8, 0.82, 0.74), 0.4, 0.0, 0.5)
	# Pissapojan säiliö: vihertävän valkoinen, musta korkki, pumppu ja ohut letku.
	var ps := Vector3(0.525, 0.79, -1.028)
	S.osa(p, S.pehmuste(Vector3(0.125, 0.13, 0.15), 0.018), ps + Vector3(0, 0.0, 0), valko)
	S.osa(p, S.pehmuste(Vector3(0.09, 0.05, 0.1), 0.014), ps + Vector3(0.008, -0.075, 0.018), valko)
	for k in 3:
		S.laatikko(p, Vector3(0.1255, 0.003, 0.13), ps + Vector3(0, -0.035 + 0.03 * k, 0), aine(Color(0.68, 0.71, 0.63), 0.5, 0.0, 0.5))
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.026, 0.006), Vector2(0.024, 0.014), Vector2(0.0, 0.016)], ps + Vector3(-0.01, 0.064, 0.02), Vector3(0, 1, 0), musta)
	letku(p, [ps + Vector3(-0.045, 0.05, -0.045), ps + Vector3(-0.075, 0.068, -0.03), ps + Vector3(-0.085, 0.08, 0.05), Vector3(0.42, 0.89, -0.9), Vector3(0.4, 0.915, Z1 - 0.005)], 0.0028, aine(Color(0.75, 0.76, 0.7), 0.4, 0.0, 0.3), 7)
	# Paisuntasäiliö (pallo) etukulmassa ja letku jäähdyttimeen.
	var pa := Vector3(0.512, 0.62, -1.7)
	sorvi(p, [Vector2(0.0, -0.066), Vector2(0.03, -0.06), Vector2(0.052, -0.041), Vector2(0.065, -0.012), Vector2(0.066, 0.008), Vector2(0.057, 0.035), Vector2(0.038, 0.057), Vector2(0.024, 0.064), Vector2(0.0, 0.066)],
		pa, Vector3(0, 1, 0), aine(Color(0.42, 0.55, 0.42), 0.35, 0.0, 0.55), 32)
	sorvi(p, [Vector2(0.066, -0.005), Vector2(0.069, -0.003), Vector2(0.069, 0.005), Vector2(0.066, 0.007)], pa, Vector3(0, 1, 0), aine(Color(0.36, 0.48, 0.36), 0.4, 0.0, 0.5), 32)
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.026, 0.004), Vector2(0.024, 0.018), Vector2(0.0, 0.02)], pa + Vector3(0, 0.062, 0), Vector3(0, 1, 0), musta, 14)
	letku(p, [pa + Vector3(-0.02, 0.07, 0.012), pa + Vector3(-0.055, 0.085, -0.02), Vector3(0.4, 0.725, -1.752), Vector3(0.335, 0.748, -1.754), Vector3(0.3, 0.744, -1.752)], 0.009, musta, 12)
	# Jarrutehostin, pääsylinteri ja kellertävä nestesäiliö (vasemmanpuoleinen ohjaus: -X).
	var j := Vector3(-0.355, 0.76, Z1 - 0.012)
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.108, 0.01), Vector2(0.11, 0.022), Vector2(0.1, 0.034), Vector2(0.085, 0.06), Vector2(0.04, 0.075), Vector2(0.0, 0.075)], j, Vector3(0, 0, -1),
		aine(Color(0.06, 0.06, 0.065), 0.4, 0.3, 0.5, 0.25), 36)
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.026, 0.02), Vector2(0.019, 0.025), Vector2(0.019, 0.13), Vector2(0.013, 0.137), Vector2(0.0, 0.137)], j + Vector3(0, 0, -0.072), Vector3(0, 0, -1), alu())
	var sail := aine(Color(0.83, 0.76, 0.5), 0.4, 0.0, 0.5)
	S.osa(p, S.pehmuste(Vector3(0.075, 0.06, 0.1), 0.01), j + Vector3(0, 0.063, -0.135), sail)
	S.laatikko(p, Vector3(0.0755, 0.002, 0.1005), j + Vector3(0, 0.072, -0.135), aine(Color(0.7, 0.62, 0.38), 0.5, 0.0, 0.5))
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.024, 0.005), Vector2(0.022, 0.014), Vector2(0.0, 0.016)], j + Vector3(0, 0.093, -0.135), Vector3(0, 1, 0), musta, 14)
	for s: float in [-1.0, 1.0]:  # jarruputket
		letku(p, [j + Vector3(-0.018, -0.005, -0.12 + s * 0.03), j + Vector3(-0.06, -0.01, -0.1 + s * 0.02), j + Vector3(-0.13, -0.09, -0.05), Vector3(-0.56 - 0.01 * s, 0.6, -0.95)], 0.0028, teras(0.3), 7)
	# Puola oikeassa lokasuojassa ja sytytysyksikön jäähdytysripa.
	var pu := Vector3(-0.575, 0.7, -1.0)
	S.osa(p, B.cyl(0.026, 0.026, 0.1, 24), pu, aine(Color(0.66, 0.67, 0.68), 0.35, 0.7, 0.5))
	sorvi(p, [Vector2(0.0, 0.0), Vector2(0.027, 0.0), Vector2(0.024, 0.016), Vector2(0.01, 0.022), Vector2(0.01, 0.04), Vector2(0.0, 0.04)], pu + Vector3(0, 0.05, 0), Vector3(0, 1, 0), aine(Color(0.1, 0.05, 0.04), 0.35, 0.0, 0.3))
	S.laatikko(p, Vector3(0.012, 0.03, 0.07), pu + Vector3(-0.022, 0, 0), teras(0.5))
	for k in 6:
		S.laatikko(p, Vector3(0.018, 0.06, 0.004), Vector3(-0.598, 0.79, -1.09 - k * 0.011), alu())
	S.laatikko(p, Vector3(0.008, 0.066, 0.07), Vector3(-0.609, 0.79, -1.1175), alu())
	# Akkuteline: ruosteinen pelti ja kulmaraudat.
	var ru := aine(Color(0.16, 0.13, 0.11), 0.85, 0.1, 0.6, 0.75)
	S.osa(p, S.pehmuste(Vector3(AKKU_KOKO.x + 0.018, 0.008, AKKU_KOKO.z + 0.02), 0.002), AKKU + Vector3(0, -0.005, 0), ru)
	for s: float in [-1.0, 1.0]:
		S.laatikko(p, Vector3(AKKU_KOKO.x + 0.018, 0.02, 0.003), AKKU + Vector3(0, 0.006, s * (AKKU_KOKO.z / 2.0 + 0.0085)), ru)
		S.laatikko(p, Vector3(0.003, 0.02, AKKU_KOKO.z + 0.02), AKKU + Vector3(s * (AKKU_KOKO.x / 2.0 + 0.0075), 0.006, 0), ru)
	S.laatikko(p, Vector3(0.05, 0.26, 0.12), AKKU + Vector3(0.02, -0.139, 0.0), aine(kori.darkened(0.2), 0.6, 0.0, 0.8, 0.6, 9.0))
	pultti(p, Vector3(-0.583, 0.669, -1.452), Vector3(0, 0.85, -0.5), 0.0065, 0.3)  # maadoitus pyöräkoteloon


# --- Kone --------------------------------------------------------------------------------------------------------------

static func _lohko(kone: Node3D) -> void:
	var l := Node3D.new()
	l.name = "Lohko"
	l.transform = E
	kone.add_child(l)
	var vihrea := aine(Color(0.15, 0.24, 0.2), 0.6, 0.15, 0.8, 0.12)
	var a := alu()
	S.osa(l, S.pehmuste(Vector3(0.42, 0.25, 0.175), 0.012), Vector3(0, 0.077, 0), vihrea)
	S.osa(l, S.pehmuste(Vector3(0.4, 0.09, 0.2), 0.014), Vector3(0, -0.07, 0.01), aine(Color(0.07, 0.07, 0.07), 0.6, 0.2, 0.7, 0.2))  # öljypohja
	for k in 4:  # sylinterien pullistumat ja pakkastulpat
		var x := -0.1425 + 0.095 * k
		S.osa(l, S.pehmuste(Vector3(0.078, 0.13, 0.02), 0.009), Vector3(x, 0.125, -0.089), vihrea)
		if k < 3:
			sorvi(l, [Vector2(0.0, -0.002), Vector2(0.012, -0.002), Vector2(0.016, 0.002), Vector2(0.018, 0.002), Vector2(0.018, -0.004)], Vector3(x + 0.0475, 0.05, -0.0885), Vector3(0, 0, -1), teras(0.55))
	for k in 7:  # lohkon ripa ja pultit öljypohjan laipassa
		pultti(l, Vector3(-0.18 + 0.06 * k, -0.034, -0.094), Vector3(0, 0, -1), 0.0045, 0.5)
	S.laatikko(l, Vector3(0.42, 0.008, 0.19), Vector3(0, -0.03, 0), vihrea)
	# Kansi: alumiinia, tulpan syvennykset ja kannenpultit.
	S.laatikko(l, Vector3(0.424, 0.003, 0.176), Vector3(0, 0.2025, 0), aine(Color(0.25, 0.18, 0.12), 0.7, 0.3, 0.3))  # tiiviste
	S.osa(l, S.pehmuste(Vector3(0.42, 0.088, 0.166), 0.008), Vector3(0, 0.248, 0), a)
	for k in 5:
		S.osa(l, S.pehmuste(Vector3(0.012, 0.07, 0.014), 0.004), Vector3(-0.19 + 0.095 * k, 0.246, -0.085), a)
	for c in range(1, 5):
		var t := E.affine_inverse() * tulppa(c)
		sorvi(l, [Vector2(0.0, -0.032), Vector2(0.0165, -0.032), Vector2(0.0165, -0.024), Vector2(0.0, -0.024)], t.origin, t.basis.z, a)
		S.osa(l, B.cyl(0.0098, 0.0098, 0.01, 6), t * Vector3(0, 0, -0.02), teras(0.3)).basis = _akselille(t.basis.z)
		sorvi(l, [Vector2(0.0, -0.016), Vector2(0.0064, -0.016), Vector2(0.0064, -0.004), Vector2(0.005, 0.0), Vector2(0.0052, 0.003), Vector2(0.0044, 0.01), Vector2(0.0048, 0.013), Vector2(0.0038, 0.018), Vector2(0.0, 0.018)],
			t.origin, t.basis.z, aine(Color(0.9, 0.88, 0.82), 0.25, 0.0, 0.35), 16)
		sorvi(l, [Vector2(0.0, 0.017), Vector2(0.003, 0.017), Vector2(0.0034, 0.02), Vector2(0.003, 0.025), Vector2(0.0, 0.025)], t.origin, t.basis.z, teras(0.05), 12)
		# Sylinterin numero valkoisella maalikynällä kannen etureunaan.
		Kamat.merkinta(l, str(c), Vector3(-0.1425 + 0.095 * (c - 1) + 0.03, 0.262, -0.0922), 0.024, Color(0.96, 0.95, 0.88), Vector3(0, 180, 0), "kasin")
	# Venttiilikoppa: tummanharmaa prässätty pelti, reunalaippa, kiinnikkeet ja täyttökorkki hihnapäässä.
	var koppa := aine(Color(0.2, 0.205, 0.21), 0.42, 0.35, 0.6, 0.08)
	S.osa(l, S.pehmuste(Vector3(0.41, 0.008, 0.15), 0.003), Vector3(0, 0.297, 0), koppa)
	S.osa(l, S.pehmuste(Vector3(0.385, 0.062, 0.122), 0.016), Vector3(0, 0.322, 0), koppa)
	S.osa(l, S.pehmuste(Vector3(0.3, 0.008, 0.07), 0.004), Vector3(-0.02, 0.354, 0), koppa)
	for s: float in [-1.0, 1.0]:
		pultti(l, Vector3(s * 0.1 - 0.02, 0.358, 0), Vector3(0, 1, 0), 0.007, 0.3)
		for k in 4:
			pultti(l, Vector3(-0.17 + 0.113 * k, 0.301, s * 0.068), Vector3(0, 1, 0), 0.0045, 0.3)
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.022, 0.03), Vector2(0.0, 0.03)], Vector3(0.166, 0.345, 0.0), Vector3(0, 1, 0), koppa)
	var korkki := aine(Color(0.09, 0.09, 0.095), 0.4, 0.0, 0.45)
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.031, 0.0), Vector2(0.032, 0.004), Vector2(0.031, 0.014), Vector2(0.022, 0.017), Vector2(0.02, 0.013), Vector2(0.0, 0.013)], Vector3(0.166, 0.375, 0.0), Vector3(0, 1, 0), korkki, 8)
	# Jakokoppa hihnapäässä ja vauhtipyörän koppa + vaihteisto -X-päässä.
	S.osa(l, S.pehmuste(Vector3(0.036, 0.27, 0.165), 0.014), Vector3(0.226, 0.066, 0), a)
	for k in 8:
		var an := k * TAU / 8.0
		pultti(l, Vector3(0.244, 0.066 + sin(an) * 0.12, cos(an) * 0.07), Vector3(1, 0, 0), 0.005, 0.35)
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.152, 0.02), Vector2(0.135, 0.07), Vector2(0.09, 0.13), Vector2(0.0, 0.13)], Vector3(-0.21, 0.02, 0), Vector3(-1, 0, 0), a, 36)
	for k in 7:
		var an := -0.6 + k * 0.62
		S.laatikko(l, Vector3(0.09, 0.006, 0.05), Vector3(-0.275, 0.02 + sin(an) * 0.13, -cos(an) * 0.13), a, Vector3(rad_to_deg(an), 0, 14))
		pultti(l, Vector3(-0.232, 0.02 + sin(an) * 0.143, -cos(an) * 0.143), Vector3(-1, 0, 0), 0.006, 0.35)
	S.osa(l, S.pehmuste(Vector3(0.14, 0.15, 0.17), 0.03), Vector3(-0.4, 0.0, 0.02), a)
	S.osa(l, S.pehmuste(Vector3(0.05, 0.11, 0.13), 0.02), Vector3(-0.475, 0.015, 0.02), a)
	# Bensapumppu hihnapään puolella.
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.031, 0.012), Vector2(0.027, 0.014), Vector2(0.027, 0.02), Vector2(0.031, 0.022), Vector2(0.03, 0.03), Vector2(0.015, 0.04), Vector2(0.0, 0.042)], Vector3(0.172, 0.135, -0.086), Vector3(0, 0.1, -1), a, 28)
	S.osa(l, B.cyl(0.0045, 0.0045, 0.03, 10), Vector3(0.186, 0.158, -0.118), teras(0.2), Vector3(-20, 0, -20))
	# Öljynsuodatin lohkon edessä, mittatikku ja öljynpaineen tunnistin.
	var suod := aine(Color(0.72, 0.2, 0.07), 0.4, 0.1, 0.45)
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.014), Vector2(0.0, 0.014)], Vector3(-0.06, 0.02, -0.09), Vector3(0, 0.1, -1), a)
	sorvi(l, [Vector2(0.0, 0.012), Vector2(0.034, 0.012), Vector2(0.037, 0.016), Vector2(0.037, 0.078), Vector2(0.032, 0.086), Vector2(0.02, 0.089), Vector2(0.0, 0.089)], Vector3(-0.06, 0.02, -0.09), Vector3(0, 0.1, -1), suod, 28)
	letku(l, [Vector3(-0.19, 0.02, -0.092), Vector3(-0.2, 0.09, -0.112), Vector3(-0.203, 0.18, -0.118), Vector3(-0.203, 0.21, -0.12)], 0.0035, teras(0.2), 8)
	var silmu := TorusMesh.new()
	silmu.inner_radius = 0.0085
	silmu.outer_radius = 0.012
	silmu.rings = 18
	silmu.ring_segments = 8
	S.osa(l, silmu, Vector3(-0.203, 0.222, -0.12), aine(Color(0.85, 0.62, 0.08), 0.4, 0.0, 0.3), Vector3(90, 0, 0))
	# Termostaattikoppa ja jäähdyttimen yläletku.
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.02), Vector2(0.022, 0.03), Vector2(0.02, 0.045), Vector2(0.0, 0.045)], Vector3(-0.225, 0.25, 0.0), Vector3(-0.5, 1, -0.2), a)
	var ylos := E * Vector3(-0.2425, 0.285, -0.007)
	letku(kone, [ylos, ylos + Vector3(-0.018, 0.034, -0.012), Vector3(-0.21, 0.735, -1.31), Vector3(-0.243, 0.762, -1.44), Vector3(-0.252, 0.76, -1.58), Vector3(-0.24, 0.755, -1.68), Vector3(-0.222, 0.752, -1.732)], 0.0185, kumi(), 16)
	kiristin(kone, ylos + Vector3(-0.0095, 0.018, -0.0065), Vector3(-0.5, 1, -0.35), 0.0195)
	kiristin(kone, Vector3(-0.2285, 0.7528, -1.714), Vector3(0.33, -0.05, -1), 0.0195)
	Kamat.merkinta(l, "TALBOT", Vector3(-0.02, 0.3585, 0.0), 0.014, Color(0.62, 0.63, 0.64), Vector3(-90, 180, 0))


## Ilmanputsari, imukäyrä, kaasutin, vohvelikoppa, polttoaineletkut ja kaasuvaijeri.
static func _imu(k: Node3D) -> void:
	var m := muovi()
	var c := Vector3(0.02, 0.815, -0.985)
	# Lieriö poikittain tulipellin edessä: kaksi osaa, saumavanteet, salvat ja tarra.
	sorvi(k, [Vector2(0.0, -0.17), Vector2(0.066, -0.17), Vector2(0.074, -0.163), Vector2(0.076, -0.15), Vector2(0.076, 0.03), Vector2(0.081, 0.034), Vector2(0.081, 0.046), Vector2(0.077, 0.05), Vector2(0.077, 0.15), Vector2(0.071, 0.162), Vector2(0.0, 0.165)],
		c, Vector3(1, 0, 0), m, 40)
	for x: float in [-0.148, -0.06, 0.1, 0.13]:
		sorvi(k, [Vector2(0.076, -0.003), Vector2(0.0795, -0.0015), Vector2(0.0795, 0.0015), Vector2(0.076, 0.003)], c + Vector3(x, 0, 0), Vector3(1, 0, 0), m, 40)
	for an: float in [0.5, 2.2]:
		S.osa(k, S.pehmuste(Vector3(0.034, 0.006, 0.014), 0.002), c + Vector3(0.04, sin(an) * 0.084, -cos(an) * 0.084), teras(0.2), Vector3(rad_to_deg(an) + 90.0, 0, 0))
	var tarra := Vector3(0.62, 0.0, 0.0)
	for r in 4:  # tekstit lieriön etuyläpinnassa
		var an := 0.95 - 0.12 * r
		Kamat.merkinta(k, ["ILMANPUHDISTIN", "VAIHTO 10 000 KM", "TALVI  <|>  KESÄ", "TALBOT  Réf. 0104"][r], c + Vector3(-0.08, sin(an) * 0.0785, -cos(an) * 0.0785), 0.0065, Color(0.72, 0.72, 0.7), Vector3(-rad_to_deg(an), 180, 0))
	S.osa(k, S.pehmuste(Vector3(0.036, 0.0012, 0.05), 0.0004), c + Vector3(0.078, 0.0655, -0.0405), aine(Color(0.84, 0.83, 0.76), 0.6, 0.0, 0.5), Vector3(-32, 0, 0))
	# Kaasutin ja imusarja kannen takana, koppa niiden päällä.
	S.osa(k, S.pehmuste(Vector3(0.36, 0.05, 0.06), 0.015), Vector3(0.08, 0.63, -1.11), alu())
	S.osa(k, S.pehmuste(Vector3(0.1, 0.09, 0.09), 0.008), Vector3(0.15, 0.705, -1.1), aine(Color(0.6, 0.55, 0.42), 0.45, 0.5, 0.6))
	S.osa(k, B.cyl(0.02, 0.02, 0.03, 16), Vector3(0.215, 0.71, -1.1), aine(Color(0.62, 0.56, 0.4), 0.45, 0.5, 0.5), Vector3(0, 0, 90))
	# Vohvelikoppa: pyöreä pää kaasuttimen päällä, kapenee eteen ja kääntyy mutkaan.
	var ulko := PackedVector2Array()
	var kc := Vector2(0.152, -1.135)
	for i in 17:
		var an := PI * i / 16.0
		ulko.append(kc + Vector2(cos(an) * 0.079, sin(an) * 0.068))
	ulko.append_array(PackedVector2Array([Vector2(0.068, -1.2), Vector2(0.056, -1.26), Vector2(0.062, -1.31), Vector2(0.085, -1.333), Vector2(0.13, -1.33), Vector2(0.185, -1.29), Vector2(0.222, -1.225)]))
	S.osa(k, levy(ulko.duplicate(), 0.768, 0.822, 0.01), Vector3.ZERO, m)
	var ripa := Geometry2D.offset_polygon(ulko, -0.012)[0] as PackedVector2Array
	for suunta in 2:
		for i in 16:
			var a := Vector2(-0.05 + i * 0.0185, -1.42) if suunta == 0 else Vector2(-0.05, -1.36 + i * 0.0185)
			var b := Vector2(a.x, -1.0) if suunta == 0 else Vector2(0.3, a.y)
			for q: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), ripa):
				if q.size() < 2 or q[0].distance_to(q[1]) < 0.01:
					continue
				var v := (q[0] + q[1]) / 2.0
				var pit := q[0].distance_to(q[1])
				S.laatikko(k, Vector3(0.0028, 0.006, pit) if suunta == 0 else Vector3(pit, 0.006, 0.0028), Vector3(v.x, 0.8235, v.y), m)
	sorvi(k, [Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.016, 0.004), Vector2(0.013, 0.006), Vector2(0.0, 0.006)], Vector3(0.152, 0.822, -1.16), Vector3(0, 1, 0), m)
	Kamat.merkinta(k, "T", Vector3(0.152, 0.8285, -1.16), 0.014, Color(0.3, 0.3, 0.32), Vector3(-90, 180, 0))
	for an: float in [0.4, 1.3, 2.4]:
		pultti(k, Vector3(kc.x + cos(an) * 0.082, 0.79, kc.y + sin(an) * 0.071), Vector3(0, 1, 0), 0.005, 0.2)
	# Paksu mutkaletku kopan etupäästä oikealle ja takaisin putsariin.
	letku(k, [Vector3(0.095, 0.795, -1.31), Vector3(0.04, 0.795, -1.335), Vector3(-0.03, 0.8, -1.33), Vector3(-0.085, 0.812, -1.27), Vector3(-0.1, 0.83, -1.18), Vector3(-0.098, 0.842, -1.09), Vector3(-0.09, 0.828, -1.03)], 0.0365, m, 24)
	kiristin(k, Vector3(0.028, 0.796, -1.336), Vector3(-1, 0.02, 0.04), 0.0375)
	sorvi(k, [Vector2(0.0, 0.0), Vector2(0.041, 0.0), Vector2(0.041, 0.016), Vector2(0.0365, 0.02)], Vector3(-0.095, 0.846, -1.075), Vector3(0.05, -0.2, 1), m)
	# Putsarin imukurkku oikealta alas: kulmaputki ja haitariletku etupalkkia kohti.
	letku(k, [Vector3(-0.14, 0.815, -0.985), Vector3(-0.2, 0.812, -0.99), Vector3(-0.258, 0.79, -1.03), Vector3(-0.285, 0.76, -1.1), Vector3(-0.29, 0.73, -1.16)], 0.04, m, 24)
	kiristin(k, Vector3(-0.176, 0.8145, -0.986), Vector3(1, 0.05, 0.05), 0.0405)
	letku(k, [Vector3(-0.29, 0.732, -1.155), Vector3(-0.288, 0.69, -1.26), Vector3(-0.283, 0.62, -1.4), Vector3(-0.28, 0.54, -1.52), Vector3(-0.282, 0.46, -1.625)], 0.036, aine(Color(0.23, 0.23, 0.235), 0.5, 0.35, 0.6), 22, 0.0022)
	kiristin(k, Vector3(-0.2905, 0.724, -1.172), Vector3(0.05, -0.4, -1), 0.0385)
	# Huohotinputki venttiilikopasta kopan kylkeen.
	letku(k, [Vector3(0.03, 0.72, -1.2), Vector3(0.022, 0.76, -1.205), Vector3(0.035, 0.79, -1.21), Vector3(0.07, 0.795, -1.215)], 0.013, kumi(), 14)
	# Polttoainesuodatin (läpikuultava, punaiset päät) ja letkut hihnapäässä.
	var pf := Vector3(0.315, 0.735, -1.33)
	var pd := Vector3(0.25, 0.8, 0.45).normalized()
	sorvi(k, [Vector2(0.0, -0.028), Vector2(0.017, -0.028), Vector2(0.0185, -0.024), Vector2(0.0185, -0.017), Vector2(0.0, -0.017)], pf, pd, aine(Color(0.75, 0.1, 0.07), 0.35, 0.0, 0.3))
	sorvi(k, [Vector2(0.0, 0.017), Vector2(0.0185, 0.017), Vector2(0.0185, 0.024), Vector2(0.017, 0.028), Vector2(0.0, 0.028)], pf, pd, aine(Color(0.75, 0.1, 0.07), 0.35, 0.0, 0.3))
	sorvi(k, [Vector2(0.0, -0.018), Vector2(0.0165, -0.018), Vector2(0.0165, 0.018), Vector2(0.0, 0.018)], pf, pd, aine(Color(0.8, 0.72, 0.5), 0.2, 0.0, 0.2))
	letku(k, [pf + pd * 0.026, pf + pd * 0.06, Vector3(0.3, 0.79, -1.2), Vector3(0.25, 0.75, -1.12), Vector3(0.222, 0.715, -1.1)], 0.0055, kumi(), 10)
	letku(k, [pf - pd * 0.026, pf - pd * 0.055, Vector3(0.302, 0.655, -1.39), Vector3(0.275, 0.605, -1.41)], 0.0055, kumi(), 10)
	# Kaasuvaijeri kaasuttimelta tulipeltiin (ohut musta kuori).
	letku(k, [Vector3(0.2, 0.735, -1.13), Vector3(0.262, 0.75, -1.16), Vector3(0.295, 0.79, -1.09), Vector3(0.285, 0.84, -0.97), Vector3(0.27, 0.86, Z1)],
		0.0032, aine(Color(0.035, 0.035, 0.04), 0.4, 0.0, 0.2), 8)


## Jakaja lohkon edessä: alumiinirunko, alipainekello ja ruskea kansi, jossa neljä napaa ja keskinapa.
static func _jakaja(kone: Node3D) -> void:
	var j := Node3D.new()
	j.name = "Jakaja"
	j.transform = JAKAJA
	kone.add_child(j)
	var a := aine(Color(0.58, 0.58, 0.57), 0.42, 0.6, 0.45)
	S.osa(j, Kivi.sorvi([Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.021, 0.012), Vector2(0.0145, 0.016), Vector2(0.0145, 0.048), Vector2(0.03, 0.062), Vector2(0.0335, 0.066), Vector2(0.0335, 0.108), Vector2(0.0, 0.108)], 32), Vector3.ZERO, a)
	S.osa(j, S.pehmuste(Vector3(0.012, 0.004, 0.05), 0.0015), Vector3(0, 0.014, -0.03), teras(0.3))
	pultti(j, Vector3(0, 0.016, -0.044), Vector3(0, 1, 0), 0.006, 0.3)
	# Alipainekello ruudun oikealla.
	sorvi(j, [Vector2(0.0, 0.0), Vector2(0.02, 0.002), Vector2(0.027, 0.01), Vector2(0.027, 0.013), Vector2(0.02, 0.022), Vector2(0.006, 0.026), Vector2(0.004, 0.04), Vector2(0.0, 0.04)], Vector3(0.042, 0.082, 0), Vector3(1, 0.05, 0), aine(Color(0.66, 0.6, 0.4), 0.35, 0.6, 0.4))
	S.osa(j, S.pehmuste(Vector3(0.024, 0.004, 0.016), 0.0015), Vector3(0.036, 0.078, 0), teras(0.2))
	var ruskea := aine(Color(0.37, 0.215, 0.145), 0.32, 0.0, 0.3)
	S.osa(j, Kivi.sorvi([Vector2(0.0, KANSI_Y - 0.004), Vector2(0.0355, KANSI_Y - 0.004), Vector2(0.0365, KANSI_Y), Vector2(0.0365, KANSI_Y + 0.018), Vector2(0.034, KANSI_Y + 0.024), Vector2(0.028, KANSI_Y + 0.027), Vector2(0.0, KANSI_Y + 0.0285)], 36), Vector3.ZERO, ruskea)
	for k in 5:
		var q := Vector3(0, 0, 0) if k == 4 else (JAKAJA.affine_inverse() * napa(k)).origin * Vector3(1, 0, 1)
		S.osa(j, Kivi.sorvi([Vector2(0.0, KANSI_Y + 0.02), Vector2(0.0092, KANSI_Y + 0.02), Vector2(0.0082, KANSI_Y + 0.034), Vector2(0.0082, KANSI_Y + 0.047), Vector2(0.0058, KANSI_Y + 0.047), Vector2(0.0054, KANSI_Y + 0.036), Vector2(0.0, KANSI_Y + 0.036)], 18), q, ruskea)
	for s: float in [-1.0, 1.0]:  # jousisalvat
		S.osa(j, S.pehmuste(Vector3(0.003, 0.05, 0.012), 0.001), Vector3(s * 0.0375, 0.098, 0.006), teras(0.1))
	# Ykkönen valkoisella ja pyörimissuunta: nuoli kannen reunassa.
	var kansi := KANSI_Y + 0.0272
	Kamat.merkinta(j, "1", Vector3(-0.0272, kansi, -0.001), 0.013, Color(1, 1, 0.95), Vector3(-90, 0, 0), "kasin")
	var nuoli := aine(Color(0.95, 0.94, 0.88), 0.6, 0.0, 0.15)
	for i in 9:
		var an := deg_to_rad(-28.0 + 7.0 * i)
		S.laatikko(j, Vector3(0.0042, 0.0008, 0.0024), Vector3(sin(an) * 0.0315, KANSI_Y + 0.0245, -cos(an) * 0.0315), nuoli, Vector3(0, -rad_to_deg(an), 0))
	for s: float in [-1.0, 1.0]:
		var an := deg_to_rad(33.0)
		S.laatikko(j, Vector3(0.0075, 0.0008, 0.0022), Vector3(sin(an) * (0.0315 + s * 0.0024), KANSI_Y + 0.0247, -cos(an) * (0.0315 + s * 0.0024)), nuoli, Vector3(0, -rad_to_deg(an) + s * 42.0, 0))
	# Puolan paksu johto keskinapaan.
	var alku := JAKAJA * Vector3(0, KANSI_Y + 0.047, 0)
	var d := JAKAJA.basis.y
	var puola := Vector3(-0.575, 0.79, -1.0)
	letku(kone, [alku, alku + d * 0.028, alku + d * 0.045 + Vector3(-0.03, 0.0, 0.0), Vector3(0.03, 0.668, -1.55), Vector3(-0.1, 0.725, -1.485), Vector3(-0.25, 0.8, -1.4), Vector3(-0.42, 0.815, -1.24), Vector3(-0.53, 0.835, -1.08), Vector3(-0.57, 0.835, -1.01), puola], 0.0036, aine(Color(0.06, 0.05, 0.05), 0.45, 0.0, 0.25), 9)


## Hihnapyörä moottorin hihnapäässä: ura, navan ruuvit. Palauttaa pyörivän solmun.
static func _pyora(kone: Node3D, py: Array, syv: float, pultteja: int) -> Node3D:
	var n := Node3D.new()
	n.set_meta("liikkuu", true)
	n.position = Vector3(HIHNA_X, (py[0] as Vector2).y, (py[0] as Vector2).x)
	kone.add_child(n)
	_pyoraosat(n, py[1], syv, pultteja)
	S.osa(kone, B.cyl(0.022, 0.028, 0.07, 18), n.position + Vector3(-0.045, 0, 0), alu(), Vector3(0, 0, -90))
	return n


static func _pyoraosat(n: Node3D, r: float, syv: float, pultteja: int) -> void:
	var m := aine(Color(0.13, 0.13, 0.135), 0.45, 0.5, 0.5, 0.3)
	S.osa(n, Kivi.sorvi([Vector2(0.0, -0.009), Vector2(r + 0.004, -0.009), Vector2(r + 0.004, -0.007), Vector2(r - 0.006, -0.0025), Vector2(r - 0.006, 0.0025), Vector2(r + 0.004, 0.007), Vector2(r + 0.004, 0.009),
		Vector2(r * 0.82, 0.009), Vector2(r * 0.74, 0.009 - syv * 0.35), Vector2(0.0, 0.009 - syv * 0.35)], 40), Vector3.ZERO, m, Vector3(0, 0, -90))
	S.osa(n, B.cyl(r * 0.24, r * 0.26, 0.012, 20), Vector3(0.008, 0, 0), teras(0.3), Vector3(0, 0, -90))
	pultti(n, Vector3(0.0125, 0, 0), Vector3(1, 0, 0), r * 0.13, 0.4)
	for k in pultteja:
		var a := k * TAU / pultteja
		S.osa(n, B.cyl(r * 0.12, r * 0.12, 0.002, 14), Vector3(0.009 - syv * 0.35 + 0.0006, cos(a) * r * 0.5, sin(a) * r * 0.5), aine(Color(0.02, 0.02, 0.02), 0.8), Vector3(0, 0, 90))


## Laturi nivelensä ympärillä kääntyvänä: alumiinikuoret, tuuletusaukot, siivikko ja kiristyskorva. Meta "pyora" = hihnapyörä, "pultti" =
## kiristyspultin paikka laturin kehyksessä.
static func _laturi(kone: Node3D) -> Node3D:
	var l := Node3D.new()
	l.name = "Laturi"
	l.set_meta("liikkuu", true)
	l.position = LATURI_NIVEL
	kone.add_child(l)
	var a := aine(Color(0.68, 0.67, 0.64), 0.45, 0.6, 0.5)
	var x0 := 0.2
	var c := LATURI_C + Vector3(x0, 0, 0)
	sorvi(l, [Vector2(0.0, 0.0), Vector2(0.046, 0.0), Vector2(0.056, 0.008), Vector2(0.06, 0.02), Vector2(0.06, 0.045), Vector2(0.0, 0.045)], c, Vector3(1, 0, 0), a, 36)
	sorvi(l, [Vector2(0.0, 0.045), Vector2(0.0575, 0.045), Vector2(0.0575, 0.063), Vector2(0.0, 0.063)], c, Vector3(1, 0, 0), teras(0.45), 36)
	sorvi(l, [Vector2(0.0, 0.063), Vector2(0.06, 0.063), Vector2(0.06, 0.092), Vector2(0.05, 0.108), Vector2(0.024, 0.116), Vector2(0.0, 0.116)], c, Vector3(1, 0, 0), a, 36)
	var rako := aine(Color(0.02, 0.018, 0.016), 0.9)
	for k in 14:
		var an := k * TAU / 14.0
		for x: float in [0.03, 0.079]:
			S.laatikko(l, Vector3(0.02, 0.0016, 0.013), c + Vector3(x, cos(an) * 0.0597, sin(an) * 0.0597), rako, Vector3(rad_to_deg(an), 0, 0))
	# Siivikko kuoren ja pyörän välissä.
	var p := Node3D.new()
	p.set_meta("liikkuu", true)
	p.position = Vector3(HIHNA_X, LATURI_C.y, LATURI_C.z)
	l.add_child(p)
	_pyoraosat(p, LATURI_R, 0.012, 0)
	S.osa(p, B.cyl(0.03, 0.03, 0.002, 28), Vector3(-0.013, 0, 0), teras(0.25), Vector3(0, 0, 90))
	for k in 12:
		var an := k * TAU / 12.0
		S.laatikko(p, Vector3(0.012, 0.03, 0.0016), Vector3(-0.018, cos(an) * 0.038, sin(an) * 0.038), teras(0.25), Vector3(rad_to_deg(an), 0, 24))
	l.set_meta("pyora", p)
	S.osa(l, B.cyl(0.009, 0.009, 0.05, 14), c + Vector3(0.13, 0, 0), teras(0.2), Vector3(0, 0, 90))
	# Nivelkorva alas ja kiristyskorva ylös.
	S.osa(l, S.pehmuste(Vector3(0.03, 0.075, 0.024), 0.006), Vector3(x0 + 0.054, 0.026, -0.018), a, Vector3(-33, 0, 0))
	S.osa(l, B.cyl(0.013, 0.013, 0.05, 18), Vector3(x0 + 0.054, 0, 0), a, Vector3(0, 0, 90))
	pultti(l, Vector3(x0 + 0.08, 0, 0), Vector3(1, 0, 0), 0.007, 0.4)
	S.osa(l, S.pehmuste(Vector3(0.014, 0.034, 0.024), 0.004), c + Vector3(0.09, 0.068, 0.012), a)
	# Kiinnike lohkoon ja kaareva säätörauta, jonka uraa pitkin kiristyspultti liukuu.
	S.osa(kone, S.pehmuste(Vector3(0.026, 0.04, 0.09), 0.006), LATURI_NIVEL + Vector3(x0 + 0.016, 0.004, 0.04), alu())
	S.osa(kone, S.pehmuste(Vector3(0.034, 0.03, 0.055), 0.005), Vector3(RAUTA_TUKI.x, RAUTA_TUKI.y - 0.002, RAUTA_TUKI.z + 0.0385), alu())  # valukorva, jota vasten kanki vääntää
	var pp := c + Vector3(0.104, 0.075, 0.012)
	l.set_meta("pultti", pp)
	var rauta := teras(0.3)
	var ka := LATURI_NIVEL + Vector3(pp.x + 0.0, 0, 0)
	var sade := Vector2(pp.y, pp.z).length()
	var alku := atan2(pp.z, pp.y)
	for i in 12:  # kaari nivelen ympäri: pultti pysyy uralla koko säädön ajan
		var an := alku - 0.16 + i * 0.075
		for s: float in [-1.0, 1.0]:
			S.laatikko(kone, Vector3(0.004, 0.0055, 0.0122), ka + Vector3(0, cos(an) * (sade + s * 0.0088), sin(an) * (sade + s * 0.0088)), rauta, Vector3(rad_to_deg(an), 0, 0))
	var lop := alku - 0.16 + 12 * 0.075
	S.osa(kone, S.pehmuste(Vector3(0.0042, 0.026, 0.02), 0.0015), ka + Vector3(0, cos(lop) * sade, sin(lop) * sade), rauta, Vector3(rad_to_deg(lop), 0, 0))
	pultti(kone, ka + Vector3(0.002, cos(lop) * sade, sin(lop) * sade), Vector3(1, 0, 0), 0.006, 0.4)
	var mu := Node3D.new()
	mu.name = "Kiristyspultti"
	mu.set_meta("liikkuu", true)
	mu.position = pp + Vector3(0.003, 0, 0)
	l.add_child(mu)
	pultti(mu, Vector3.ZERO, Vector3(1, 0, 0), 0.0085, 0.15)
	l.set_meta("mutteri", mu)
	# Virtajohdot takana.
	S.osa(l, S.pehmuste(Vector3(0.012, 0.026, 0.03), 0.004), c + Vector3(-0.004, 0.012, 0.0), muovi())
	return l


## Kiilahihna pyörien ympäri. ympyrat: [[Vector2(z, y), säde], ...] vastapäivään (z, y) -tasossa. loysyys 0..1 = välit riippuvat.
static func hihnaverkko(am: ArrayMesh, ympyrat: Array, loysyys: float, vaihe := 0.0, lepatus := 0.0) -> void:
	var n := ympyrat.size()
	var pts := PackedVector2Array()
	var nor := PackedVector2Array()
	var norm := []
	for i in n:
		var a: Array = ympyrat[i]
		var b: Array = ympyrat[(i + 1) % n]
		var d: Vector2 = b[0] - a[0]
		var l := d.length()
		d /= l
		var s := (float(a[1]) - float(b[1])) / l
		norm.append(d * s + Vector2(d.y, -d.x) * sqrt(1.0 - s * s))
	for i in n:
		var a: Array = ympyrat[i]
		var b: Array = ympyrat[(i + 1) % n]
		var n0: Vector2 = norm[(i + n - 1) % n]
		var n1: Vector2 = norm[i]
		var an0 := n0.angle()
		var kaari := wrapf(n1.angle() - an0, 0.0, TAU)
		var kpl := maxi(3, ceili(kaari / 0.22))
		for k in kpl + 1:
			var v := Vector2.from_angle(an0 + kaari * k / kpl)
			pts.append((a[0] as Vector2) + v * float(a[1]))
			nor.append(v)
		var p0: Vector2 = (a[0] as Vector2) + n1 * float(a[1])
		var p1: Vector2 = (b[0] as Vector2) + n1 * float(b[1])
		var vali := p0.distance_to(p1)
		for k in range(1, 9):
			var u := k / 9.0
			var alas := Vector2(0, -1) * loysyys * vali * 0.13 * sin(PI * u) * (0.35 + 0.65 * absf(n1.y))
			pts.append(p0.lerp(p1, u) + alas + n1 * lepatus * sin(PI * u) * sin(vaihe * 1.7 + i * 2.1))
			nor.append(n1)
	# Kiilan poikkileikkaus: ulkopinta leveämpi kuin uran pohjaan painuva sisäpinta.
	var m := pts.size()
	var prof := [Vector2(-0.0052, 0.0035), Vector2(0.0052, 0.0035), Vector2(0.0034, -0.0045), Vector2(-0.0034, -0.0045)]
	var pn := [Vector2(0, 1), Vector2(0.97, -0.22), Vector2(0, -1), Vector2(-0.97, -0.22)]
	var v3 := PackedVector3Array()
	var n3 := PackedVector3Array()
	var ix := PackedInt32Array()
	for s in 4:
		var p0: Vector2 = prof[s]
		var p1: Vector2 = prof[(s + 1) % 4]
		for i in m:
			for q: Vector2 in [p0, p1]:
				var o := pts[i] + nor[i] * q.y
				v3.append(Vector3(HIHNA_X + q.x, o.y, o.x))
				n3.append(Vector3(pn[s].x, nor[i].y * pn[s].y, nor[i].x * pn[s].y))
		var alku := s * m * 2
		for i in m:
			var j := (i + 1) % m
			var a0 := alku + i * 2
			var b0 := alku + j * 2
			ix.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v3
	ar[Mesh.ARRAY_NORMAL] = n3
	ar[Mesh.ARRAY_INDEX] = ix
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)


# --- Akku ja kengät ----------------------------------------------------------------------------------------------------

## Akku, origo pohjan keskellä. laji: "vanha" (hapettunut), "ostettu" (uusi, hintalappu), "loytynyt" (raaputettu tarra). Kahva on metassa "kahva":
## poikittaistangon keskikohta, akseli +X.
static func akku(laji: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Akku_" + laji
	var k := AKKU_KOKO
	var likaa: float = {"vanha": 0.9, "ostettu": 0.0, "loytynyt": 0.35}[laji]
	var kuori := aine({"vanha": Color(0.05, 0.05, 0.052), "ostettu": Color(0.9, 0.9, 0.88), "loytynyt": Color(0.045, 0.05, 0.06)}[laji], 0.42, 0.0, likaa)
	var kansi := aine({"vanha": Color(0.06, 0.06, 0.062), "ostettu": Color(0.07, 0.12, 0.35), "loytynyt": Color(0.05, 0.05, 0.055)}[laji], 0.4, 0.0, likaa)
	S.osa(n, S.pehmuste(Vector3(k.x, k.y - 0.03, k.z), 0.006), Vector3(0, (k.y - 0.03) / 2.0, 0), kuori)
	S.osa(n, S.pehmuste(Vector3(k.x + 0.004, 0.03, k.z + 0.004), 0.004), Vector3(0, k.y - 0.02, 0), kansi)
	S.laatikko(n, Vector3(k.x + 0.008, 0.01, k.z - 0.02), Vector3(0, 0.008, 0), kuori)
	for s: float in [-1.0, 1.0]:  # pystyrivat päädyissä
		for i in 5:
			S.laatikko(n, Vector3(0.003, k.y - 0.06, 0.004), Vector3(s * (k.x / 2.0 + 0.001), k.y / 2.0 - 0.01, -0.06 + 0.03 * i), kuori)
	var tulppa_c: Color = {"vanha": Color(0.75, 0.33, 0.06), "ostettu": Color(0.85, 0.84, 0.8), "loytynyt": Color(0.7, 0.08, 0.06)}[laji]
	for i in 6:
		sorvi(n, [Vector2(0.0, 0.0), Vector2(0.0105, 0.0), Vector2(0.0105, 0.004), Vector2(0.009, 0.0055), Vector2(0.0, 0.0055)], Vector3(-0.0925 + 0.037 * i, k.y - 0.005, -0.05), Vector3(0, 1, 0), aine(tulppa_c, 0.45, 0.0, likaa * 0.7), 18)
		S.laatikko(n, Vector3(0.013, 0.0012, 0.0024), Vector3(-0.0925 + 0.037 * i, k.y + 0.001, -0.05), aine(tulppa_c.darkened(0.5), 0.6), Vector3(0, 24 * i, 0))
	# Navat: lyijykartiot, merkit kannessa.
	for s: float in [-1.0, 1.0]:
		sorvi(n, [Vector2(0.0, -0.006), Vector2(0.014, -0.006), Vector2(0.014, -0.003), Vector2(0.0095, -0.002), Vector2(0.0085, 0.016), Vector2(0.0075, 0.0175), Vector2(0.0, 0.0175)], Vector3(s * NAPA_X, k.y, NAPA_Z), Vector3(0, 1, 0),
			aine(Color(0.5, 0.51, 0.54), 0.5, 0.6, 0.5 * likaa), 20)
		Kamat.merkinta(n, "+" if s > 0.0 else "–", Vector3(s * NAPA_X - s * 0.03, k.y - 0.0042, NAPA_Z), 0.02, Color(0.9, 0.12, 0.08) if s > 0.0 else Color(0.92, 0.92, 0.9), Vector3(-90, 180, 0))
	# Kantokahva: punos vanhassa, muovikahva muissa. Kiinnikkeet päädyissä.
	var kahva := Node3D.new()
	kahva.name = "Kahva"
	kahva.position = Vector3(0, k.y + 0.052, 0.002)
	kahva.set_meta("liikkuu", true)
	n.add_child(kahva)
	var km := aine(Color(0.62, 0.54, 0.38) if laji == "vanha" else Color(0.06, 0.06, 0.065), 0.8 if laji == "vanha" else 0.45, 0.0, likaa * 0.6)
	S.osa(kahva, B.cyl(0.0085, 0.0085, 0.13, 16), Vector3.ZERO, km, Vector3(0, 0, 90))
	for s: float in [-1.0, 1.0]:
		letku(kahva, [Vector3(s * 0.062, 0, 0), Vector3(s * 0.09, -0.004, 0), Vector3(s * 0.112, -0.022, 0), Vector3(s * 0.122, -0.055, 0), Vector3(s * 0.1235, -0.078, 0)], 0.0055 if laji == "vanha" else 0.0065, km, 10)
		S.osa(n, S.pehmuste(Vector3(0.008, 0.022, 0.026), 0.002), Vector3(s * (k.x / 2.0 + 0.004), k.y - 0.03, 0.002), kuori)
	n.set_meta("kahva", kahva.position)
	# Tarrat etukyljessä (-Z pelaajaan päin) ja kannessa.
	var etu := Vector3(0, k.y / 2.0 - 0.012, -k.z / 2.0 - 0.0006)
	match laji:
		"vanha":
			S.laatikko(n, Vector3(0.17, 0.07, 0.0012), etu, aine(Color(0.62, 0.55, 0.36), 0.75, 0.0, 0.9))
			Kamat.merkinta(n, "12 V  44 Ah", etu + Vector3(0, 0.01, -0.0012), 0.018, Color(0.2, 0.15, 0.1), Vector3(0, 180, 0))
			Kamat.merkinta(n, "ASENNETTU 11 / 86", etu + Vector3(0, -0.018, -0.0012), 0.009, Color(0.25, 0.2, 0.15), Vector3(0, 180, 0), "kasin")
		"ostettu":
			S.laatikko(n, Vector3(0.2, 0.085, 0.0012), etu, aine(Color(0.08, 0.16, 0.5), 0.35, 0.0, 0.0))
			S.laatikko(n, Vector3(0.2, 0.016, 0.0014), etu + Vector3(0, -0.028, -0.0002), aine(Color(0.95, 0.78, 0.08), 0.4, 0.0, 0.0))
			Kamat.merkinta(n, "POHJOLA", etu + Vector3(0, 0.013, -0.0014), 0.028, Color(0.98, 0.98, 0.95), Vector3(0, 180, 0))
			Kamat.merkinta(n, "12 V   45 Ah   TALVISTARTTI", etu + Vector3(0, -0.028, -0.0016), 0.0085, Color(0.05, 0.08, 0.25), Vector3(0, 180, 0))
			S.laatikko(n, Vector3(0.05, 0.0012, 0.03), Vector3(0.02, k.y - 0.0045, 0.05), aine(Color(0.98, 0.9, 0.2), 0.6, 0.0, 0.0), Vector3(0, 8, 0))
			Kamat.merkinta(n, "45,–", Vector3(0.02, k.y - 0.0034, 0.05), 0.017, Color(0.75, 0.06, 0.05), Vector3(-90, 188, 0))
		"loytynyt":
			S.laatikko(n, Vector3(0.16, 0.06, 0.0012), etu, aine(Color(0.88, 0.85, 0.75), 0.7, 0.0, 0.45))
			Kamat.merkinta(n, "SAHAN TYÖMAA", etu + Vector3(0, 0.006, -0.0014), 0.0145, Color(0.1, 0.1, 0.12), Vector3(0, 180, 0))
			Kamat.merkinta(n, "EI SAA VIEDÄ", etu + Vector3(0, -0.015, -0.0014), 0.009, Color(0.6, 0.08, 0.06), Vector3(0, 180, 0))
			for i in 9:  # raaputusjäljet: tarra on yritetty irrottaa
				S.laatikko(n, Vector3(0.05 + 0.02 * (i % 3), 0.0024, 0.0018), etu + Vector3(-0.045 + 0.011 * i, -0.02 + 0.0055 * i, -0.0009), kuori, Vector3(0, 0, 24.0 + 9.0 * (i % 4)))
	Kamat.tiivista(n)
	return n


## Akkukenkä: rengas navan ympärillä, kiristyspultti (mutteri ylöspäin) ja kaapeli koriin tai käynnistysmoottorille.
class Kenka extends Node3D:
	const M := preload("res://scripts/horizon_moottori.gd")
	var napa := "plus"
	var likaa: Node3D  # hapettuma
	var mutteri: Node3D
	var kiinni := 1.0  # 1 = kireällä, 0 = auki
	var irti := 0.0  # 0 = navassa, 1 = sivussa
	var _kaapeli := MeshInstance3D.new()
	var _am := ArrayMesh.new()
	var _kohta := Transform3D()

	func alusta(n: String) -> void:
		napa = n
		name = "Kenka_" + n
		var lyijy := M.aine(Color(0.5, 0.5, 0.5), 0.5, 0.6, 0.3)
		S.osa(self, Kivi.sorvi([Vector2(0.0098, 0.002), Vector2(0.0165, 0.002), Vector2(0.017, 0.004), Vector2(0.017, 0.0125), Vector2(0.0160, 0.014), Vector2(0.0092, 0.014), Vector2(0.0098, 0.002)], 26), Vector3.ZERO, lyijy)
		# Korvat pultille navan takana (+Z), häntä kaapelille sivulla.
		for s: float in [-1.0, 1.0]:
			S.osa(self, S.pehmuste(Vector3(0.0055, 0.011, 0.02), 0.0015), Vector3(s * 0.0052, 0.008, 0.023), lyijy)
		var su := sivu()
		S.osa(self, S.pehmuste(Vector3(0.026, 0.01, 0.016), 0.003), su * 0.026 + Vector3(0, 0.008, 0), lyijy)
		# Kiristyspultti pystyssä hännän päällä: mutteri ylös, avain mahtuu.
		mutteri = Node3D.new()
		mutteri.position = MUTTERI_Y + Vector3(0, 0, 0.024)
		mutteri.set_meta("liikkuu", true)
		add_child(mutteri)
		S.osa(mutteri, B.cyl(0.0072, 0.0072, 0.0062, 6), Vector3(0, 0.0031, 0), M.teras(0.15))
		S.osa(mutteri, B.cyl(0.0032, 0.0032, 0.014, 12), Vector3(0, 0.004, 0), M.teras(0.15))
		S.osa(self, B.cyl(0.0088, 0.0088, 0.0016, 18), mutteri.position + Vector3(0, -0.0008, 0), M.teras(0.2))
		likaa = Node3D.new()
		likaa.set_meta("liikkuu", true)
		add_child(likaa)
		var vih := M.aine(Color(0.55, 0.76, 0.68) if n == "plus" else Color(0.86, 0.88, 0.84), 0.95, 0.0, 0.1)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 if n == "plus" else 19
		for i in 46:  # sinivihreää ja valkoista karstaa renkaan ja navan ympärillä
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.008, 0.021)
			var y := rng.randf_range(0.001, 0.017)
			var ko := rng.randf_range(0.0018, 0.005)
			S.osa(likaa, B.sphere(1.0, 6), Vector3(cos(a) * r, y, sin(a) * r + (0.01 if i % 4 == 0 else 0.0)), vih).scale = Vector3(ko * 1.3, ko * 0.8, ko)
		Kamat.tiivista(self)
		_kaapeli.mesh = _am
		_kaapeli.set_meta("liikkuu", true)
		_kaapeli.top_level = false
		_kaapeli.material_override = M.aine(Color(0.62, 0.06, 0.05) if n == "plus" else Color(0.05, 0.05, 0.052), 0.55, 0.0, 0.45)
		get_parent().add_child(_kaapeli)

	## Hännän suunta: plus moottoriin päin, miinus lokasuojaan.
	func sivu() -> Vector3:
		return Vector3(1, 0, 0) if napa == "plus" else Vector3(-1, 0, 0)

	## Kenkä paikalleen tai sivuun (u 0..1): nousee navasta ja kääntyy syrjään kaapelinsa varaan.
	func asento(kohta: Transform3D, u: float, kiri: float) -> void:
		_kohta = kohta
		irti = u
		kiinni = kiri
		var nosto := smoothstep(0.0, 0.45, u)
		var sivuun := smoothstep(0.35, 1.0, u)
		var s := sivu()
		var pois := s * (0.062 if napa == "plus" else 0.022) + Vector3(0, 0.024, 0.078 if napa == "plus" else 0.07)
		transform = Transform3D(kohta.basis * Basis(Vector3.BACK, -s.x * 0.5 * sivuun) * Basis(Vector3.RIGHT, 0.35 * sivuun), kohta.origin + Vector3(0, 0.03 * nosto, 0) + pois * sivuun)
		mutteri.position.y = MUTTERI_Y.y + 0.004 * (1.0 - kiri)
		_piirra()

	func puhdista(v: float) -> void:
		likaa.visible = v < 0.98
		likaa.scale = Vector3.ONE * lerpf(1.0, 0.55, v)

	func _piirra() -> void:
		var s := sivu()
		var a := transform * (s * 0.036 + Vector3(0, 0.008, 0))
		var d := (transform.basis * s).normalized()
		var loppu := Vector3(-0.225, 0.52, -1.43) if napa == "plus" else Vector3(-0.583, 0.672, -1.45)
		var pts: Array
		if napa == "plus":
			pts = [a, a + d * 0.028 + Vector3(0, 0.002, 0), Vector3(-0.296, minf(a.y - 0.03, 0.745), -1.53), Vector3(-0.25, 0.635, -1.47), loppu]
		else:
			pts = [a - d * 0.006, a + d * 0.006, Vector3(-0.588, maxf(a.y - 0.035, 0.7), a.z + 0.05), loppu]
		Kamat.johtoverkko(_am, M.kayra(pts, 0.007), 0.0062, 12)


const MUTTERI_Y := Vector3(0, 0.0145, 0)


# --- Tulpanjohdot ------------------------------------------------------------------------------------------------------

## Punainen tulpanjohto jakajan navasta k: kiinteä pää kannessa, toisessa päässä kumihattu (origo tulpan päässä, +Z = johdon puoli).
class Johto extends Node3D:
	const M := preload("res://scripts/horizon_moottori.gd")
	const R := 0.0036
	var k := 0
	var sylinteri := -1  # tulppa, johon hattu on kiinni (-1 = irti)
	var hattu_n: Node3D
	var korostus := 0.0
	var _am := ArrayMesh.new()
	var _mi := MeshInstance3D.new()
	var _mat: StandardMaterial3D
	var _k1 := Vector3.ZERO  # käyrän ohjauspisteet jousella
	var _k2 := Vector3.ZERO
	var _v1 := Vector3.ZERO
	var _v2 := Vector3.ZERO
	var _piirretty := Transform3D()

	func alusta(napa_k: int) -> void:
		k = napa_k
		name = "Tulpanjohto%d" % k
		set_meta("liikkuu", true)
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.66, 0.07, 0.06)
		_mat.roughness = 0.42
		_mat.emission = Color(1.0, 0.3, 0.12)
		_mi.mesh = _am
		_mi.set_meta("liikkuu", true)
		_mi.material_override = _mat
		add_child(_mi)
		var kumi := M.aine(Color(0.045, 0.045, 0.05), 0.5, 0.0, 0.3)
		var n := M.napa(k)
		var suoja := S.osa(self, Kivi.sorvi([Vector2(0.0, -0.014), Vector2(0.0098, -0.014), Vector2(0.0102, -0.01), Vector2(0.0095, 0.004), Vector2(0.0062, 0.012), Vector2(0.0052, 0.02), Vector2(0.0, 0.02)], 18), n.origin, kumi)
		suoja.basis = M._akselille(n.basis.z)
		hattu_n = Node3D.new()
		hattu_n.set_meta("liikkuu", true)
		add_child(hattu_n)
		var h := S.osa(hattu_n, Kivi.sorvi([Vector2(0.0072, 0.002), Vector2(0.0072, -0.012), Vector2(0.0098, -0.014), Vector2(0.0106, -0.011), Vector2(0.0098, -0.007), Vector2(0.0094, 0.012), Vector2(0.0101, 0.0135), Vector2(0.0094, 0.015), Vector2(0.0091, 0.026),
			Vector2(0.0074, 0.034), Vector2(0.0056, 0.046), Vector2(0.0, 0.047)], 22), Vector3.ZERO, kumi)
		h.rotation_degrees = Vector3(90, 0, 0)
		S.osa(hattu_n, B.cyl(0.0072, 0.0072, 0.001, 18), Vector3(0, 0, -0.006), M.aine(Color(0.008, 0.008, 0.008), 0.9), Vector3(90, 0, 0))

	func hattu(t: Transform3D) -> void:
		hattu_n.transform = Transform3D(t.basis.orthonormalized(), t.origin)

	func _ohjaus() -> Array:
		var n := M.napa(k)
		var a := n.origin + n.basis.z * 0.018
		var b := hattu_n.transform * Vector3(0, 0, 0.044)
		var l := a.distance_to(b)
		var h := clampf(0.34 - l, 0.07, 0.2) * 0.75 + 0.03
		# Johdot viuhkana vierekkäin eikä päällekkäin: kaaret taipuvat navan puolelle ja vähän alas.
		var vie := Vector3([0.03, -0.012, -0.04, 0.012][k], -0.02, 0.0) if sylinteri > 0 else Vector3.ZERO
		return [a, a + n.basis.z * h + vie, b + hattu_n.transform.basis.z * h + vie, b]

	func heti() -> void:
		var o := _ohjaus()
		_k1 = o[1]
		_k2 = o[2]
		_v1 = Vector3.ZERO
		_v2 = Vector3.ZERO
		_piirra(o)

	func askel(delta: float) -> void:
		var o := _ohjaus()
		var dt := minf(delta, 0.05) / 2.0
		for i in 2:
			_v1 += ((o[1] - _k1) * 210.0 - _v1 * 15.0) * dt
			_v2 += ((o[2] - _k2) * 260.0 - _v2 * 17.0) * dt
			_k1 += _v1 * dt
			_k2 += _v2 * dt
		_mat.emission_enabled = korostus > 0.01
		_mat.emission_energy_multiplier = korostus * 0.55
		if _v1.length() + _v2.length() > 0.002 or not _piirretty.is_equal_approx(hattu_n.transform):
			_piirra(o)

	## Alkaa ja loppuu aina hattujen suunnassa, viive näkyy keskellä.
	func _piirra(o: Array) -> void:
		_piirretty = hattu_n.transform
		var pts := PackedVector3Array()
		for i in 29:
			pts.append((o[0] as Vector3).bezier_interpolate(o[1].lerp(_k1, 0.6), o[2].lerp(_k2, 0.6), o[3], i / 28.0))
		Kamat.johtoverkko(_am, pts, R, 10)

	func pisteet() -> PackedVector3Array:
		var o := _ohjaus()
		var pts := PackedVector3Array()
		for i in 29:
			pts.append((o[0] as Vector3).bezier_interpolate(o[1], o[2], o[3], i / 28.0))
		return pts


# --- Työkalut ----------------------------------------------------------------------------------------------------------

## Työkalu, varsi -Y:hyn kärjestä (origo = kärki): "raikka" (hylsy, jatkovarsi ja räikkä), "avain" (10 mm lenkkiavain, lenkin akseli +Z),
## "harja" (teräsharja, harjakset +Z), "rauta" (vääntökanki, kärki origossa) ja "lamppu" (hallilamppu, origo otteen kohdalla).
static func tyokalu(laji: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Tyokalu_" + laji
	match laji:
		"avain":
			var m := Kamat.aine(Color(0.74, 0.75, 0.77), 0.24, 0.9)
			S.osa(n, Kivi.sorvi([Vector2(0.0074, -0.0035), Vector2(0.0118, -0.0035), Vector2(0.0126, -0.002), Vector2(0.0126, 0.002), Vector2(0.0118, 0.0035), Vector2(0.0074, 0.0035), Vector2(0.0074, -0.0035)], 28), Vector3.ZERO, m, Vector3(90, 0, 0))
			S.osa(n, S.pehmuste(Vector3(0.0105, 0.128, 0.0046), 0.0018), Vector3(0, -0.075, 0.004), m, Vector3(3.5, 0, 0))
			S.laatikko(n, Vector3(0.0055, 0.09, 0.0006), Vector3(0, -0.075, 0.0066), Kamat.aine(Color(0.5, 0.51, 0.53), 0.4, 0.8), Vector3(3.5, 0, 0))
			for s: float in [-1.0, 1.0]:  # kiintopää käden puolella
				S.osa(n, S.pehmuste(Vector3(0.0065, 0.02, 0.0055), 0.002), Vector3(s * 0.0078, -0.152, 0.008), m, Vector3(0, 0, s * -9.0))
			S.osa(n, S.pehmuste(Vector3(0.022, 0.014, 0.0055), 0.0022), Vector3(0, -0.14, 0.0078), m)
			Kamat.merkinta(n, "10", Vector3(0, -0.075, 0.0072), 0.005, Color(0.2, 0.2, 0.22), Vector3(0, 0, 90))
		"raikka":  # hylsy suulla origossa, jatkovarsi +Z, räikän varsi -Y
			var m := Kamat.aine(Color(0.76, 0.77, 0.79), 0.2, 0.92)
			var tumma := Kamat.aine(Color(0.33, 0.34, 0.36), 0.35, 0.8)
			sorvi(n, [Vector2(0.0082, 0.0), Vector2(0.0108, 0.0), Vector2(0.0112, 0.0015), Vector2(0.0112, 0.017), Vector2(0.0088, 0.021), Vector2(0.0088, 0.029), Vector2(0.0, 0.029)], Vector3.ZERO, Vector3(0, 0, 1), m, 28)
			sorvi(n, [Vector2(0.0, 0.002), Vector2(0.0082, 0.002), Vector2(0.0082, 0.0)], Vector3.ZERO, Vector3(0, 0, 1), tumma, 28)
			sorvi(n, [Vector2(0.0, 0.028), Vector2(0.0052, 0.028), Vector2(0.0052, 0.078), Vector2(0.0072, 0.08), Vector2(0.0072, 0.087), Vector2(0.0, 0.087)], Vector3.ZERO, Vector3(0, 0, 1), m, 20)
			sorvi(n, [Vector2(0.0, 0.086), Vector2(0.0155, 0.086), Vector2(0.0168, 0.0875), Vector2(0.0168, 0.1035), Vector2(0.0155, 0.105), Vector2(0.0, 0.105)], Vector3.ZERO, Vector3(0, 0, 1), m, 36)
			sorvi(n, [Vector2(0.0, 0.105), Vector2(0.0105, 0.105), Vector2(0.01, 0.107), Vector2(0.0, 0.107)], Vector3.ZERO, Vector3(0, 0, 1), tumma, 24)
			S.osa(n, S.pehmuste(Vector3(0.005, 0.016, 0.004), 0.0015), Vector3(0.004, 0.004, 0.1085), m, Vector3(0, 0, 28))  # suunnanvaihdin
			var ra := Vector3(0, 0, 0.0955)
			sorvi(n, [Vector2(0.0, 0.012), Vector2(0.0085, 0.013), Vector2(0.0068, 0.026), Vector2(0.0064, 0.055), Vector2(0.0082, 0.06), Vector2(0.0, 0.06)], ra, Vector3(0, -1, 0), m, 20)
			sorvi(n, [Vector2(0.0, 0.058), Vector2(0.0095, 0.058), Vector2(0.0122, 0.062), Vector2(0.0126, 0.078), Vector2(0.0118, 0.1), Vector2(0.0126, 0.125), Vector2(0.0136, 0.15), Vector2(0.0128, 0.162), Vector2(0.0085, 0.167), Vector2(0.0, 0.168)],
				ra, Vector3(0, -1, 0), Kamat.aine(Color(0.06, 0.1, 0.34), 0.42), 24)
			for y: float in [0.068, 0.156]:
				sorvi(n, [Vector2(0.0122, y - 0.0022), Vector2(0.0141, y - 0.0016), Vector2(0.0141, y + 0.0016), Vector2(0.0122, y + 0.0022)], ra, Vector3(0, -1, 0), Kamat.aine(Color(0.75, 0.09, 0.06), 0.42), 24)
			Kamat.merkinta(n, "10", Vector3(0, -0.0113, 0.009), 0.007, Color(0.15, 0.15, 0.17), Vector3(90, 0, 0))
		"lamppu":  # hallilamppu: kumikahva (origo otteen kohdalla), häkki ja polttimo +Y
			var kumia := Kamat.aine(Color(0.85, 0.32, 0.03), 0.5)
			sorvi(n, [Vector2(0.0, -0.075), Vector2(0.01, -0.075), Vector2(0.0135, -0.06), Vector2(0.0145, 0.0), Vector2(0.0135, 0.05), Vector2(0.019, 0.066), Vector2(0.0225, 0.072), Vector2(0.0225, 0.09), Vector2(0.0, 0.09)], Vector3.ZERO, Vector3(0, 1, 0), kumia, 24)
			var lanka := Kamat.aine(Color(0.7, 0.71, 0.72), 0.3, 0.8)
			for k in 8:
				var an := k * TAU / 8.0
				var q := Vector3(cos(an), 0, sin(an))
				letku(n, [q * 0.021 + Vector3(0, 0.088, 0), q * 0.036 + Vector3(0, 0.115, 0), q * 0.038 + Vector3(0, 0.175, 0), q * 0.024 + Vector3(0, 0.208, 0), q * 0.004 + Vector3(0, 0.216, 0)], 0.0015, lanka, 6)
			for y: float in [0.118, 0.165]:
				sorvi(n, [Vector2(0.0362, y - 0.0014), Vector2(0.0392, y - 0.0014), Vector2(0.0392, y + 0.0014), Vector2(0.0362, y + 0.0014), Vector2(0.0362, y - 0.0014)], Vector3.ZERO, Vector3(0, 1, 0), lanka, 28)
			var hehku := StandardMaterial3D.new()
			hehku.albedo_color = Color(1.0, 0.93, 0.75)
			hehku.emission_enabled = true
			hehku.emission = Color(1.0, 0.78, 0.45)
			hehku.emission_energy_multiplier = 2.6
			sorvi(n, [Vector2(0.0, 0.088), Vector2(0.011, 0.09), Vector2(0.012, 0.108), Vector2(0.024, 0.135), Vector2(0.027, 0.152), Vector2(0.022, 0.17), Vector2(0.01, 0.179), Vector2(0.0, 0.181)], Vector3.ZERO, Vector3(0, 1, 0), hehku, 24)
			var kilpi := StandardMaterial3D.new()  # heijastinpelti häkin selkäpuolella (+Z)
			kilpi.albedo_color = Color(0.7, 0.7, 0.68)
			kilpi.metallic = 0.6
			kilpi.roughness = 0.35
			for k in 5:
				S.laatikko(n, Vector3(0.022, 0.096, 0.0012), Vector3((k - 2) * 0.0195, 0.143, 0.0415 - absf(k - 2.0) * 0.0055), kilpi, Vector3(0, (k - 2) * 24.0, 0))
		"harja":
			var puu := Kamat.aine(Color(0.72, 0.5, 0.27), 0.55)
			S.osa(n, S.pehmuste(Vector3(0.022, 0.09, 0.014), 0.004), Vector3(0, 0.0, 0), puu)
			S.osa(n, S.pehmuste(Vector3(0.0185, 0.13, 0.015), 0.0065), Vector3(0, -0.1, -0.001), puu)
			var era := S.Era.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			for i in 3:
				for j in 15:
					era.lierio(0.0016, 0.0022, 0.022, Vector3(-0.0065 + i * 0.0065, -0.038 + j * 0.0055, 0.0175), Color(0.62, 0.55, 0.36).lerp(Color(0.72, 0.72, 0.7), rng.randf()), Vector3(90 + rng.randf_range(-7, 7), rng.randf_range(-7, 7), 0), 6)
			era.valmis(n, "Harjakset")
		"rauta":
			var m := aine(Color(0.2, 0.21, 0.23), 0.4, 0.75, 0.3, 0.15)
			S.osa(n, B.cyl(0.0085, 0.0095, 0.48, 6), Vector3(0, -0.27, 0), m)
			S.osa(n, S.pehmuste(Vector3(0.02, 0.05, 0.007), 0.002), Vector3(0, -0.014, 0.002), m, Vector3(8, 0, 0))
			sorvi(n, [Vector2(0.0, -0.612), Vector2(0.011, -0.61), Vector2(0.0135, -0.6), Vector2(0.0128, -0.54), Vector2(0.0138, -0.49), Vector2(0.0125, -0.465), Vector2(0.0, -0.464)], Vector3.ZERO, Vector3(0, 1, 0), Kamat.aine(Color(0.72, 0.1, 0.07), 0.4), 20)
	return Kamat.tiivista(n)
