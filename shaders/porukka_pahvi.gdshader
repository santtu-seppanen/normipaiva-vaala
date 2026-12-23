shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Sandels-laatikon aaltopahvi (scripts/porukan_varusteet.gd): painatus UV-kartasta, kulmien kulumat (COLOR.r = kuluma) ja
// sisäpuolen ruskea pahvi (COLOR.g = 1), jossa aallot kuultavat läpi, ja pimeä sisus (COLOR.b = 1).
uniform sampler2D painatus : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float pohja = -0.205;   // laatikon alareunan korkeus mallissa (m)
uniform float kosteus = 0.8;     // alareunan tummuma 0..1
uniform vec2 kosteusraja = vec2(0.075, 0.0);   // tummuma alkaa ja on täysi (m alareunasta)
varying vec3 op;

void vertex() {
	op = VERTEX;
}

void fragment() {
	vec3 ruskea = vec3(0.40, 0.27, 0.145) * (0.85 + 0.25 * kg_vn(op * 60.0));
	float lahella = 1.0 - smoothstep(0.0004, 0.0016, fwidth(op.x) + fwidth(op.y) + fwidth(op.z));
	float aalto = sin((op.x + op.z) * 6.28318 / 0.0062);
	vec3 c = texture(painatus, UV).rgb;
	c *= 0.93 + 0.10 * kg_vn(op * 34.0);
	// Kosteuden tummentama alareuna ja hierretyt kulmat.
	float marka = smoothstep(pohja + kosteusraja.x, pohja + kosteusraja.y, op.y + 0.05 * (kg_vn(op * 30.0) - 0.5));
	c = mix(c, c * vec3(0.80, 0.70, 0.56), marka * kosteus);
	c *= 1.0 - 0.25 * step(0.02, kosteusraja.y) * kosteus * smoothstep(0.0, 0.25, marka) * smoothstep(0.6, 0.25, marka);  // kuivuneen veden raja
	float kul = COLOR.r * (0.45 + 0.9 * kg_vn(op * 210.0));
	c = mix(c, ruskea * 1.25, smoothstep(0.55, 0.85, kul));
	c = mix(c, ruskea * (1.0 + 0.10 * aalto * lahella), step(0.5, COLOR.g));
	ALBEDO = c * (1.0 - 0.94 * COLOR.b);
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	NORMAL = kg_kohouma(NORMAL, VERTEX, (0.00018 * aalto + 0.0008 * kg_vn(op * 45.0)) * mix(0.35, 1.0, lahella));
}
