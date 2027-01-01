shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Kotipihan nurmikko (lawn.gd): tupsut tasavälein suorakaiteessa, korren pituus leikkuuruudukosta
// (R = pituus / max_len). Leikattu nurmi on vaaleampaa, joten leikkurin jälki erottuu.

#include "res://shaders/maa.gdshaderinc"

uniform vec2 origin = vec2(0.0);
uniform vec2 size = vec2(1.0);
uniform vec2 pivot = vec2(0.0);  // nurmikon keskipiste maailmassa (origin ja size paikallisessa kehyksessä)
uniform float angle = 0.0;  // paikallisen x-akselin kulma maailmassa
uniform int cols = 1;
uniform float spacing = 0.16;
uniform sampler2D cut : filter_nearest;
uniform float max_len = 0.8;
uniform vec3 long_col : source_color = vec3(0.16, 0.24, 0.09);  // samat värit kuin pohjassa (lawn_ground.gdshader): korsi kasvaa maasta
uniform vec3 cut_col : source_color = vec3(0.32, 0.385, 0.18);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D terrain_h : filter_linear, repeat_disable;  // maaston korkeus (R, metriä)
uniform vec2 terrain_origin = vec2(0.0);
uniform vec2 terrain_cells = vec2(1.0);
uniform float terrain_cell = 5.0;

varying float v_h;
varying float v_len;
varying float v_tint;
varying vec2 v_wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Epätasainen, kulmista pyöristetty reuna: > 0 nurmella, < 0 hiekalla (sama korsille ja pohjalle).
float reuna(vec2 lp, vec2 wp) {
	vec2 q = abs(lp - origin - size * 0.5) - size * 0.5 + 0.5;
	float d = 0.5 - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	return d - 0.16 * textureLod(noise_tex, wp * 0.31, 0.0).r - 0.08 * textureLod(noise_tex, wp * 1.3, 0.0).r;
}

void vertex() {
	vec2 cell = vec2(float(INSTANCE_ID % cols), float(INSTANCE_ID / cols));
	vec2 lp = origin + (cell + vec2(hash(cell), hash(cell + 17.3))) * spacing;
	vec2 wp = pivot + vec2(cos(angle) * lp.x - sin(angle) * lp.y, sin(angle) * lp.x + cos(angle) * lp.y);
	float len = textureLod(cut, (lp - origin) / size, 0.0).r * max_len;
	float h = len * (0.75 + hash(cell + 2.2) * 0.5);
	float ang = hash(cell + 9.7) * 6.2831;
	v_h = VERTEX.y;
	vec3 v = VERTEX;
	v.xz *= 0.7 + hash(cell + 3.3) * 0.6;
	float ca = cos(ang);
	float sa = sin(ang);
	v.xz = vec2(ca * v.x - sa * v.z, sa * v.x + ca * v.z);
	v.y *= h;
	v *= step(0.0, reuna(lp, wp));  // reunan ulkopuoliset tupsut pois
	float w = sin(TIME * 1.6 + wp.x * 0.25 + wp.y * 0.18) * 0.14 + sin(TIME * 3.3 + wp.x * 0.9) * 0.04;
	v.xz += vec2(w, w * 0.6) * v_h * h;
	vec2 tuv = ((wp - terrain_origin) / terrain_cell + 0.5) / terrain_cells;
	float gh = textureLod(terrain_h, tuv, 0.0).r;
	vec3 world = vec3(wp.x, gh, wp.y) + v;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	v_len = len;
	v_wp = wp;
	v_tint = hash(cell + 5.1);
}

void fragment() {
	// Juuri on pohjan värinen ja varjossa, kärki vaaleampi ja kellertävämpi; joka tupsu hieman eri sävyä.
	vec3 col = maa_lineaariseksi(mix(cut_col, long_col, smoothstep(0.05, 0.3, v_len))) * maa_nurmi_kerroin(v_wp);
	col *= mix(vec3(0.75), mix(vec3(1.3, 1.35, 1.1), vec3(1.9, 1.75, 1.2), v_tint), v_h);
	col *= mix(1.0, 1.6, smoothstep(0.05, 0.3, v_len));  // pitkä korsi vaaleampi kuin pohja: muuten varjossa lähes musta
	ALBEDO = maa_ulos(col);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;  // normaali osoittaa ylös: oletuksella (0,5) varjossa oleva ruoho heijasti taivaan sinisenä
	BACKLIGHT = vec3(0.25, 0.3, 0.1);
}
