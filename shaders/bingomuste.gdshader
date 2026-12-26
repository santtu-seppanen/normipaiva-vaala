shader_type canvas_item;
render_mode blend_mul;
// Bingotussin leima: huopakärjen pyöreä läikkä, tummempi reuna ja paperin kuitu. Piirtäjä antaa väreissä: r = siemen, g = leviäminen
// 0..1, b = musteen määrä. Kerrotaan paperin päälle, joten numero näkyy läpi.
uniform vec4 muste : source_color = vec4(0.88, 0.10, 0.24, 1.0);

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
	float siemen = COLOR.r * 97.0;
	float levi = COLOR.g;
	float maara = COLOR.b;
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 s = p / max(r, 0.001);
	float reuna = 0.84 + 0.05 * (vn(s * 1.6 + siemen) - 0.5) + 0.035 * (vn(s * 6.0 + siemen * 3.0) - 0.5);
	reuna *= mix(0.84, 1.0, levi);
	float sis = 1.0 - smoothstep(reuna - 0.05, reuna + 0.015, r);
	float rengas = smoothstep(reuna - 0.20, reuna - 0.04, r);
	float kuitu = vn(p * 8.0 + siemen) * 0.55 + vn(p * vec2(17.0, 29.0) + siemen * 2.0) * 0.45;
	float tih = (0.70 + 0.26 * rengas + 0.34 * (kuitu - 0.5)) * maara;
	// Pari pientä roisketta reunan ulkopuolella
	for (int i = 0; i < 3; i++) {
		float a = h21(vec2(siemen, float(i) + 1.0)) * TAU;
		float d = 0.88 + 0.08 * h21(vec2(siemen + 3.0, float(i)));
		float k = 0.012 + 0.02 * h21(vec2(siemen + 7.0, float(i)));
		sis = max(sis, 1.0 - smoothstep(k - 0.008, k + 0.006, length(p - vec2(cos(a), sin(a)) * d)));
	}
	COLOR = vec4(mix(vec3(1.0), muste.rgb, clamp(tih * sis, 0.0, 1.0)), 1.0);
}
