shader_type spatial;
render_mode cull_disabled;
// Pärekorin punos: leveät päreet ristiin korin kyljessä (kulma ja korkeus) ja pohjassa/kannessa (xz).

uniform vec3 vari : source_color = vec3(0.62, 0.46, 0.27);
uniform float pare = 0.034;   // päreen leveys (m)
uniform float sade = 0.22;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

float h1(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float kylki = step(abs(ln.y), 0.75);
	float n = floor(6.2832 * sade / pare);
	n -= mod(n, 2.0);
	vec2 uv = mix(lp.xz / pare, vec2((atan(lp.x, lp.z) / 6.2832 + 0.5) * n, lp.y / pare), kylki);
	vec2 solu = floor(uv);
	vec2 f = fract(uv);
	float paalla = mod(solu.x + solu.y, 2.0);
	vec2 q = mix(f, f.yx, paalla);         // q.x = päreen poikki, q.y = pituus
	float nimi = mix(solu.x, solu.y + 77.0, paalla);
	float reuna = smoothstep(0.0, 0.07, q.x) * smoothstep(1.0, 0.93, q.x);
	float kaari = 0.62 + 0.38 * sin(q.y * 3.1416);
	float syy = 0.88 + 0.12 * sin(q.x * 38.0 + h1(vec2(nimi, 3.0)) * 9.0 + sin(q.y * 2.0 + nimi) * 1.5);
	float lev = length(fwidth(uv));
	float k = mix(reuna * kaari, 0.72, smoothstep(0.4, 1.1, lev));
	ALBEDO = vari * (0.78 + 0.36 * h1(vec2(nimi, paalla))) * syy * mix(0.25, 1.0, k);
	ROUGHNESS = 0.75;
}
