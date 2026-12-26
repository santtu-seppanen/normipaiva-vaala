shader_type canvas_item;
render_mode blend_mul;
// Lyijykynän jälki paperille (eu_paperit.gd): grafiitti tarttuu paperin kuidun harjoihin, joten viiva on rakeinen. Piirtäjä antaa
// viivan värin ja alfassa painon. Kerrotaan paperin päälle.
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

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float k = vn(p * 0.62) * 0.55 + vn(p * vec2(0.21, 1.10)) * 0.45;
	float a = COLOR.a * smoothstep(0.05, 0.62, k + COLOR.a * 0.42);
	COLOR = vec4(mix(vec3(1.0), COLOR.rgb, clamp(a, 0.0, 1.0)), 1.0);
}
