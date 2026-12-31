shader_type spatial;
// Tiilikuviopeltikatto: tummat pellit, pystyuurat ja porrastetut vaakarivit.

#include "res://shaders/pinnat.gdshaderinc"

uniform vec3 color : source_color = vec3(0.07, 0.07, 0.08);
uniform float row = 0.35;
uniform float groove = 0.18;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 q = vec2(lpos.x / groove, lpos.z / row);
	vec2 w = fwidth(q);
	float lahi = 1.0 - smoothstep(0.12, 0.45, max(w.x, w.y));
	float r = fract(q.y);
	float aalto = q.x * 6.2831;
	float k = texture(pinta_tex, lpos.xz * 0.35).a;  // haalistunut maali
	ALBEDO = color * mix(0.9, (smoothstep(0.0, 0.12, r) * 0.25 + 0.75) * (0.86 + 0.14 * sin(aalto)), lahi) * pinta_kerroin(k, 0.5);
	METALLIC = 0.2;
	ROUGHNESS = 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(-cos(aalto) * 0.26 * lahi, 0.0, 0.0, 0.0)).xyz);
}
