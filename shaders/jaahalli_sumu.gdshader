shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Kylmän jään yllä leijuva sumulautta (scripts/jaahalli_game.gd _build_mist): neljä päällekkäistä tasoa, joissa reunat repeilevät
// kohinan mukaan. Peittävyys keskellä on sama kuin pelissä ennenkin (0,64 tasoa kohti), sillä sumu on tarkoituksella näköeste.

uniform vec3 vari : source_color = vec3(0.93, 0.95, 0.97);
uniform float peitto = 0.64;
varying vec3 paikka;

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

void vertex() {
	paikka = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	vec2 k = q * 2.6 + vec2(floor(paikka.y * 10.0) * 7.3, 0.0) + vec2(TIME * 0.05, TIME * 0.03);
	float n = vn(k) * 0.55 + vn(k * 2.3 + 9.0) * 0.3 + vn(k * 5.1) * 0.15;
	float reuna = 1.0 - smoothstep(0.1, 1.0, length(q) + (n - 0.5) * 0.9 * smoothstep(0.1, 0.6, length(q)));
	reuna *= 1.0 - smoothstep(0.85, 1.0, length(q));
	ALBEDO = vari;
	ALPHA = peitto * reuna * (0.55 + 0.75 * n);
}
