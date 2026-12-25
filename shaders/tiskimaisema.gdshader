shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Mökin keittiön ikkunasta näkyvä järvi (scripts/tiskipoyta.gd): kesäillan taivas, vastaranta kuusikkoineen, peilityyni vesi, laituri ja
// soutuvene, rantakaislat ja koivu etualalla. UV = 0..1 (v alhaalta ylös), suhde = leveys / korkeus. Värit ovat source_color-uniformeja.

uniform vec4 taivas : source_color = vec4(0.55, 0.71, 0.88, 1.0);
uniform vec4 rusko : source_color = vec4(0.97, 0.86, 0.68, 1.0);
uniform vec4 metsa : source_color = vec4(0.16, 0.24, 0.17, 1.0);
uniform vec4 kaisla : source_color = vec4(0.42, 0.50, 0.22, 1.0);
uniform vec4 lauta : source_color = vec4(0.52, 0.45, 0.36, 1.0);
uniform vec4 tuohi : source_color = vec4(0.90, 0.88, 0.83, 1.0);
uniform float suhde = 1.0;
const float RANTA = 0.50;  // vastarannan vesiraja

float raja(float a, float b) {
	float w = max(fwidth(b), 0.001);
	return smoothstep(a - w, a + w, b);
}

float latvat(float x) {
	float iso = kg_vn(vec3(x * 3.0, 1.0, 0.0)) * 0.055 + 0.055;
	float k = x * 34.0;
	float id = floor(k);
	float kuusi = (1.0 - abs(fract(k) - 0.5) * 2.0) * (0.018 + 0.03 * kg_h(vec3(id, 2.0, 1.0)));
	return iso + kuusi;
}

vec3 taivaalla(vec2 p) {
	float h = clamp((p.y - RANTA) / 0.5, 0.0, 1.0);
	vec3 c = mix(rusko.rgb, taivas.rgb, smoothstep(0.0, 0.75, h));
	float pilvi = kg_fbm(p * vec2(3.0, 11.0) + 4.0);
	return mix(c, mix(rusko.rgb, vec3(1.0), 0.45), 0.6 * smoothstep(0.52, 0.75, pilvi) * smoothstep(0.05, 0.3, h));
}

void fragment() {
	vec2 p = vec2(UV.x * suhde, UV.y);
	vec3 c;
	if (p.y > RANTA) {
		c = taivaalla(p);
		float l = latvat(p.x);
		float kork = p.y - RANTA;
		vec3 kaukana = mix(metsa.rgb, taivas.rgb, 0.42);
		c = mix(c, kaukana, 1.0 - raja(kg_vn(vec3(p.x * 2.0 + 9.0, 3.0, 1.0)) * 0.05 + 0.10, kork));
		c = mix(c, metsa.rgb * (0.8 + 0.5 * kg_vn(vec3(p * vec2(60.0, 40.0), 1.0))), 1.0 - raja(l, kork));
	} else {
		// Vesi: taivas ja metsä peilautuvat, vaakaväreily murtaa kuvan lähempänä rantaa.
		float s = RANTA - p.y;
		float vare = (kg_vn(vec3(p.x * 9.0, s * 90.0, TIME * 0.25)) - 0.5) * (0.02 + 0.10 * s);
		vec2 q = vec2(p.x + vare * 0.4, RANTA + s * 0.9 + vare);
		c = taivaalla(q) * vec3(0.80, 0.86, 0.90);
		c = mix(c, metsa.rgb * 0.75, 1.0 - raja(latvat(q.x), q.y - RANTA));
		c += 0.10 * smoothstep(0.62, 0.8, kg_vn(vec3(p.x * 14.0, s * 130.0, TIME * 0.3))) * smoothstep(0.02, 0.2, s);
		c = mix(c, rusko.rgb, 0.35 * smoothstep(0.012, 0.0, s));
	}
	// Laituri: kapenee kohti järveä, lautojen raot ja tolpat; päässä soutuvene.
	float ly = (p.y - 0.08) / 0.27;
	float kx = mix(0.30, 0.40, ly) * suhde;
	float lw = mix(0.085, 0.030, ly) * suhde;
	if (ly > -0.4 && ly < 1.0) {
		float d = abs(p.x - kx) - lw;
		float syv = 1.0 / (1.08 - clamp(ly, -0.4, 1.0));
		vec3 l = lauta.rgb * (0.8 + 0.35 * kg_h(vec3(floor(syv * 7.0), 3.0, 2.0)));
		l *= 1.0 - 0.5 * smoothstep(0.86, 0.94, fract(syv * 7.0)) * (1.0 - smoothstep(0.7, 0.95, ly));
		c = mix(c, l, 1.0 - raja(0.0, d));
	}
	vec2 v = (p - vec2(0.49 * suhde, 0.315)) / vec2(0.085 * suhde, 0.028);
	float runko = max(abs(v.x) - 1.0 + 0.25 * v.y * v.y, max(v.y - 0.45 - 0.5 * v.x * v.x, -v.y - 1.0 + 0.6 * v.x * v.x));
	c = mix(c, mix(vec3(0.28, 0.13, 0.06), vec3(0.62, 0.36, 0.17), smoothstep(-0.6, 0.5, v.y)), 1.0 - raja(0.0, runko));
	// Rantaheinikko ja kaislat alareunassa.
	float kk = p.x * 46.0;
	float kor = 0.05 + 0.10 * kg_h(vec3(floor(kk), 5.0, 1.0)) * kg_vn(vec3(p.x * 4.0, 7.0, 1.0)) * 1.6;
	float heina = (1.0 - abs(fract(kk + 1.3 * (p.y - 0.05)) - 0.5) * 2.0) * kor + 0.03 + 0.03 * kg_vn(vec3(p.x * 7.0, 2.0, 2.0));
	float polku = smoothstep(0.03, 0.10, abs(p.x - 0.27 * suhde));
	c = mix(c, kaisla.rgb * (0.55 + 3.6 * p.y) * (0.8 + 0.4 * kg_h(vec3(floor(kk), 1.0, 1.0))), 1.0 - raja(heina * mix(0.5, 1.0, polku), p.y));
	// Koivu oikealla: runko mustin viiruin ja riippuva lehvästö.
	float bx = p.x - (0.86 + 0.03 * sin(p.y * 4.0)) * suhde;
	float bw = mix(0.030, 0.020, p.y);
	float viiru = smoothstep(0.62, 0.72, kg_vn(vec3(p.x * 25.0, p.y * 42.0, 4.0)));
	vec3 runkov = tuohi.rgb * (1.0 - 0.45 * smoothstep(-bw, bw, bx)) * (1.0 - 0.8 * viiru);
	c = mix(c, runkov, 1.0 - raja(bw, abs(bx)));
	float leh = kg_fbm(p * vec2(26.0, 15.0)) + 0.35 * kg_vn(vec3(p * 70.0, 2.0));
	float alue = smoothstep(0.62, 1.0, p.y + 0.35 * (p.x / suhde - 0.75) - 0.06 * sin(p.x * 21.0));
	c = mix(c, kaisla.rgb * mix(0.55, 1.25, kg_vn(vec3(p * 48.0, 6.0))), raja(0.98 - 0.85 * alue, leh) * step(0.01, alue));
	ALBEDO = c;
}
