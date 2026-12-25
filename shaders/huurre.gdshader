shader_type spatial;
// Huurtunut autonlasi (cutscene.gd pentti_ride, Pentin pakettiauto vehicles.gd pentin_auto huuru): epätasainen huurre,
// pisarat ja niistä valuvat vanat, sisältä kajastava valo (hehku) ja takalasissa kämmenen jälki, joka liukuu alas
// sormien vanat perässään. Paikat auton kehyksessä (kehys = auton juuren käänteismuunnos, päivitetään ruuduittain
// auton keinuessa): -Z keula, +X oikea kylki, y maasta.
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform mat4 kehys;
uniform float maara : hint_range(0.0, 1.0) = 0.0;  // huurteen määrä
uniform float hehku : hint_range(0.0, 3.0) = 0.0;  // sisävalon kajo huurteen läpi
uniform vec3 hehku_vari : source_color = vec3(1.0, 0.2, 0.28);
uniform vec2 kasi_alku = vec2(0.2, 1.62);  // kämmenen keskikohta takalasissa (x, y) painalluksen hetkellä
uniform float kasi_y = 0.0;  // kuinka paljon kämmen on liukunut alas (m)
uniform float kasi_n : hint_range(0.0, 1.0) = 0.0;  // jälki näkyvissä (0..1)

varying vec3 lp;
varying vec3 ln;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

// Etäisyys janasta ab.
float jana(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Kämmenen jälki: kämmen (soikio), neljä sormea ja peukalo. Palauttaa 1 jäljen sisällä.
float kasi(vec2 p, vec2 c) {
	vec2 q = (p - c) / vec2(0.042, 0.05);
	float d = length(q) - 1.0;
	float m = 1.0 - smoothstep(-0.15, 0.1, d);
	vec2 sormet[4] = vec2[4](vec2(-0.032, 0.085), vec2(-0.011, 0.098), vec2(0.011, 0.095), vec2(0.03, 0.078));
	for (int k = 0; k < 4; k++) {
		vec2 tyvi = c + vec2(sormet[k].x * 0.75, 0.035);
		float s = jana(p, tyvi, c + sormet[k]) - 0.0095;
		m = max(m, 1.0 - smoothstep(-0.003, 0.003, s));
	}
	float peukalo = jana(p, c + vec2(-0.035, -0.005), c + vec2(-0.072, 0.03)) - 0.011;
	return max(m, 1.0 - smoothstep(-0.003, 0.003, peukalo));
}

void vertex() {
	lp = (kehys * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ln = normalize((kehys * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Lasin taso: takalasissa (x, y), kyljissä (z, y), tuulilasissa (x, y).
	bool taka = ln.z > 0.6;  // takalasi (normaali perään päin)
	vec2 uv = abs(ln.x) > 0.6 ? lp.zy : lp.xy;
	float n = fbm(uv * 9.0);
	float tiheys = maara * (0.62 + 0.38 * n);
	// Pisarat: soluissa satunnainen pisara, joka kirkastaa lasin ja valuu alas jättäen vanan.
	vec2 sc = uv * vec2(26.0, 20.0);
	vec2 cell = floor(sc);
	float h = hash(cell);
	float kirkas = 0.0;
	if (h > 0.84) {
		vec2 pc = vec2(0.3 + 0.4 * hash(cell + 3.1), 0.3 + 0.4 * hash(cell + 7.7));
		float r = 0.08 + 0.1 * hash(cell + 1.3);
		kirkas = max(kirkas, 0.6 * (1.0 - smoothstep(r * 0.5, r, length(fract(sc) - pc))));
	}
	// Valuvat vanat: kapea pystyviiva, joka kasvaa alaspäin huurteen tiivistyessä.
	float sarake = floor(uv.x * 34.0);
	float hs = hash(vec2(sarake, 17.0));
	if (hs > 0.8 && maara > 0.5) {
		float x0 = (sarake + 0.5) / 34.0;
		float alku = 1.25 + 0.5 * hash(vec2(sarake, 5.0));
		float pituus = (maara - 0.5) * 2.0 * (0.1 + 0.25 * hash(vec2(sarake, 9.0)));
		float leveys = 0.0035;
		float v = (1.0 - smoothstep(leveys * 0.5, leveys, abs(uv.x - x0))) * step(alku - pituus, uv.y) * step(uv.y, alku);
		kirkas = max(kirkas, v);
	}
	// Kämmen takalasissa ja sormien vanat liukumasta.
	float jalki = 0.0;
	if (taka && kasi_n > 0.0) {
		vec2 c = kasi_alku - vec2(0.0, kasi_y);
		jalki = kasi(uv, c);
		if (kasi_y > 0.002) {
			for (int k = 0; k < 4; k++) {
				float fx = -0.032 + 0.0207 * float(k);
				float s = jana(uv, kasi_alku + vec2(fx, 0.06), c + vec2(fx, 0.06)) - 0.007;
				jalki = max(jalki, (1.0 - smoothstep(-0.002, 0.002, s)) * 0.9);
			}
			float kamman = jana(uv, kasi_alku, c) - 0.035;
			jalki = max(jalki, (1.0 - smoothstep(-0.004, 0.004, kamman)) * 0.75);
		}
		jalki *= kasi_n;
	}
	float a = tiheys * (1.0 - 0.8 * kirkas) * (1.0 - 0.92 * jalki);
	ALBEDO = vec3(0.86, 0.89, 0.92);
	ROUGHNESS = mix(0.55, 0.15, kirkas);
	SPECULAR = 0.6;
	// Sisävalo siroaa huurteesta: tiheä huurre hehkuu, kirkastunut kohta päästää valon suoraan läpi (näkyy pisarana).
	EMISSION = hehku_vari * hehku * (a * 0.9 + 0.12 * kirkas * maara);
	ALPHA = clamp(a, 0.0, 0.95);
}
