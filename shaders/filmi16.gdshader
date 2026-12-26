shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// 16 mm:n filmi: rei'itys molemmissa reunoissa, kuvaruudut ja palanut pää. UV.x = paikka filmin suunnassa (m), UV.y = 0..1 leveys.
// f = (UV.x - siirto) / JAKO on ruutuja alkuperäisestä katkoksesta; vasemmalla päällä filmiä on, kun f < 0.
uniform float puoli = -1.0;      // -1 vasen pää, +1 oikea pää
uniform float siirto = 0.0;      // m
uniform float palo = 2.5;        // palaneen alueen pituus (ruutua)
uniform float leikkaus = 0.0;    // leikkauskohta (f)
uniform float leikattu = 0.0;    // 1 = pää on leikattu suoraksi kohdasta leikkaus
uniform float patka = 0.0;       // 1 = näytetään vain poisleikattu pala (leikkauksesta katkokseen)
uniform float alku = 0.0;        // pala alkaa aiemmasta leikkauksesta (ruutua katkoksesta), 0 = palaneesta reunasta
uniform float ryppy = 0.0;       // rypistyminen 0..1
uniform float siemen = 0.0;
uniform float valo = 0.0;        // läpi tuleva valo (tarkistus kangasta vasten)
uniform float kohtaus = 0.0;     // ruutujen juokseva numero: vasen ja oikea pää jatkavat samaa kohtausta

uniform float nosto = 0.0;       // nauha irti puristimesta liitoksen kohdalla (m)
uniform float kaanto = 0.0;      // nauhan kierto kulkusuuntansa ympäri (rad), PI = nurin
uniform float vali_a = 0.085;    // kierre on etäisyyksien vali_a ja vali_b välissä liitoksesta (m)
uniform float vali_b = 0.20;

