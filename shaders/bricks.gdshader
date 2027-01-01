shader_type spatial;
// Punatiiliseinä: tiilirivit limitettynä, laastisaumat ja tiilikohtainen sävyvaihtelu.
// Koordinaatit maailmasta seinän suunnan mukaan, joten tiilet eivät veny.

#include "res://shaders/pinnat.gdshaderinc"

uniform vec3 brick : source_color = vec3(0.6, 0.26, 0.17);
uniform vec3 mortar : source_color = vec3(0.72, 0.7, 0.66);
uniform float brick_w = 0.26;
uniform float brick_h = 0.075;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float u = abs(wnrm.x) > abs(wnrm.z) ? wpos.z : wpos.x;
	vec2 p = vec2(u / brick_w, wpos.y / brick_h);
	vec2 w = max(fwidth(p), vec2(0.0001));
	p.x += mod(floor(p.y), 2.0) * 0.5;
	// Saumat peittävät kuvapisteestä oman osuutensa ja sävyvaihtelu häipyy kaukana: saumat eivät katkeile eikä synny moiréa.
	float joint = clamp(pinta_rako(p.x, 0.045, w.x) + pinta_rako(p.y, 0.14, w.y), 0.0, 1.0);
	float detail = 1.0 - smoothstep(0.25, 0.8, max(w.x, w.y));
	float tone = pinta_haja(floor(p)) * 0.34 - 0.15;
	float rae = texture(pinta_tex, vec2(u, wpos.y) * 1.1).g;
	vec3 col = mix(brick * (1.0 + tone), mortar, joint);
	ALBEDO = mix(mix(brick, mortar, 0.18), col, detail) * pinta_kerroin(rae, 0.9);
	ROUGHNESS = 0.92;
	// Tiilen ylä- ja alareuna ottavat valon ja varjon.
	float f = fract(p.y);
	float k = (smoothstep(0.88, 1.0, f) - (1.0 - smoothstep(0.14, 0.26, f)) * step(0.14, f)) * (1.0 - smoothstep(0.1, 0.3, w.y)) * 0.35;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, k, 0.0, 0.0)).xyz);
}
