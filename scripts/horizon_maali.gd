extends RefCounted
## Talbot Horizonin maalipinta (#104): pelaajan vapaalla kädellä maalaama kuva on yksi kuva (atlas), joka heijastetaan
## korin pintaan auton omassa kehyksessä: kyljet sivulta, katto ja konepelti ylhäältä, keula ja perä päistä. Korin osilla
## ei ole omia UV-koordinaatteja (vehicles.gd rakentaa korin viistetyistä profiileista ja laatoista), joten varjostin
## valitsee heijastuksen pinnan normaalista ja paikasta; uv_m() tekee saman valinnan GDScriptissä, jotta maalausminipelin
## säteen osuma (paikka ja normaali) osuu samaan kuvapisteeseen. Mitat metreinä: atlas 6,1 × 4,7 m, PX kuvapistettä/m.
## Kuvan alfa on kiilto: 0 = mattapinta (pohjamaali, ruoste), 1 = kiiltävä maali.

const PX := 128.0
const ZR := 2.1  # auton pituussuunta -2,1…2,1 (Horizon -2,02…1,94)
const XR := 0.9  # leveys -0,9…0,9
const Y1 := 1.5  # korkeus 0,1…1,5
const SIVU := Vector2(4.2, 1.4)  # kyljen alue (z, y)
const KATTO := Vector2(4.2, 1.8)  # ylhäältä (z, x)
const PAA := Vector2(1.8, 1.4)  # keula ja perä (x, y)
const PAA_X := 4.25  # keulan ja perän alueen vasen reuna atlaksessa
const ATLAS := Vector2(6.1, 4.7)
const POHJAMAALI := Color(0.62, 0.63, 0.62, 0.0)
const ROMU := Color(0.71, 0.64, 0.47, 0.0)  # haalistunut beige

const KOODI := """
shader_type spatial;
uniform sampler2D maali : source_color, filter_linear, repeat_disable;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
vec2 uvm(vec3 p, vec3 n) {
	if (n.y > 0.6) {
		return vec2(p.z + 2.1, 2.8 + p.x + 0.9);
	}
	if (abs(n.x) >= abs(n.z)) {
		return vec2(p.z + 2.1, (n.x < 0.0 ? 0.0 : 1.4) + 1.5 - p.y);
	}
	return vec2(4.25 + p.x + 0.9, (n.z < 0.0 ? 0.0 : 1.4) + 1.5 - p.y);
}
void fragment() {
	vec4 c = texture(maali, uvm(lp, normalize(ln)) / vec2(6.1, 4.7));
	ALBEDO = c.rgb;
	METALLIC = mix(0.0, 0.3, c.a);
	ROUGHNESS = mix(0.85, 0.3, c.a);
	CLEARCOAT = 0.7 * c.a;
	CLEARCOAT_ROUGHNESS = 0.12;
}
"""

static var _shader: Shader


static func koko() -> Vector2i:
	return Vector2i(ceili(ATLAS.x * PX), ceili(ATLAS.y * PX))


## Atlaksen alue (metreinä) pinnan normaalin mukaan: 0 vasen kylki, 1 oikea kylki, 2 katto, 3 keula, 4 perä.
static func alue(n: Vector3) -> int:
	if n.y > 0.6:
		return 2
	if absf(n.x) >= absf(n.z):
		return 0 if n.x < 0.0 else 1
	return 3 if n.z < 0.0 else 4


static func alue_rect(a: int) -> Rect2:
	match a:
		0:
			return Rect2(Vector2.ZERO, SIVU)
		1:
			return Rect2(Vector2(0, SIVU.y), SIVU)
		2:
			return Rect2(Vector2(0, SIVU.y * 2.0), KATTO)
		3:
			return Rect2(Vector2(PAA_X, 0), PAA)
	return Rect2(Vector2(PAA_X, PAA.y), PAA)


## Auton kehyksen piste ja normaali -> atlaksen paikka metreinä (sama kuin varjostimen uvm).
static func uv_m(p: Vector3, n: Vector3) -> Vector2:
	match alue(n):
		0:
			return Vector2(p.z + ZR, Y1 - p.y)
		1:
			return Vector2(p.z + ZR, SIVU.y + Y1 - p.y)
		2:
			return Vector2(p.z + ZR, SIVU.y * 2.0 + p.x + XR)
		3:
			return Vector2(PAA_X + p.x + XR, Y1 - p.y)
	return Vector2(PAA_X + p.x + XR, PAA.y + Y1 - p.y)


static func uusi(vari: Color) -> Image:
	var k := koko()
	var img := Image.create(k.x, k.y, false, Image.FORMAT_RGBA8)
	img.fill(vari)
	return img


