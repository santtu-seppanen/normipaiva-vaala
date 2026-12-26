shader_type spatial;
render_mode diffuse_burley;
// Kirkon käytävämatto: laji 0 = punainen neulehuopa (Vaala), laji 1 = kudottu kalanruotomatto raitareunoin (Paltaniemi). Nukka ja kudos
// suodatetaan pikselin koon mukaan, ettei pitkä matto väreile. puoli = maton puolikkaat (x, z), reunanauha niiden mukaan.

uniform vec3 v1 : source_color = vec3(0.62, 0.12, 0.07);
uniform vec3 v2 : source_color = vec3(0.46, 0.07, 0.05);
uniform vec3 reuna : source_color = vec3(0.4, 0.07, 0.05);
uniform int laji = 0;
uniform vec2 puoli = vec2(0.9, 9.0);
uniform float ruoto = 0.055;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX + ofs;
}

void fragment() {
	vec2 uv = lp.xz;
	vec2 d = max(fwidth(uv), vec2(0.00001));
	float dm = max(d.x, d.y);
	vec3 col;
	if (laji == 0) {
		float nuk = mix(0.5, vn(uv * 260.0), 1.0 - smoothstep(0.25, 0.9, dm * 260.0));
		float kuitu = mix(0.5, vn(uv * vec2(70.0, 90.0)), 1.0 - smoothstep(0.25, 0.9, dm * 90.0));
		float laikku = vn(uv * 2.3) * 0.6 + vn(uv * 8.0) * 0.4;
		col = mix(v2, v1, clamp(0.35 + 0.5 * nuk * kuitu * 2.0 + 0.3 * (laikku - 0.5), 0.0, 1.0));
	} else {
		float f = uv.x / ruoto;
		float k = floor(f);
		float suunta = mod(k, 2.0) < 0.5 ? 1.0 : -1.0;
		float jana = (uv.y + suunta * (f - k) * ruoto) / 0.026;
		float w = (d.y + d.x) / 0.026;
		float r = sauma(jana, 0.5, w);
		float selka = sauma(f + 0.04, 0.08, d.x / ruoto);
		col = mix(v1, v2, r);
		col *= 1.0 - 0.18 * selka;
		col *= 0.92 + 0.16 * mix(0.5, vn(uv * vec2(180.0, 320.0)), 1.0 - smoothstep(0.25, 0.9, dm * 320.0));
	}
	// Reunanauhat ja kulunut keskiväylä.
	float e = puoli.x - abs(uv.x);
	if (laji == 1) {
		float nauha = 1.0 - smoothstep(0.085 - d.x, 0.085 + d.x, e);
		float raita = smoothstep(0.03 - d.x, 0.03 + d.x, e) * (1.0 - smoothstep(0.05 - d.x, 0.05 + d.x, e));
		col = mix(col, mix(reuna, vec3(0.62, 0.46, 0.2), raita), nauha);
	} else {
		col = mix(col, reuna, 1.0 - smoothstep(0.022 - d.x, 0.022 + d.x, e));
	}
	col *= 1.0 + 0.07 * (1.0 - smoothstep(0.1, 0.5, abs(uv.x))) * vn(uv * vec2(3.0, 1.1));
	ALBEDO = col;
	ROUGHNESS = 0.97;
	SPECULAR = 0.12;
}
