shader_type spatial;
render_mode diffuse_burley;
// Näyttämön hamppuköysi (teatterilava.gd): kolmisäikeinen kierre. tapa 0 = suora köysi lieriönä (akseli Y), säikeet kiertyvät akselin
// ympäri; 1 = vyyhti ja solmut, joissa kierre on viistoraitoina. Kaukana kierre häipyy keskiväriin (fwidth).

uniform vec3 vari : source_color = vec3(0.74, 0.63, 0.43);
uniform int tapa = 0;
uniform float nousu = 0.075;   // kierteen nousu (m)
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
	float u = tapa == 0 ? atan(lp.z, lp.x) / TAU * 3.0 + lp.y / nousu * 3.0 : (lp.y + lp.x * 0.8 + lp.z * 0.6) / nousu * 3.0;
	float dy = length(vec2(fwidth(lp.y), tapa == 0 ? 0.0 : fwidth(lp.x)));
	float d = 1.0 - smoothstep(0.3, 1.0, dy / nousu * 3.0);
	float f = fract(u);
	float saie = mix(0.8, 0.42 + 0.62 * sin(f * PI), d);
	float kuitu = mix(0.5, vn(vec2(u * 9.0, lp.y * 90.0)), d);
	ALBEDO = vari * saie * (0.86 + 0.26 * kuitu) * (0.9 + 0.16 * vn(vec2(lp.y * 1.7, 3.0)));
	ROUGHNESS = 0.97;
}
