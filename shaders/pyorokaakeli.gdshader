shader_type spatial;
render_mode diffuse_burley;
// Pyöreän kaakeliuunin lasitetut kaakelit (kartanosali.gd): sarakkeet kehän ympäri, rivit korkeussuunnassa, sauma ja kaakelin
// pyöristetty reuna, kaakelien pienet sävyerot. Pystyakseli on kappaleen Y.
uniform vec4 vari : source_color = vec4(0.93, 0.93, 0.89, 1.0);
uniform vec4 sauma : source_color = vec4(0.55, 0.53, 0.48, 1.0);
uniform float sarakkeita = 16.0;
uniform float rivi = 0.24;
uniform float y0 = 0.0;
varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 col = vari.rgb;
	float kiilto = 1.0;
	if (abs(ln.y) < 0.6) {
		float r = length(lp.xz);
		vec2 t = vec2((atan(lp.x, lp.z) / TAU + 0.5) * sarakkeita, (lp.y - y0) / rivi);
		vec2 id = floor(t);
		vec2 f = fract(t);
		float e = min(min(f.x, 1.0 - f.x) * TAU * r / sarakkeita, min(f.y, 1.0 - f.y) * rivi);
		col *= 0.94 + 0.08 * h21(id * 1.7 + 3.0);
		col *= mix(0.9, 1.0, smoothstep(0.003, 0.016, e));
		kiilto = smoothstep(0.0015, 0.004, e);
		col = mix(sauma.rgb, col, kiilto);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.8, 0.16, kiilto);
	SPECULAR = 0.6;
}
