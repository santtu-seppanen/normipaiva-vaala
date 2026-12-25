extends RefCounted
## RAY:n Potti-raha-automaatti (scripts/hedelmapeli_game.gd, Siitari): musta peltikaappi, taakse kallistettu etupaneeli, kolme
## valaistua rullaa, nappikonsoli punaisine päätyineen ja harjatut teräslevyt, joista alemmassa on voittokouru. Esikuva: ELKAn kuva
## RAY:n Potti-automaateista (suunnittelu ED-Design) ja Imatran museon kuva Prisman pelinurkkauksesta 1992 (docs/tekijanoikeudet.md).
## Painatus on kuvassa assets/potti/paneeli.png ja symbolit kuvassa symbolit.png (tools/potti_taide.gd), mitat potti_mitat.gd:ssä.
## Origo on lattiassa seinän vieressä: selkä z = 0, etupuoli +Z, +X on pelaajan oikea.
## Käyttö: var k := Kone.rakenna(parent); sitten rulla(k, i, asento, sumennus), nappi(k, nimi, painallus, valo), valo(k, nimi, x) ja
## luku(k, nimi, n). Ilman pelaajaa kone on lepotilassa: valot vilkkuvat itsestään (lepo(k, true)).

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Raha := preload("res://scripts/pajatso_kone.gd")
const M := preload("res://scripts/potti_mitat.gd")
const Voitot := preload("res://scripts/hedelma_voitot.gd")

const LEV := 0.6
const YLA := 1.72
const ZF := 0.462  # alakaapin etulevyn pinta
const KALLE := 0.3047  # paneelin kallistus taakse (rad)
const P0 := Vector3(0, 1.195, 0.435)  # paneelin alareunan keskikohta
const PB := Basis(Vector3(1, 0, 0), Vector3(0, 0.95394, -0.30001), Vector3(0, 0.30001, 0.95394))  # x, ylös pintaa pitkin, ulos
const K0 := Vector3(0, 1.193, 0.437)  # konsolin nappipinnan yläreuna
const KB := Basis(Vector3(1, 0, 0), Vector3(0, 0.68644, -0.72719), Vector3(0, 0.72719, 0.68644))
const R := 0.151  # rullan säde: 25 symbolia kehällä
const SYMBOLI := 0.03795  # symbolin korkeus kehällä
const RULLA_SYV := 0.011  # rullan pinta ikkunan takana
const KOURU := Rect2(0.042, 0.378, 0.156, 0.07)  # x, z: kolikoiden alue
const KOURU_Y := 0.5325
const AUKKO := Rect2(0.033, 0.53, 0.174, 0.072)  # kourun aukko (x, y)
const NAPPI_K := 0.011  # kannen korkeus

## Paneelin syttyvät alueet: linjanauhat ja numeroruudut, tuplauksen valot, voittotaulun rivit ja otsikko.
const VALOT := 24

static var _jako := {}


# --- Paikat -----------------------------------------------------------------------------------------------------------

static func paneeli(x: float, v: float, ulos := 0.0) -> Vector3:
	return P0 + PB * Vector3(x, v, ulos)


static func konsoli(x: float, s: float, ulos := 0.0) -> Vector3:
	return K0 + KB * Vector3(x, -s, ulos)


## Napin kannen keskipiste levossa ja kanta (x, ylös, ulos).
static func napin_tf(nimi: String) -> Transform3D:
	var p: Vector2 = M.NAPIT[nimi][0]
	return Transform3D(PB, paneeli(p.x, p.y, NAPPI_K)) if nimi == "maksu" else Transform3D(KB, konsoli(p.x, p.y, NAPPI_K))


static func rako() -> Vector3:
	return paneeli(M.KOLIKKORAKO.x, M.KOLIKKORAKO.y, 0.005)


## Rivin r (−1 ylä, 0 keski, 1 ala) symbolin paikka rullalla i.
static func symbolin_paikka(i: int, r: int) -> Vector3:
	return paneeli(M.RULLA_X[i], M.RULLA_V - r * M.RIVI, 0.0)


# --- Aineet -----------------------------------------------------------------------------------------------------------

const TERAS := """shader_type spatial;
varying vec3 p;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() { p = VERTEX; }
void fragment() {
	float lahi = clamp(1.4 - fwidth(p.y) * 1500.0, 0.0, 1.0);
	float y = p.y * 2400.0;
	float a = mix(h(floor(y)), h(floor(y) + 1.0), fract(y));
	float rivi = floor(p.y * 1100.0);
	float b = h(rivi * 3.1 + floor(p.x * 11.0 + h(rivi) * 9.0) * 7.7);
	float r = mix(0.5, mix(a, b, 0.55), lahi);
	// Harjattu pinta venyttää huoneen heijastukset pystyjuoviksi, jotka liikkuvat katsojan mukana.
	float kulma = p.x * 6.5 + (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).x * 4.0;
	float iso = 0.5 + 0.32 * sin(kulma + 0.6) + 0.18 * sin(kulma * 2.3 + 2.0 + p.y * 1.5);
	ALBEDO = vec3(0.62, 0.6, 0.57) * (0.36 + 0.24 * r + 0.62 * iso);
	METALLIC = 0.45;
	ROUGHNESS = 0.3 + 0.2 * r;
}
"""