const float JAKO = 0.00762;
const float LEV = 0.016;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float laatikko(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Kuvaruutu: järvimaisema ja kävelevä hahmo, joka siirtyy ruudusta toiseen. p = 0..1 (x poikki filmin, y ylös).
vec3 kuva(vec2 p, float n) {
	vec3 c = mix(vec3(0.93, 0.74, 0.48), vec3(0.45, 0.60, 0.80), smoothstep(0.35, 1.0, p.y));
	c = mix(c, vec3(1.0, 0.92, 0.7), smoothstep(0.075, 0.055, length((p - vec2(0.72, 0.74)) * vec2(1.35, 1.0))));
	float kukkula = 0.47 + 0.07 * sin(p.x * 5.0 + 1.0) + 0.02 * sin(p.x * 21.0);
	if (p.y < kukkula) c = vec3(0.17, 0.27, 0.19);
	if (p.y < 0.36) c = mix(vec3(0.32, 0.47, 0.58), vec3(0.18, 0.28, 0.40), (0.36 - p.y) * 4.0);
	if (p.y < 0.17 + 0.02 * sin(p.x * 9.0)) c = vec3(0.13, 0.17, 0.09);
	float hx = 0.30 + n * 0.012;
	float askel = sin(n * 1.3) * 0.035;
	vec2 q = p - vec2(hx, 0.0);
	float h = min(laatikko(q - vec2(0.0, 0.36), vec2(0.035, 0.095), 0.02), length((q - vec2(0.0, 0.50)) * vec2(1.35, 1.0)) - 0.035);
	h = min(h, laatikko(q - vec2(askel * 0.6, 0.20), vec2(0.014, 0.085), 0.008));
	h = min(h, laatikko(q + vec2(askel * 0.6, -0.20), vec2(0.014, 0.085), 0.008));
	c = mix(vec3(0.09, 0.05, 0.05), c, smoothstep(0.0, 0.012, h));
	return c;
}

void vertex() {
	vec3 s = cross(normalize(TANGENT), normalize(NORMAL));  // leveyssuunta
	float v = (UV.y - 0.5) * LEV;
	float a = kaanto * (1.0 - smoothstep(vali_a, vali_b, abs(UV.x)));
	vec3 n = NORMAL;
	VERTEX += (s * (cos(a) - 1.0) + n * sin(a)) * v;
	NORMAL = n * cos(a) - s * sin(a);
	float r = ryppy * exp(-pow(UV.x / 0.022, 2.0));
	VERTEX.y += r * 0.0032 * (0.5 + 0.5 * sin(UV.x * 900.0 + UV.y * 3.0));
	VERTEX.y += nosto * (1.0 - smoothstep(0.076, 0.17, abs(UV.x)));
}

void fragment() {
	float f = (UV.x - siirto) / JAKO;
	float v = UV.y;
	float d = f * puoli;  // ruutuja katkoksesta filmin sisään päin (d > 0 = filmiä)
	float reuna = 0.35 + 0.9 * kohina(vec2(v * 5.0 + siemen, siemen)) + 0.18 * kohina(vec2(v * 23.0, siemen + 3.0));
	reuna *= 1.0 - 0.45 * smoothstep(0.25, 0.5, abs(v - 0.5));
	float lk = leikkaus * puoli;
	if (patka > 0.5) {
		if (d > lk || d < max(reuna, alku)) discard;
	} else if (leikattu > 0.5) {
		if (d < max(lk, reuna)) discard;
	} else if (d < reuna) {
		discard;
	}
	// Reiät: 1,83 x 1,27 mm, ruutujen rajalla.
	float fr = fract(f) - 0.5;
	vec2 rp = vec2(fr * JAKO, (abs(v - 0.5) * LEV - 0.00615));
	float reika = laatikko(rp, vec2(0.000635, 0.000915), 0.00025);
	if (reika < 0.0) discard;
	float fw = fwidth(v) + 0.004;
	// Kuva-ala 10,26 x 7,49 mm
	float ruutu = floor(f + 0.5);
	vec2 p = vec2((v - 0.5) * LEV / 0.01026 + 0.5, fract(f + 0.5));
	vec3 pohja = vec3(0.045, 0.032, 0.026);
	vec3 c = pohja;
	float sisalla = smoothstep(0.0, fw, p.x) * smoothstep(0.0, fw, 1.0 - p.x) * step(0.045, p.y) * step(p.y, 0.955);
	vec3 k = kuva(vec2(p.x, p.y), ruutu + kohtaus);
	k *= 0.92 + 0.08 * hash(floor(UV * vec2(60000.0, 900.0)));
	c = mix(c, k * (0.36 + 0.9 * valo), sisalla);
	// Reunamerkinnät: himmeät numerot ja viivat
	float merkki = step(0.965, v) * step(0.5, fract(f * 2.5)) * step(0.6, hash(vec2(floor(f * 2.5), 7.0)));
	c = mix(c, vec3(0.55, 0.40, 0.14), merkki * 0.6);
	c = mix(c, vec3(0.32, 0.26, 0.20), smoothstep(0.00022, 0.0, reika) * 0.7);
	// Palanut osa: ruskettunut, kupliva ja reunasta hiiltynyt
	float l = clamp((d - reuna) / max(palo - reuna, 0.2), 0.0, 1.0);
	float kuplat = kohina(vec2(f * 5.0, v * 11.0) + siemen);
	float r1 = 1.0 - smoothstep(0.55, 1.0, l + (kuplat - 0.5) * 0.35);
	c = mix(c, mix(vec3(0.16, 0.075, 0.025), vec3(0.42, 0.23, 0.07), kuplat), r1 * 0.88);
	float hiili = 1.0 - smoothstep(0.10, 0.75, d - reuna + (kuplat - 0.5) * 0.3);
	if (leikattu > 0.5) hiili *= 1.0 - smoothstep(reuna + 0.6, reuna + 0.9, d);
	c = mix(c, vec3(0.012, 0.009, 0.008), hiili);
	ALBEDO = c;
	EMISSION = k * sisalla * valo * (1.0 - r1);
	ROUGHNESS = mix(0.26, 0.85, max(r1, hiili));
	SPECULAR = mix(0.55, 0.2, max(r1 * 0.7, hiili));
	float kup = (kohina(vec2(f * 5.0 + 0.2, v * 11.0) + siemen) - kuplat) * r1;
	NORMAL = normalize(NORMAL + vec3(kup * 1.4, (kohina(vec2(f * 5.0, v * 11.0 + 0.2) + siemen) - kuplat) * r1 * 1.4, 0.0));
}