## Romun pinta: haalistunut beige, ruostelaikkuja helmoissa ja pyöränkaarissa, pakkelia ja pohjamaalitäpliä.
static func romu() -> Image:
	var img := uusi(ROMU)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var ruoste := [Color(0.42, 0.2, 0.08, 0.0), Color(0.5, 0.27, 0.1, 0.0), Color(0.33, 0.16, 0.08, 0.0)]
	for a in 5:
		var r := alue_rect(a)
		var n := 46 if a < 2 else 14
		for i in n:
			var q := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			if a < 2 and rng.randf() < 0.7:
				q.y = r.position.y + Y1 - rng.randf_range(0.2, 0.5)  # helmat ja kaaret ruostuvat ensin
			var c: Color = ruoste[rng.randi() % 3]
			for j in rng.randi_range(3, 7):
				tayta(img, a, q + Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.04, 0.04)), rng.randf_range(0.012, 0.045), c, 0.9, 0.5)
		for i in (5 if a < 3 else 2):  # pohjamaalitäplät ja pakkeli
			var q2 := r.position + Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.15, 0.85)) * r.size
			tayta(img, a, q2, rng.randf_range(0.06, 0.14), Color(0.55, 0.56, 0.55, 0.0) if i % 2 == 0 else Color(0.8, 0.74, 0.62, 0.0), 0.85, 0.35)
	return img


## Hiottu ja pohjamaalattu pinta (korjauksen jälkeen, ennen maalausta): harmaa, hieman laikukas.
static func pohja() -> Image:
	var img := uusi(POHJAMAALI)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1041
	for a in 5:
		var r := alue_rect(a)
		for i in 26:
			var q := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			var v := rng.randf_range(-0.035, 0.035)
			tayta(img, a, q, rng.randf_range(0.1, 0.3), Color(POHJAMAALI.r + v, POHJAMAALI.g + v, POHJAMAALI.b + v, 0.0), 0.5, 0.2)
	return img


## Maalitäplä alueelle a kohtaan m (atlaksen metreinä), säde r metreinä. vahvuus = peitto keskellä (0–1), kova = osuus
## säteestä, jolla peitto on täysi (1 = teräväreunainen tussi, 0,2 = pehmeä suihke). Täplä leikataan alueen reunaan,
## jotta se ei vuoda atlaksen viereiseen alueeseen. Palauttaa muuttuneen kuvapistealueen.
static func tayta(img: Image, a: int, m: Vector2, r: float, vari: Color, vahvuus := 1.0, kova := 0.5) -> Rect2i:
	var rr := alue_rect(a)
	var lo := Vector2i(floori(maxf(rr.position.x, m.x - r) * PX), floori(maxf(rr.position.y, m.y - r) * PX))
	var hi := Vector2i(ceili(minf(rr.end.x, m.x + r) * PX), ceili(minf(rr.end.y, m.y + r) * PX))
	hi = hi.min(Vector2i(img.get_width(), img.get_height()))
	var c := m * PX
	var rp := r * PX
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / rp
			if d >= 1.0:
				continue
			var k := vahvuus * (1.0 if d <= kova else 1.0 - smoothstep(kova, 1.0, d))
			var o := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(lerpf(o.r, vari.r, k), lerpf(o.g, vari.g, k), lerpf(o.b, vari.b, k), lerpf(o.a, vari.a, k)))
	return Rect2i(lo, (hi - lo).max(Vector2i.ZERO))


## Korin materiaali kuvasta: tekstuuri luetaan parametrista "maali" (ImageTexture, päivitetään maalatessa update:lla).
static func materiaali(tex: Texture2D) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = KOODI
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("maali", tex)
	return m


## Tallennus ConfigFileen: PNG base64:nä ("" = ei kuvaa).
static func pakkaa(img: Image) -> String:
	return "" if img == null else Marshalls.raw_to_base64(img.save_png_to_buffer())


static func pura(s: String) -> Image:
	if s == "":
		return null
	var img := Image.new()
	if img.load_png_from_buffer(Marshalls.base64_to_raw(s)) != OK:
		return null
	if img.get_size() != koko():
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Montako selvästi erilaista väriä kuvassa on (testi: maalattu auto ei ole yksivärinen). Karkea 4-bittinen luokittelu.
static func vareja(img: Image, min_osuus := 0.002) -> int:
	var lkm := {}
	var n := 0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			var key := (int(c.r * 5.99) << 8) | (int(c.g * 5.99) << 4) | int(c.b * 5.99)
			lkm[key] = int(lkm.get(key, 0)) + 1
			n += 1
	var out := 0
	for key in lkm:
		if float(lkm[key]) / n >= min_osuus:
			out += 1
	return out