const PANEELI := """shader_type spatial;
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 alue[%d];
uniform float valo[%d];
uniform float lepo = 0.0;
void fragment() {
	vec3 c = texture(kuva, UV).rgb;
	float v = 0.0;
	for (int i = 0; i < %d; i++) {
		vec4 a = alue[i];
		if (UV.x > a.x && UV.x < a.z && UV.y > a.y && UV.y < a.w) {
			float l = valo[i];
			if (lepo > 0.5 && i < 23) {
				l = i < 12 ? step(0.5, fract(TIME * 0.9 - float(i %% 5) * 0.2)) * 0.7 : step(0.8, fract(TIME * 0.5 - float(i - 12) * 0.0909)) * 0.4;
			}
			v = max(v, l);
		}
	}
	ALBEDO = c * 0.86;
	EMISSION = c * v;
	ROUGHNESS = 0.34;
	SPECULAR = 0.45;
}
""" % [VALOT, VALOT, VALOT]

const RULLA := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D symbolit : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int nauha[25];
uniform float asento = 0.0;
uniform float sumennus = 0.0;
uniform float valo = 0.5;
uniform vec3 rivit = vec3(1.0);
vec3 symboli(float x, float idx, vec2 dx, vec2 dy) {
	float s = floor(idx + 0.5);
	float f = idx + 0.5 - s;
	int k = nauha[int(mod(s, 25.0))];
	vec2 q = vec2(clamp(x, 0.004, 0.996), clamp(f, 0.012, 0.988));
	return textureGrad(symbolit, (vec2(float(k %% 3), float(k / 3)) + q) / 3.0, dx, dy).rgb;
}
void fragment() {
	float idx = asento - UV.y;
	vec2 dx = dFdx(UV) / 3.0;
	vec2 dy = dFdy(UV) / 3.0;
	vec3 c = vec3(0.0);
	if (sumennus < 0.02) {
		c = symboli(UV.x, idx, dx, dy);
	} else {
		for (int i = 0; i < 12; i++) c += symboli(UV.x, idx + (float(i) / 11.0 - 0.5) * sumennus, dx, dy);
		c /= 12.0;
	}
	// Rullan pokkaus ja nauhan sauma reunoissa, taustavalon lamput keskellä.
	float reuna = smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
	float kaari = cos(UV.y * %.4f);
	float r = -UV.y;
	float rv = mix(mix(rivit.y, rivit.x, smoothstep(-0.45, -0.55, r)), rivit.z, smoothstep(0.45, 0.55, r));
	ALBEDO = c * mix(0.6, 1.0, reuna) * 0.8;
	EMISSION = c * valo * rv * mix(0.4, 1.0, reuna) * (0.55 + 0.45 * kaari * kaari * kaari);
	ROUGHNESS = 0.5;
	SPECULAR = 0.3;
}
""" % (SYMBOLI / R)

const NAPPI := """shader_type spatial;
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 alue;
uniform vec2 koko;
uniform vec4 vari : source_color;
uniform float valo = 0.0;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	vec2 q = clamp(vec2(p.x / koko.x + 0.5, p.z / koko.y + 0.5), vec2(0.01), vec2(0.99));
	vec3 c = mix(vari.rgb * 0.8, texture(kuva, mix(alue.xy, alue.zw, q)).rgb, step(0.75, n.y));
	ALBEDO = c * 0.8;
	EMISSION = c * valo * (0.55 + 0.45 * (1.0 - length(q - 0.5)));
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
}
"""

const NAYTTO := """shader_type spatial;
uniform int luku = -1;
uniform int merkit = 2;
uniform vec4 vari : source_color = vec4(1.0, 0.09, 0.05, 1.0);
uniform float kirkkaus = 1.0;
const int KUVIO[10] = int[10](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
float jana(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * t) - r;
}
void fragment() {
	vec2 q = vec2(UV.x * float(merkit), 1.0 - UV.y);
	int m = clamp(int(floor(q.x)), 0, merkit - 1);
	vec2 p = vec2((fract(q.x) - 0.5) * 1.25, (q.y - 0.5) * 2.0);
	p.x -= p.y * 0.09;
	int kym = 1;
	for (int i = m; i < merkit - 1; i++) kym *= 10;
	int nro = luku < 0 || (luku < kym && kym > 1) ? 0 : KUVIO[(luku / kym) %% 10];
	vec2 k[6] = vec2[6](vec2(-0.32, 0.66), vec2(0.32, 0.66), vec2(0.32, 0.0), vec2(0.32, -0.66), vec2(-0.32, -0.66), vec2(-0.32, 0.0));
	int seg[14] = int[14](0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 0, 5, 2);
	float paalla = 0.0;
	float pois = 0.0;
	float w = fwidth(p.y) + 0.012;
	for (int i = 0; i < 7; i++) {
		vec2 a = k[seg[i * 2]];
		vec2 b = k[seg[i * 2 + 1]];
		vec2 d = normalize(b - a) * 0.11;
		float s = jana(p, a + d, b - d, 0.062);
		float x = smoothstep(w, -w, s);
		float hehku = exp(-max(s, 0.0) * 9.0) * 0.22;
		if (((nro >> i) & 1) == 1) paalla = max(paalla, x + hehku * (1.0 - x)); else pois = max(pois, x);
	}
	ALBEDO = vec3(0.035, 0.008, 0.008) + vari.rgb * pois * 0.05;
	EMISSION = vari.rgb * paalla * 1.5 * kirkkaus;
	ROUGHNESS = 0.18;
}
""" % []


static func _aine(k: String, tee: Callable) -> Material:
	if not Lukko.on(_jako, k):
		Lukko.aseta(_jako, k, tee.call())
	return Lukko.hae(_jako, k)


static func _varjostin(koodi: String) -> ShaderMaterial:
	var sh: Shader = Lukko.hae(_jako, koodi.md5_text()) if Lukko.on(_jako, koodi.md5_text()) else null
	if sh == null:
		sh = Shader.new()
		sh.code = koodi
		Lukko.aseta(_jako, koodi.md5_text(), sh)
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _teras() -> Material:
	return _aine("teras", func() -> Material: return _varjostin(TERAS))


static func _maali(k: String, c: Color, karheus: float) -> Material:
	return _aine(k, func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		return m)


static func musta() -> Material:
	return _maali("musta", Color(0.028, 0.028, 0.031), 0.42)


static func _puna() -> Material:
	return _maali("puna", Color(0.7, 0.085, 0.045), 0.36)


static func _harmaa() -> Material:
	return _maali("harmaa", Color(0.545, 0.56, 0.565), 0.4)


static func _pimea() -> Material:
	return _maali("pimea", Color(0.006, 0.006, 0.007), 0.95)


# --- Kokoaminen -------------------------------------------------------------------------------------------------------

static func rakenna(parent: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Potti"
	parent.add_child(n)
	if not Lukko.on(_jako, "runko"):
		var r := Node3D.new()
		_kaappi(r)
		_kouru(r)
		_konsoli(r)
		_ylaosa(r)
		Kamat.tiivista(r)
		Lukko.aseta(_jako, "runko", (r.get_node("Verkko") as MeshInstance3D).mesh)
		r.free()
	var runko := MeshInstance3D.new()
	runko.name = "Runko"
	runko.mesh = Lukko.hae(_jako, "runko")
	n.add_child(runko)
	var d := {"solmu": n, "runko": runko, "rullat": [], "napit": {}, "linjat": []}
	d["paneeli"] = _painatus(n)
	for i in 3:
		(d.rullat as Array).append(_rulla(n, i))
		rulla(d, i, float([7, 11, 4][i]), 0.0)
	for k: String in M.NAPIT:
		d.napit[k] = _nappi(n, k)
	for i in M.LINJAT.size():
		(d.linjat as Array).append(_linja(n, i))
	d["nro"] = _naytto(n, M.NRO, M.NRO_K, 2)
	d["voitto"] = _naytto(n, M.VOITTO, M.NAYTTO_K, 3)
	d["pelit"] = _naytto(n, M.PELIT, M.NAYTTO_K, 3)
	luku(d, "voitto", 0)
	luku(d, "pelit", 0)
	n.set_meta("kone", d)
	lepo(d, true)
	return d


## Litteä kuvio (z, y) -tasossa, työnnetty x-akselin suuntaan x0..x1, reunat viistottu.
static func _siivu(n: Node3D, pts: PackedVector2Array, x0: float, x1: float, viiste: float, mat: Material) -> void:
	var m := S.osa(n, Moottori.levy(pts, x0, x1, viiste), Vector3.ZERO, mat)
	m.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))


static func _laatikko(n: Node3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material) -> void:
	S.laatikko(n, Vector3(x1 - x0, y1 - y0, z1 - z0), Vector3(x0 + x1, y0 + y1, z0 + z1) / 2.0, mat)


static func _kaappi(n: Node3D) -> void:
	var m := musta()
	# Jalkalevy, joka on kaappia leveämpi.
	var jalka := Muoto.pyorista([Vector2(-0.325, 0.0), Vector2(0.325, 0.0), Vector2(0.325, 0.505), Vector2(-0.325, 0.505)], 0.035, 6)
	S.osa(n, Moottori.levy(jalka, 0.0, 0.04, 0.009), Vector3.ZERO, m)
	# Kyljet: alhaalla suora, ylhäällä paneelin suuntaan kallistuva etureuna.
	var yla := YLA - 0.004
	var et := func(y: float) -> float: return P0.z + 0.0075 - (y - P0.y) * 0.3145
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(0.004, 0.038), Vector2(ZF - 0.02, 0.038), Vector2(ZF - 0.02, 1.029), Vector2(ZF, 1.029), Vector2(ZF, 1.118), Vector2(et.call(yla), yla), Vector2(0.004, yla)])
		var a := s * LEV / 2.0
		var b := s * M.PL / 2.0
		_siivu(n, pts, minf(a, b), maxf(a, b), 0.0025, m)
	_laatikko(n, -0.29, 0.29, 0.04, yla, 0.0, 0.012, m)
	# Etulevyt saumoineen: alin, keskimmäinen (teräslevyt ja kourun aukko) ja ylin.
	for v: Array in [[0.042, 0.4472], [0.8788, 1.0285]]:
		Raha._levy(n, LEV - 0.002, v[1] - v[0], 0.004, 0.02, Vector3(0, (v[0] + v[1]) / 2.0, ZF - 0.02), m)
	var ak := AUKKO.grow(0.003)
	for v: Array in [[-0.299, 0.299, 0.4488, ak.position.y], [-0.299, 0.299, ak.end.y, 0.8772], [-0.299, ak.position.x, ak.position.y, ak.end.y], [ak.end.x, 0.299, ak.position.y, ak.end.y]]:
		_laatikko(n, v[0], v[1], v[2], v[3], ZF - 0.02, ZF, m)
	for y: float in [0.448, 0.878]:
		_laatikko(n, -0.29, 0.29, y - 0.006, y + 0.006, ZF - 0.024, ZF - 0.0205, _pimea())  # saumojen pohja
	# Harjatut teräslevyt, reunoissa pyöristys ja ohut tumma tiiviste.
	var t := _teras()
	Raha._levy(n, 0.5275, 0.1745, 0.0135, 0.0008, Vector3(0, 0.7625, ZF), _pimea())
	S.osa(n, Raha._pystylevy(_pyor(-0.262, 0.262, 0.677, 0.848, [true, true, true, true]), 0.0028), Vector3(0, 0, ZF), t)
	var z := Vector3(0, 0, ZF)
	for q: Array in [[-0.262, AUKKO.position.x, 0.483, 0.654, [true, false, false, true]], [AUKKO.end.x, 0.262, 0.483, 0.654, [false, true, true, false]],
			[AUKKO.position.x, AUKKO.end.x, 0.483, AUKKO.position.y, [false, false, false, false]], [AUKKO.position.x, AUKKO.end.x, AUKKO.end.y, 0.654, [false, false, false, false]]]:
		S.osa(n, Raha._pystylevy(_pyor(q[0], q[1], q[2], q[3], q[4]), 0.0028), z, t)
	# Lukot ylälevyssä ja alaovessa.
	for p: Vector3 in [Vector3(0.262, 0.955, ZF), Vector3(0.262, 0.245, ZF)]:
		Raha._sorvaa(n, [Vector2(0, 0.0035), Vector2(0.0085, 0.0035), Vector2(0.011, 0.0025), Vector2(0.0125, 0.0)], p, Vector3.BACK, Raha.teras(), 28)
		S.laatikko(n, Vector3(0.0016, 0.009, 0.0008), p + Vector3(0, 0, 0.0036), _pimea())


## Suorakaide pyöristetyin kulmin (vasen ala, oikea ala, oikea ylä, vasen ylä).
static func _pyor(x0: float, x1: float, y0: float, y1: float, k: Array, r := 0.012) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var kulmat := [[Vector2(x0, y0), Vector2(1, 1), PI], [Vector2(x1, y0), Vector2(-1, 1), PI * 1.5], [Vector2(x1, y1), Vector2(-1, -1), 0.0], [Vector2(x0, y1), Vector2(1, -1), PI / 2.0]]
	for i in 4:
		if not k[i]:
			pts.append(kulmat[i][0])
			continue
		var c: Vector2 = (kulmat[i][0] as Vector2) + (kulmat[i][1] as Vector2) * r
		for j in 7:
			pts.append(c + Vector2.from_angle(float(kulmat[i][2]) + PI / 2.0 * j / 6.0) * r)
	return pts


## Voittokouru: teräslokero alalevyn aukon takana, takaseinän yläosassa kolikkoputken suu ja edessä pyöreä huuli.
static func _kouru(n: Node3D) -> void:
	var t := _maali("kouru", Color(0.78, 0.77, 0.74), 0.38)
	var a := AUKKO
	var zt := 0.365
	_laatikko(n, a.position.x - 0.002, a.end.x + 0.002, a.position.y - 0.004, KOURU_Y - 0.0004, zt, ZF, t)
	_laatikko(n, a.position.x - 0.004, a.end.x + 0.004, a.position.y - 0.004, a.end.y + 0.004, zt - 0.003, zt, t)
	_laatikko(n, a.position.x - 0.004, a.end.x + 0.004, a.end.y, a.end.y + 0.003, zt, ZF, t)
	for x: float in [a.position.x - 0.002, a.end.x + 0.002]:
		_laatikko(n, x - 0.002, x + 0.002, a.position.y - 0.004, a.end.y + 0.003, zt, ZF, t)
	# Takakaarre: kolikot liukuvat eteen.
	var k := PackedVector2Array([Vector2(zt, KOURU_Y - 0.002)])
	for i in 9:
		var w := PI / 2.0 * i / 8.0
		k.append(Vector2(zt + 0.014 * (1.0 - sin(w)), KOURU_Y - 0.0004 + 0.014 * (1.0 - cos(w))))
	_siivu(n, k, a.position.x, a.end.x, 0.0001, t)
	_laatikko(n, a.get_center().x - 0.045, a.get_center().x + 0.045, a.end.y - 0.026, a.end.y - 0.003, zt - 0.0005, zt + 0.0006, _pimea())
	S.osa(n, B.cyl(0.0052, 0.0052, a.size.x + 0.006, 20), Vector3(a.get_center().x, a.position.y + 0.0035, ZF - 0.0015), Raha.teras(), Vector3(0, 0, 90))
	for s: float in [-1.0, 1.0]:  # aukon pystyreunat
		S.osa(n, B.cyl(0.0024, 0.0024, a.size.y, 12), Vector3(a.get_center().x + s * a.size.x / 2.0, a.get_center().y, ZF + 0.0012), Raha.teras())
	S.osa(n, B.cyl(0.0024, 0.0024, a.size.x, 12), Vector3(a.get_center().x, a.end.y, ZF + 0.0012), Raha.teras(), Vector3(0, 0, 90))


## Konsolin sivuprofiili (z, y); k = laajennus.
static func _konsolin_profiili(k: float) -> PackedVector2Array:
	var a := konsoli(0, 0.0)
	var b := konsoli(0, M.KS)
	var pts := Muoto.pyorista([Vector2(0.41, 1.03), Vector2(0.497, 1.03), Vector2(b.z, b.y), Vector2(a.z, a.y), Vector2(0.41, 1.2)], 0.0045, 4)
	return Geometry2D.offset_polygon(pts, k, Geometry2D.JOIN_ROUND)[0] if k > 0.0 else pts


static func _konsoli(n: Node3D) -> void:
	_siivu(n, _konsolin_profiili(0.0), -0.2685, 0.2685, 0.0008, _harmaa())
	for s: float in [-1.0, 1.0]:
		var a := s * 0.264
		var b := s * 0.303
		_siivu(n, _konsolin_profiili(0.0075), minf(a, b), maxf(a, b), 0.004, _puna())
	# Nappien mustat kehykset.
	for k: String in M.NAPIT:
		var tf := napin_tf(k)
		var o := Node3D.new()
		o.transform = Transform3D(tf.basis, tf.origin - tf.basis.z * NAPPI_K)
		n.add_child(o)
		for q: Array in [[0.0115, 0.0042], [0.0075, 0.0056]]:
			Raha._levy(o, M.NAPPI.x + q[0], M.NAPPI.y + q[0], 0.0055, q[1], Vector3.ZERO, musta())


## Paneelin kehys, rullakotelo, kolikkorako ja punainen yläpääty.
static func _ylaosa(n: Node3D) -> void:
	var p := Node3D.new()
	p.transform = Transform3D(PB, P0)
	n.add_child(p)
	var m := musta()
	var pim := _pimea()
	# Rullakotelo: väliseinät, katto ja lattia ikkunoiden takana.
	var hx := M.IKKUNA.x / 2.0
	var hv := M.IKKUNA.y / 2.0
	var x0: float = M.RULLA_X[0] - hx
	var x1: float = M.RULLA_X[2] + hx
	var syv := 0.05
	for v: Array in [[M.RULLA_V + hv, M.RULLA_V + hv + 0.004], [M.RULLA_V - hv - 0.004, M.RULLA_V - hv]]:
		_laatikko(p, x0 - 0.01, x1 + 0.01, v[0], v[1], -syv, -0.0004, pim)
	for i in 4:
		var a: float = x0 - 0.01 if i == 0 else M.RULLA_X[i - 1] + hx
		var b: float = x1 + 0.01 if i == 3 else M.RULLA_X[i] - hx
		_laatikko(p, a, b, M.RULLA_V - hv - 0.004, M.RULLA_V + hv + 0.004, -syv, -0.0004, pim)
	_laatikko(p, x0 - 0.01, x1 + 0.01, M.RULLA_V - 0.075, M.RULLA_V + 0.075, -0.16, -0.155, pim)
	# Ikkunoiden kohokehykset.
	for x: float in M.RULLA_X:
		for q: Array in [[x - hx - 0.0042, x + hx + 0.0042, M.RULLA_V + hv, M.RULLA_V + hv + 0.0042], [x - hx - 0.0042, x + hx + 0.0042, M.RULLA_V - hv - 0.0042, M.RULLA_V - hv],
				[x - hx - 0.0042, x - hx, M.RULLA_V - hv, M.RULLA_V + hv], [x + hx, x + hx + 0.0042, M.RULLA_V - hv, M.RULLA_V + hv]]:
			_laatikko(p, q[0], q[1], q[2], q[3], -0.0004, 0.0024, m)
	# Näyttöjen kehykset.
	for q: Array in [[M.NRO, M.NRO_K], [M.VOITTO, M.NAYTTO_K], [M.PELIT, M.NAYTTO_K]]:
		Raha._levy(p, q[1].x + 0.007, q[1].y + 0.007, 0.0035, 0.0022, Vector3(q[0].x, q[0].y, 0), m)
	# Kolikkorako: teräslevy, suppilo ja pystyrako.
	var k := M.KOLIKKORAKO
	Raha._levy(p, 0.031, 0.05, 0.006, 0.0028, Vector3(k.x, k.y, 0), Raha.teras())
	for s: float in [-1.0, 1.0]:
		var h := S.osa(p, S.pehmuste(Vector3(0.0062, 0.034, 0.0062), 0.0028), Vector3(k.x + s * 0.0049, k.y, 0.0035), Raha.hopea())
		h.name = "Huuli"
	S.laatikko(p, Vector3(0.0036, 0.0292, 0.0004), Vector3(k.x, k.y, 0.0029), pim)
	for s: float in [-1.0, 1.0]:
		Raha._ruuvi(p, Vector3(k.x, k.y + s * 0.0212, 0.0026), 0.0024)
	# Punainen yläpääty koko leveydeltä ja katto.
	var y0 := paneeli(0, M.V_OTSIKKO - 0.001, -0.004)
	var y1 := paneeli(0, M.V_OTSIKKO - 0.001, 0.0085)
	var y2 := paneeli(0, M.PK + 0.002, 0.0085)
	var prof := Muoto.pyorista([Vector2(y0.z, y0.y), Vector2(y1.z, y1.y), Vector2(y2.z, y2.y + 0.004), Vector2(0.002, YLA + 0.008), Vector2(0.002, YLA - 0.012), Vector2(y2.z - 0.03, YLA - 0.012)], 0.005, 4)
	for s: float in [-1.0, 1.0]:
		var a := s * (M.PL / 2.0 - 0.0005)
		var b := s * (LEV / 2.0 + 0.004)
		_siivu(n, prof, minf(a, b), maxf(a, b), 0.003, _puna())
	var kansi := PackedVector2Array([Vector2(paneeli(0, M.PK, -0.001).z, paneeli(0, M.PK, -0.001).y), Vector2(y2.z, y2.y), Vector2(y2.z, y2.y + 0.004), Vector2(0.002, YLA + 0.008), Vector2(0.002, YLA - 0.004)])
	_siivu(n, kansi, -M.PL / 2.0, M.PL / 2.0, 0.0004, _puna())


## Painettu etupaneeli ja konsolin pinta samasta kuvasta; ikkunoiden kohdalla on aukot. Palauttaa varjostimen (valot).
static func _painatus(n: Node3D) -> ShaderMaterial:
	if not Lukko.on(_jako, "painatus"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hx := M.IKKUNA.x / 2.0
		var hv := M.IKKUNA.y / 2.0
		var xs := [-M.PL / 2.0]
		for x: float in M.RULLA_X:
			xs.append_array([x - hx, x + hx])
		xs.append(M.PL / 2.0)
		var vs := [0.0, M.RULLA_V - hv, M.RULLA_V + hv, M.V_OTSIKKO - 0.0005, M.PK]
		var nelio := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ka: Vector2, kc: Vector2, nn: Vector3) -> void:
			st.set_normal(nn)
			for q: Array in [[a, ka], [d, Vector2(ka.x, kc.y)], [c, kc], [a, ka], [c, kc], [b, Vector2(kc.x, ka.y)]]:
				st.set_uv((q[1] as Vector2) / M.KUVA)
				st.add_vertex(q[0])
		for i in xs.size() - 1:
			for j in vs.size() - 1:
				if j == 1 and i % 2 == 1:
					continue
				var u := 0.0085 if j == 3 else 0.0  # otsikko on punaisen päädyn pinnassa
				nelio.call(paneeli(xs[i], vs[j], u), paneeli(xs[i + 1], vs[j], u), paneeli(xs[i + 1], vs[j + 1], u), paneeli(xs[i], vs[j + 1], u),
					M.paneeli_px(xs[i], vs[j]), M.paneeli_px(xs[i + 1], vs[j + 1]), PB.z)
		var h := M.PL / 2.0 - 0.006
		nelio.call(konsoli(-h, M.KS - 0.002, 0.0005), konsoli(h, M.KS - 0.002, 0.0005), konsoli(h, 0.002, 0.0005), konsoli(-h, 0.002, 0.0005),
			M.konsoli_px(-h, M.KS - 0.002), M.konsoli_px(h, 0.002), KB.z)
		# Otsikon alareunan paksuus.
		nelio.call(paneeli(-M.PL / 2.0, M.V_OTSIKKO, 0.0), paneeli(M.PL / 2.0, M.V_OTSIKKO, 0.0), paneeli(M.PL / 2.0, M.V_OTSIKKO, 0.0085), paneeli(-M.PL / 2.0, M.V_OTSIKKO, 0.0085),
			M.paneeli_px(-0.26, 0.47), M.paneeli_px(-0.255, 0.472), -PB.y)
		Lukko.aseta(_jako, "painatus", st.commit())
	var mi := MeshInstance3D.new()
	mi.name = "Painatus"
	mi.mesh = Lukko.hae(_jako, "painatus")
	var mat := _varjostin(PANEELI)
	mat.set_shader_parameter("kuva", load("res://assets/potti/paneeli.png"))
	mat.set_shader_parameter("alue", _alueet())
	mat.set_shader_parameter("valo", _nollat())
	mi.material_override = mat
	n.add_child(mi)
	return mat


static func _nollat() -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(VALOT)
	v[23] = 0.4
	return v


## Syttyvän alueen numero: "linja0".."linja4", "ruutu0".."ruutu4", "pieni", "suuri", voittotaulun rivi (TAULU-avain) ja "otsikko".
static func valon_nro(nimi: String) -> int:
	if nimi.begins_with("linja"):
		return int(nimi.right(1))
	if nimi.begins_with("ruutu"):
		return 5 + int(nimi.right(1))
	match nimi:
		"pieni":
			return 10
		"suuri":
			return 11
		"otsikko":
			return 23
	var i: int = (M.PALSTAT[0] as Array).find(nimi)
	return 12 + i if i >= 0 else 18 + (M.PALSTAT[1] as Array).find(nimi)


static func _alueet() -> PackedVector4Array:
	var out := PackedVector4Array()
	out.resize(VALOT)
	var aseta := func(nimi: String, a: Vector2, b: Vector2) -> void:  # vasen ala, oikea ylä (x, v)
		var q := M.paneeli_px(a.x, b.y) / M.KUVA
		var w := M.paneeli_px(b.x, a.y) / M.KUVA
		out[valon_nro(nimi)] = Vector4(q.x, q.y, w.x, w.y)
	for i in M.LINJAT.size():
		var l: Dictionary = M.LINJAT[i]
		var v: float = M.RULLA_V + float(l.nauha)
		aseta.call("linja%d" % i, Vector2(M.NAUHA_X.x, v - M.NAUHA_K / 2.0), Vector2(M.NAUHA_X.y, v + M.NAUHA_K / 2.0))
		v = M.RULLA_V + float(l.ruutu)
		aseta.call("ruutu%d" % i, Vector2(M.RUUTU_X, v) - Vector2.ONE * M.RUUTU_K / 2.0, Vector2(M.RUUTU_X, v) + Vector2.ONE * M.RUUTU_K / 2.0)
	aseta.call("pieni", M.PIENI - M.VALO_K / 2.0, M.PIENI + M.VALO_K / 2.0)
	aseta.call("suuri", M.SUURI - M.VALO_K / 2.0, M.SUURI + M.VALO_K / 2.0)
	for p in 2:
		for i in (M.PALSTAT[p] as Array).size():
			var r := M.rivin_alue(p, i)
			aseta.call(M.PALSTAT[p][i], r.position, r.end - Vector2(0, 0.0015))
	aseta.call("otsikko", Vector2(-M.PL / 2.0, M.V_OTSIKKO), Vector2(M.PL / 2.0, M.PK))
	return out


static func _rulla(n: Node3D, i: int) -> ShaderMaterial:
	if not Lukko.on(_jako, "rulla"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lev := M.IKKUNA.x / 2.0 + 0.0005
		var jaot := 36
		var piste := func(k: int, s: float) -> void:
			var a := lerpf(-0.62, 0.62, float(k) / jaot)
			st.set_normal(Vector3(0, sin(a), cos(a)))
			st.set_uv(Vector2(0.5 + s * 0.5, a * R / SYMBOLI))
			st.add_vertex(Vector3(s * lev, sin(a) * R, cos(a) * R - R - RULLA_SYV))
		for k in jaot:
			for q: Array in [[k, -1.0], [k + 1, -1.0], [k + 1, 1.0], [k, -1.0], [k + 1, 1.0], [k, 1.0]]:
				piste.call(q[0], q[1])
		Lukko.aseta(_jako, "rulla", st.commit())
	var mi := MeshInstance3D.new()
	mi.name = "Rulla%d" % (i + 1)
	mi.mesh = Lukko.hae(_jako, "rulla")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(PB, paneeli(M.RULLA_X[i], M.RULLA_V))
	var mat := _varjostin(RULLA)
	mat.set_shader_parameter("symbolit", load("res://assets/potti/symbolit.png"))
	mat.set_shader_parameter("nauha", PackedInt32Array(Voitot.NAUHAT[i]))
	mi.material_override = mat
	n.add_child(mi)
	var lasi := S.laatikko(n, Vector3(M.IKKUNA.x, M.IKKUNA.y, 0.0012), Vector3.ZERO, Raha._lasi())
	lasi.transform = Transform3D(PB, paneeli(M.RULLA_X[i], M.RULLA_V, 0.0004))
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat


static func _nappi(n: Node3D, k: String) -> Dictionary:
	var tf := napin_tf(k)
	var o := Node3D.new()
	o.name = "Nappi_" + k
	o.transform = tf
	n.add_child(o)
	var mat := _varjostin(NAPPI)
	var a := M.kansi_px(k)
	mat.set_shader_parameter("kuva", load("res://assets/potti/paneeli.png"))
	mat.set_shader_parameter("alue", Vector4(a.position.x / M.KUVA.x, a.position.y / M.KUVA.y, a.end.x / M.KUVA.x, a.end.y / M.KUVA.y))
	mat.set_shader_parameter("koko", M.NAPPI)
	mat.set_shader_parameter("vari", M.NAPIT[k][1])
	var c := Raha._levy(o, M.NAPPI.x, M.NAPPI.y, 0.0042, NAPPI_K, Vector3(0, 0, -NAPPI_K), mat)
	c.name = "Kansi"
	return {"osa": o, "mat": mat, "perus": tf}


static func _naytto(n: Node3D, p: Vector2, koko: Vector2, merkit: int) -> ShaderMaterial:
	var q := QuadMesh.new()
	q.size = koko
	var mat := _varjostin(NAYTTO)
	mat.set_shader_parameter("merkit", merkit)
	var m := S.osa(n, q, Vector3.ZERO, mat)
	m.transform = Transform3D(PB, paneeli(p.x, p.y, 0.0026))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat


## Voittolinjan valo ikkunoiden päällä: nauhasta numeroruutuun, piilossa kunnes linja voittaa.
static func _linja(n: Node3D, i: int) -> MeshInstance3D:
	var l: Dictionary = M.LINJAT[i]
	var pts := PackedVector2Array()
	var kalt := -float(int(l.rivit[1]) - int(l.rivit[0])) * M.RIVI / (M.RULLA_X[1] - M.RULLA_X[0])
	var hx := M.IKKUNA.x / 2.0 + 0.004
	pts.append(Vector2(M.RULLA_X[0] - hx, M.RULLA_V - int(l.rivit[0]) * M.RIVI - kalt * hx))
	for k in 3:
		pts.append(Vector2(M.RULLA_X[k], M.RULLA_V - int(l.rivit[k]) * M.RIVI))
	pts.append(Vector2(M.RULLA_X[2] + hx, M.RULLA_V - int(l.rivit[2]) * M.RIVI + kalt * hx))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(PB.z)
	for k in pts.size() - 1:
		var s := (pts[k + 1] - pts[k]).orthogonal().normalized() * 0.0014
		var q := [pts[k] - s, pts[k + 1] - s, pts[k + 1] + s, pts[k] + s].map(func(w: Vector2) -> Vector3: return paneeli(w.x, w.y, 0.0032 + i * 0.00012))
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[j])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	var v: Color = l.vari
	mat.albedo_color = v
	mat.emission_enabled = true
	mat.emission = v.lightened(0.15)
	mat.emission_energy_multiplier = 1.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	n.add_child(m)
	return m


# --- Tila -------------------------------------------------------------------------------------------------------------

## Rullan i asento: nauhan kohta keskirivillä (symboleina), sumennus symboleina ruutua kohti.
static func rulla(k: Dictionary, i: int, asento: float, sumennus: float) -> void:
	var m: ShaderMaterial = k.rullat[i]
	m.set_shader_parameter("asento", fposmod(asento, 25.0))
	m.set_shader_parameter("sumennus", sumennus)


## Rullan rivien valo (ylä, keski, ala).
static func rivit(k: Dictionary, i: int, v: Vector3, valo := 0.5) -> void:
	(k.rullat[i] as ShaderMaterial).set_shader_parameter("rivit", v)
	(k.rullat[i] as ShaderMaterial).set_shader_parameter("valo", valo)


## Paneelin valot kerralla: nimi -> kirkkaus; muut sammuvat.
static func valot(k: Dictionary, palavat: Dictionary) -> void:
	var v := _nollat()
	for nimi: String in palavat:
		v[valon_nro(nimi)] = palavat[nimi]
	(k.paneeli as ShaderMaterial).set_shader_parameter("valo", v)


static func nappi(k: Dictionary, nimi: String, painallus: float, valo: float) -> void:
	var d: Dictionary = k.napit[nimi]
	var tf: Transform3D = d.perus
	(d.osa as Node3D).position = tf.origin - tf.basis.z * 0.0045 * painallus
	(d.mat as ShaderMaterial).set_shader_parameter("valo", valo)


static func luku(k: Dictionary, nimi: String, n: int, kirkkaus := 1.0) -> void:
	(k[nimi] as ShaderMaterial).set_shader_parameter("luku", n)
	(k[nimi] as ShaderMaterial).set_shader_parameter("kirkkaus", kirkkaus)


## Lepotila: nauhat ja voittotaulu juoksevat, napeissa himmeä valo.
static func lepo(k: Dictionary, on: bool) -> void:
	(k.paneeli as ShaderMaterial).set_shader_parameter("lepo", 1.0 if on else 0.0)
	for nimi: String in k.napit:
		nappi(k, nimi, 0.0, 0.3)
	for l: MeshInstance3D in k.linjat:
		l.visible = false
	luku(k, "nro", -1)
