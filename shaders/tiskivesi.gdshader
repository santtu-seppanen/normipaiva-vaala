shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
#include "res://shaders/kangas.gdshaderinc"
// Tiskivesi altaassa (scripts/tiskipoyta.gd): samea lämmin vesi, pieni väreily, ohut kuplakalvo reunoilla ja rasvarenkaita.
// UV = paikka altaassa (m, origo keskellä), puoli = altaan puolimitat vesirajassa. Värit ovat source_color-uniformeja.

uniform vec4 vesi : source_color = vec4(0.29, 0.45, 0.50, 1.0);
uniform vec4 vaahto : source_color = vec4(0.95, 0.96, 0.95, 1.0);
uniform vec2 puoli = vec2(0.247, 0.187);

// Kuplaverkko: etäisyys lähimmän ja toiseksi lähimmän solun keskipisteestä.
vec2 kuplat(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(kg_h(vec3(i + g, 1.0)), kg_h(vec3(i + g, 7.0)));
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec2(a, b - a);
}

void fragment() {
	vec2 p = UV;
	float t = TIME;
	float reuna = -kg_laatikko(p, puoli);
	float aalto = kg_vn(vec3(p * 26.0 + vec2(t * 0.35, t * 0.2), t * 0.4)) + 0.5 * kg_vn(vec3(p * 61.0 - vec2(t * 0.3, -t * 0.5), t * 0.6));
	// Kuplakalvo kertyy reunoille ja lauttoina keskelle, ajelehtii hitaasti.
	vec2 q = p + 0.006 * vec2(sin(t * 0.23 + p.y * 9.0), cos(t * 0.19 + p.x * 8.0));
	float lautta = kg_fbm(q * 13.0 + 3.0);
	float kalvo = smoothstep(0.50, 0.66, lautta + 0.42 * (1.0 - smoothstep(0.0, 0.055, reuna)) - 0.10);
	vec2 k1 = kuplat(q * 150.0);
	vec2 k2 = kuplat(q * 330.0 + 7.0);
	float px = fwidth(p.x) + fwidth(p.y);
	float verkko = max(1.0 - smoothstep(0.03, 0.16, k1.y), 0.7 * (1.0 - smoothstep(0.03, 0.22, k2.y)));
	verkko = mix(verkko, 0.45, smoothstep(0.002, 0.006, px));
	float kiilto = smoothstep(0.22, 0.05, length(k1.x)) * 0.35;
	float v = kalvo * clamp(0.38 + 0.34 * verkko + 0.5 * kiilto + 0.25 * lautta, 0.0, 1.0);
	vec3 c = mix(vesi.rgb * (0.85 + 0.25 * lautta), vaahto.rgb, v);
	// Vesiraja: tumma kaistale seinän heijastuksesta.
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.012, reuna) + kalvo * 0.5);
	NORMAL = kg_kohouma(NORMAL, VERTEX, 0.0016 * aalto * (1.0 - v) + 0.0016 * kalvo * verkko);
	ALBEDO = c;
	ALPHA = mix(0.62, 0.95, v);
	ROUGHNESS = mix(0.05, 0.4, v);
	SPECULAR = 0.6;
}
