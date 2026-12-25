shader_type spatial;
#include "res://shaders/kangas.gdshaderinc"
// Mökin keittiön välitila ja seinä tiskialtaan takana (scripts/tiskipoyta.gd): 10 cm lasitetut laatat saumoineen työtasosta korkeuteen
// raja, harvakseltaan käsin maalattuja kissankellolaattoja, ja ylempänä valkoiseksi maalattu paneeli. Kuvio lasketaan paikasta
// (m, y = 0 työtason pinta). Värit ovat source_color-uniformeja, joten erillistä sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform vec4 laatta : source_color = vec4(0.93, 0.91, 0.85, 1.0);
uniform vec4 sauma : source_color = vec4(0.62, 0.59, 0.53, 1.0);
uniform vec4 sini : source_color = vec4(0.25, 0.38, 0.66, 1.0);
uniform vec4 vihrea : source_color = vec4(0.30, 0.44, 0.24, 1.0);
uniform vec4 paneeli : source_color = vec4(0.90, 0.89, 0.83, 1.0);
uniform float raja = 0.5;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

// Terälehti tai lehti: soikio kärjessä p kohti (kulma a, pituus l, leveys w).
float lehti(vec2 p, vec2 o, float a, float l, float w) {
	vec2 q = p - o;
	q = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
	float t = clamp(q.x / l, 0.0, 1.0);
	return abs(q.y) - w * sqrt(t) * sqrt(max(1.0 - t, 0.0)) * 2.0 + (q.x < 0.0 || q.x > l ? 0.01 : 0.0);
}

float peitto(float d) {
	float w = max(fwidth(d), 0.0002);
	return 1.0 - smoothstep(-w * 0.5, w * 0.5, d);
}

void fragment() {
	vec2 p = lp.xy;
	vec3 c;
	float korko = 0.0;
	float px = max(fwidth(p.x), fwidth(p.y));
	float lahella = 1.0 - smoothstep(0.0012, 0.004, px);
	if (p.y < raja) {
		vec2 q = p / 0.1;
		vec2 id = floor(q);
		vec2 f = (fract(q) - 0.5) * 0.1;
		float r1 = kg_h(vec3(id, 1.0));
		float r2 = kg_h(vec3(id, 5.0));
		float d = kg_laatikko(f, vec2(0.0484 - 0.002)) - 0.002;  // laatan reuna, pyöristetyt kulmat
		float las = 1.0 - smoothstep(-0.0002 - px * 0.5, 0.0002 + px * 0.5, d);
		vec3 l = laatta.rgb * (0.94 + 0.08 * r1) * mix(vec3(1.0), vec3(1.02, 1.0, 0.95), r2);
		l *= 0.985 + 0.03 * kg_vn(vec3(p * 60.0, 2.0));
		// Kissankellolaatta: varsi, kolme kelloa ja lehtiä siveltimenvedoin.
		if (mod(id.x * 3.0 + id.y * 5.0 + 80.0, 17.0) == 4.0) {
			vec2 k = f + 0.0008 * vec2(kg_vn(vec3(p * 220.0, 1.0)) - 0.5, kg_vn(vec3(p * 220.0, 9.0)) - 0.5);
			k.x *= r1 > 0.5 ? 1.0 : -1.0;
			float vars = min(abs(k.x + 0.002 - 0.006 * sin(k.y * 40.0)) - 0.0007 + (k.y > 0.018 || k.y < -0.032 ? 1.0 : 0.0),
				min(lehti(k, vec2(0.002, 0.000), 0.75, 0.020, 0.0007), lehti(k, vec2(-0.004, -0.010), 2.3, 0.018, 0.0007)));
			float leh = min(lehti(k, vec2(-0.004, -0.028), 0.5, 0.024, 0.0028), lehti(k, vec2(-0.004, -0.026), 2.6, 0.024, 0.0028));
			l = mix(l, vihrea.rgb, 0.85 * peitto(min(vars, leh)));
			float kel = 1.0;
			for (int i = 0; i < 3; i++) {
				vec2 o = i == 0 ? vec2(0.003, 0.021) : (i == 1 ? vec2(0.017, 0.013) : vec2(-0.017, 0.003));
				float a0 = i == 0 ? 1.57 : (i == 1 ? 0.5 : 2.7);
				for (int j = -1; j <= 1; j++) {
					kel = min(kel, lehti(k, o, a0 + float(j) * 0.55, 0.016, 0.0036));
				}
			}
			float sivel = 0.75 + 0.5 * kg_vn(vec3(k * vec2(500.0, 160.0), 3.0));
			l = mix(l, sini.rgb * sivel, 0.9 * peitto(kel));
		}
		// Sauma: rasvaa ja kosteutta tason rajassa, hiushalkeama harvassa laatassa.
		vec3 s = sauma.rgb * (0.85 + 0.3 * kg_vn(vec3(p * 90.0, 4.0))) * mix(0.72, 1.0, smoothstep(0.0, 0.06, p.y));
		if (r2 > 0.93) {
			float h = abs(f.x * 0.8 + f.y * 0.6 + 0.006 * (kg_vn(vec3(p * 90.0, 8.0)) - 0.5));
			l *= 1.0 - 0.35 * kg_viiva(h, 0.0002) * lahella;
		}
		c = mix(s, l, las);
		korko = 0.0016 * smoothstep(0.0, 0.0035, -d) + 0.00025 * kg_vn(vec3(p * 38.0, r1 * 9.0));
		ROUGHNESS = mix(0.9, 0.14 + 0.08 * r1, las);
		SPECULAR = mix(0.2, 0.55, las);
		// Roiskeiden kuivuneet jäljet hanan takana.
		float lika = smoothstep(0.35, 0.0, length((p - vec2(0.0, 0.05)) * vec2(1.0, 1.7)));
		ROUGHNESS += 0.25 * lika * smoothstep(0.62, 0.7, kg_vn(vec3(p * vec2(120.0, 60.0), 6.0))) * las;
	} else {
		float x = p.x / 0.095;
		float lauta = floor(x);
		float f = (fract(x) - 0.5) * 0.095;
		float ura = abs(abs(f) - 0.0475);
		float u = 1.0 - smoothstep(0.0018, 0.0018 + max(px, 0.0008), ura);
		float h = kg_h(vec3(lauta, 3.0, 1.0));
		c = paneeli.rgb * (0.95 + 0.06 * h) * (0.97 + 0.05 * kg_vn(vec3(p.x * 150.0, p.y * 6.0, h * 7.0)));
		c *= 1.0 - 0.55 * u;
		korko = -0.0035 * (1.0 - smoothstep(0.0, 0.005, ura)) + 0.0003 * kg_vn(vec3(p.x * 240.0, p.y * 9.0, 2.0));
		ROUGHNESS = 0.55;
		SPECULAR = 0.35;
	}
	NORMAL = kg_kohouma(NORMAL, VERTEX, korko * lahella);
	ALBEDO = c;
}
