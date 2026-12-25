shader_type spatial;
render_mode diffuse_burley;
// Ukkospelti (teatterilava.gd): kuumasinkitty ohut levy, jossa sinkin kukkakuvio, kädenjäljet alhaalla, hankautuneet taitokset ja
// valumajäljet. Esikuva: Wikimedia Commons "Kovový plát.jpg" (teatterin ukkoslevy telineessä).

uniform vec3 vari : source_color = vec3(0.62, 0.65, 0.68);
varying vec3 lp;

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
	lp = VERTEX;
}

void fragment() {
	vec2 p = lp.zy;
	vec2 q = p * 36.0;
	vec2 i = floor(q);
	float d1 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 k = c + vec2(h21(c), h21(c + 5.3));
			float d = distance(q, k);
			if (d < d1) { d1 = d; id = h21(c + 1.9); }
		}
	}
	float lahi = 1.0 - smoothstep(0.3, 1.0, fwidth(q.x) + fwidth(q.y));
	float kukka = mix(0.5, id, lahi);
	float valuma = vn(vec2(p.x * 17.0, p.y * 0.8));
	float kasi = smoothstep(0.35, 0.75, vn(p * 5.0)) * smoothstep(-0.5, -1.05, p.y);
	vec3 col = vari * (0.9 + 0.15 * kukka) * (0.9 + 0.16 * valuma);
	col *= 1.0 - 0.22 * kasi;
	ALBEDO = col;
	METALLIC = 0.45;
	ROUGHNESS = clamp(0.34 + 0.12 * kukka + 0.2 * kasi, 0.0, 1.0);
}
