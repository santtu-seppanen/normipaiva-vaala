shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Veikkauksen kuponki (lotto_esineet.gd arkki): SubViewportin kuva ohuella kartongilla. ryppy 0..1 rypistää arkin palloksi kohtaan pallo
// (arkin kehyksessä), notko taivuttaa ilmassa pidettyä arkkia ja kohotus nostaa oikeaa laitaa (sormet mahtuvat alle).
uniform sampler2D kuva : source_color, filter_linear, repeat_disable;
uniform vec2 koko = vec2(0.22, 0.107);
uniform float ryppy = 0.0;
uniform vec3 pallo = vec3(0.0, 0.02, 0.0);
uniform float sade = 0.019;
uniform float siemen = 0.0;
uniform float notko = 0.0;
uniform float kohotus = 0.0;

varying vec2 lp;
varying float vr;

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
	lp = VERTEX.xz;
	float s = VERTEX.x / koko.x * 2.0;
	float o = clamp((s - 0.35) / 0.65, 0.0, 1.0);
	VERTEX.y += -notko * s * s + kohotus * o * o;
	NORMAL = normalize(vec3(notko * 4.0 * s / koko.x - kohotus * 2.0 * o / 0.65 * 2.0 / koko.x, 1.0, 0.0));
	vr = 0.0;
	if (ryppy > 0.0) {
		vec2 g = lp * 95.0 + siemen * 7.3;
		// Laidat vetäytyvät ensin, keskellä paperi poimuttuu käden alle
		float d = length(lp - pallo.xz) / 0.16;
		float u = smoothstep(0.0, 1.0, clamp(ryppy * 1.5 - 0.5 * (1.0 - clamp(d, 0.0, 1.0)), 0.0, 1.0));
		float pit = (lp.x / koko.x + 0.5) * 9.5 + vn(g * 0.5) * 1.6 + siemen;
		float lev = (lp.y / koko.y) * 2.6 + (vn(g * 0.6 + 11.0) - 0.5) * 1.3;
		float r = sade * (0.70 + 0.42 * vn(g * 0.9 + 3.0) + 0.16 * vn(g * 2.3));
		vec3 k = pallo + r * vec3(cos(pit) * cos(lev), sin(lev), sin(pit) * cos(lev));
		vec3 poimu = VERTEX + vec3(0.0, abs(vn(g * 0.8) - 0.5) * 0.045 * u, 0.0);
		VERTEX = mix(poimu, k, u * u);
		vr = u;
	}
}

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 c = vec3(0.0);
	vec2 px = vec2(textureSize(kuva, 0));
	if (max(length(dx * px), length(dy * px)) < 1.1) {
		c = texture(kuva, UV).rgb;
	} else {
		for (int i = 0; i < 4; i++) {
			for (int j = 0; j < 4; j++) {
				c += texture(kuva, UV + dx * ((float(i) + 0.5) / 4.0 - 0.5) + dy * ((float(j) + 0.5) / 4.0 - 0.5)).rgb;
			}
		}
		c /= 16.0;
	}
	float k = vn(lp * 900.0) * 0.6 + vn(lp * vec2(260.0, 2100.0)) * 0.4;
	if (vr > 0.02) {
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));  // taitokset särmikkäiksi
		NORMAL = n.z < 0.0 ? -n : n;
		if (!FRONT_FACING) {
			c = mix(vec3(0.90, 0.89, 0.85), c, 0.12);
		}
		c *= 1.0 - 0.10 * vr;
	} else if (!FRONT_FACING) {
		c = mix(vec3(0.90, 0.89, 0.85), c, 0.10);  // painatus kuultaa läpi
	}
	ALBEDO = c * (1.0 + 0.05 * (k - 0.5));
	ROUGHNESS = 0.86;
	SPECULAR = 0.3;
}
