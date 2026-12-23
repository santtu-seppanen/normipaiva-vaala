shader_type spatial;
// Ampiaisen paperipesä: suomumaiset, aaltoilevat raidat harmaan, kellertävän ja ruskean sävyissä. Kappaleen oma pallo
// (säde 0,5) venytetään solmun skaalalla.

varying vec3 lp;

void vertex() {
	lp = VERTEX;
	float k = atan(VERTEX.z, VERTEX.x);
	VERTEX += NORMAL * 0.018 * abs(sin(VERTEX.y * 26.0 + 0.8 * sin(k * 5.0)));  // päällekkäiset paperikerrokset
}

float h1(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float k = atan(lp.z, lp.x);
	float v = lp.y * 8.3 + 0.26 * sin(k * 5.0) + 0.12 * sin(k * 11.0 + lp.y * 9.0);
	float kerros = floor(v);
	float f = fract(v);
	vec3 c = mix(vec3(0.50, 0.44, 0.35), vec3(0.34, 0.27, 0.19), h1(vec2(kerros, 2.0)));
	float raita = 0.5 + 0.5 * sin(f * 24.0 + 2.0 * h1(vec2(kerros, floor(k * 4.0))));
	c = mix(c, vec3(0.70, 0.64, 0.52), raita * 0.55);
	c *= 0.55 + 0.45 * smoothstep(0.0, 0.18, f);  // varjo kerroksen alla
	c *= 0.92 + 0.16 * h1(floor(vec2(k * 60.0, lp.y * 200.0)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
