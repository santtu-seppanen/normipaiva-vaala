shader_type spatial;
render_mode cull_disabled;
// Vanha työkone (leikkuri_malli.gd): maali, muovi, kumi tai metalli samalla varjostimella. Kohinat lasketaan mallin omista koordinaateista,
// joten kuluma ja lika pysyvät paikoillaan. lohkeama = maali irti siellä täällä, reuna = maali kulunut kuoren kyljistä alumiinille
// (|x| suuri, y olkapään korkeudella), ruoho = kuivunutta silppua alaosissa ja vaakapinnoilla. noki = tulen nokeama alaosa (m mallin
// pohjasta): alta sysimusta, ylempänä nuolaisut ohenevat (pontikkavehkeet.gd tonkka tulella).

uniform vec3 vari : source_color = vec3(0.7, 0.05, 0.04);
uniform vec3 pohja : source_color = vec3(0.42, 0.42, 0.41);
uniform float karheus = 0.42;
uniform float metalli = 0.0;
uniform float lika = 0.4;
uniform float lohkeama = 0.0;
uniform float reuna = 0.0;
uniform float ruoste = 0.0;
uniform float ruoho = 0.0;
uniform float noki = 0.0;

varying vec3 p;
varying vec3 n;

float h(vec3 q) { q = fract(q * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.x + q.y) * q.z); }
float k(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	float a = k(p * 26.0) * 0.55 + k(p * 71.0 + 7.1) * 0.3 + k(p * 190.0 + 3.3) * 0.15;
	float b = k(p * 11.0 + 19.0) * 0.6 + k(p * 43.0 + 5.0) * 0.4;
	vec3 c = vari * (0.9 + 0.2 * a);
	float vaaka = smoothstep(0.35, 0.95, n.y);
	// Maali irti: alta paljas valu. Rajalla ohut tumma reuna.
	float kylki = reuna * smoothstep(0.13, 0.215, abs(p.x)) * smoothstep(0.100, 0.128, p.y) * (1.0 - smoothstep(0.150, 0.176, p.y));
	float m = k(p * 58.0 + 2.7) * 0.6 + k(p * 140.0 + 9.4) * 0.4;
	float laikku = smoothstep(0.35, 0.75, k(p * 9.0 + 61.0));  // kolhut kasautuvat muutamaan kohtaan
	float irti = m + kylki * 0.75 + lohkeama * (0.15 + 0.55 * laikku) - 0.98;
	float paljas = smoothstep(0.0, 0.03, irti);
	c = mix(c, vari * 0.35, smoothstep(-0.05, 0.0, irti) * step(0.001, reuna + lohkeama));
	c = mix(c, pohja * (0.75 + 0.5 * a), paljas);
	// Öljyinen pöly koloissa, tomu vaakapinnoilla.
	float g = smoothstep(0.66 - 0.28 * lika, 0.95, b * 0.75 + a * 0.35 + 0.08 * (1.0 - n.y)) * lika;
	c = mix(c, vec3(0.020, 0.016, 0.011), g * 0.75);
	float poly = vaaka * lika * 0.20 * (0.4 + a);
	c = mix(c, vec3(0.20, 0.17, 0.12), poly);
	float r = smoothstep(0.72 - 0.42 * ruoste, 0.92 - 0.3 * ruoste, a * 0.6 + b * 0.5) * step(0.001, ruoste);
	c = mix(c, mix(vec3(0.055, 0.018, 0.007), vec3(0.19, 0.075, 0.026), a), r);
	// Ruohosilppu: lyhyitä viiruja alhaalla ja vaakapinnoilla.
	float s = k(vec3(p.x * 520.0 + p.z * 300.0, p.y * 420.0, p.z * 170.0 - p.x * 90.0));
	float paikka = ruoho * max((1.0 - smoothstep(0.045, 0.110, p.y)) * 0.8, vaaka * smoothstep(0.52, 0.75, k(p * 17.0 + 41.0)) * 0.55);
	float silppu = smoothstep(1.02 - 0.62 * paikka, 1.06 - 0.62 * paikka, s * 0.7 + a * 0.4) * step(0.001, paikka);
	c = mix(c, mix(vec3(0.055, 0.085, 0.018), vec3(0.17, 0.15, 0.05), k(p * 33.0 + 11.0)), silppu * 0.9);
	// Noki: liekin nuolaisut nousevat kylkeä pitkin eri korkeuksille, ja reunassa ruskea terva.
	float nuoli = k(vec3(p.x * 13.0, p.y * 2.2, p.z * 13.0)) * 0.65 + k(vec3(p.x * 34.0, p.y * 6.0, p.z * 34.0) + 4.0) * 0.35;
	float nk = step(0.001, noki) * smoothstep(-0.10, 0.12, noki * (0.05 + 1.35 * nuoli) - p.y + (a - 0.5) * 0.08);
	c = mix(c, vec3(0.075, 0.045, 0.024), smoothstep(0.02, 0.45, nk) * 0.8);
	c = mix(c, vec3(0.022, 0.020, 0.018) * (0.4 + 1.3 * a), smoothstep(0.25, 0.95, nk) * (0.80 + 0.20 * b));
	ALBEDO = c;
	METALLIC = mix(metalli, 0.55, paljas) * (1.0 - g) * (1.0 - r) * (1.0 - silppu) * (1.0 - poly) * (1.0 - nk);
	ROUGHNESS = clamp(mix(mix(karheus, 0.55, paljas) + (a - 0.5) * 0.2, 0.92, max(max(max(max(g * 0.7, r), silppu), poly * 1.6), nk)), 0.12, 1.0);
	SPECULAR = 0.45;
}
