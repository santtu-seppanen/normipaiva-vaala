shader_type spatial;
render_mode unshaded;
// Näyttämön kuu (teatterilava.gd kuu): valolaatikon etulevy, johon on maalattu kuun meret. Valaisematon: lamppu on laatikon sisällä,
// joten keskusta on kirkkaampi kuin reuna. Paikalliset metrit levyn keskeltä (lieriön akseli Y).

uniform float sade = 0.55;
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

// Värit on laskettu sRGB:nä: Vulkan ottaa ne lineaarisina, OpenGL (selain) sellaisenaan (docs/kehitys.md).
vec3 ulos(vec3 c) {
	c = clamp(c, vec3(0.0), vec3(1.0));
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 p = lp.xz / sade;
	float r = length(p);
	vec3 col = mix(vec3(1.0, 0.97, 0.8), vec3(0.95, 0.83, 0.52), smoothstep(0.3, 1.0, r));
	float meri = vn(p * 2.3 + 4.0) * 0.6 + vn(p * 5.1 + 1.0) * 0.4;
	col = mix(col, vec3(0.78, 0.71, 0.55), smoothstep(0.5, 0.66, meri) * 0.6);
	for (int i = 0; i < 5; i++) {
		vec2 k = vec2(h21(vec2(float(i), 1.0)), h21(vec2(float(i), 2.0))) * 1.3 - 0.65;
		float kr = 0.05 + 0.07 * h21(vec2(float(i), 3.0));
		float d = length(p - k);
		col = mix(col, vec3(0.99, 0.95, 0.78), (1.0 - smoothstep(0.015, 0.035, abs(d - kr))) * 0.55);
	}
	col *= 1.0 - 0.3 * smoothstep(0.86, 1.0, r);
	ALBEDO = ulos(col);
}
