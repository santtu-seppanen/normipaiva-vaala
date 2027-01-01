shader_type spatial;
// Marjakasa (mustikat, puolukat) loivan kummun pinnassa: tiiviisti pakatut pallot lasketaan varjostimessa mallin xz-tasossa,
// joten tuhannet marjat maksavat yhden pinnan. Kaukaa pallot häipyvät tasaiseksi väriksi, ettei pinta välky.

uniform vec3 vari : source_color = vec3(0.10, 0.12, 0.28);
uniform vec3 toinen : source_color = vec3(0.22, 0.27, 0.45);  // vahapinta tai raakileen puoli
uniform float koko = 0.0105;   // marjan läpimitta (m)
uniform float karheus = 0.5;
uniform float napa = 1.0;      // mustikan kruunu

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

// Lähin marja kuusikulmaisessa hilassa: xy = siirtymä keskustasta (säteinä), z = satunnaisluku, w = korkeus.
vec4 marja(vec2 p, float s) {
	vec4 paras = vec4(9.0, 9.0, 0.0, -9.0);
	vec2 q = vec2(p.x, p.y / 0.866);
	float r0 = floor(q.y);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			float r = r0 + float(j);
			float siir = 0.5 * mod(r, 2.0);
			vec2 c = vec2(floor(q.x - siir) + float(i), r);
			float h = h1(c + s);
			vec2 kes = vec2(c.x + 0.5 + siir, (c.y + 0.5) * 0.866) + (vec2(h, h1(c + s + 7.3)) - 0.5) * 0.34;
			vec2 d = (p - kes) / 0.56;
			float l = dot(d, d);
			if (l < 1.0) {
				float w = sqrt(1.0 - l) + h * 0.55;
				if (w > paras.w) {
					paras = vec4(d, h, w);
				}
			}
		}
	}
	return paras;
}

void fragment() {
	vec2 p = lp.xz / koko;
	float lev = max(length(fwidth(p)), 0.0001);
	float kauas = smoothstep(0.35, 0.9, lev);
	vec4 a = marja(p, 0.0);
	float alla = 1.0;
	if (a.w < -1.0) {
		a = marja(p + vec2(0.37, 0.21), 31.0);
		alla = 0.45;
	}
	vec3 n = ln;
	vec3 c = mix(vari, toinen, 0.35);
	if (a.w > -1.0) {
		float z = sqrt(max(1.0 - dot(a.xy, a.xy), 0.0));
		n = normalize(vec3(a.x, z, a.y) + ln * 0.35);
		c = mix(vari, toinen, smoothstep(0.35, 0.95, a.z) * 0.75);
		vec2 np = a.xy - (vec2(a.z, h1(vec2(a.z, 2.0))) - 0.5) * 1.1;
		c = mix(c, c * 0.22, napa * smoothstep(0.24, 0.16, length(np)));
		c *= alla * mix(0.35, 1.0, z);
	} else {
		c *= 0.12;
	}
	c = mix(c, mix(vari, toinen, 0.35) * 0.62, kauas);
	n = normalize(mix(n, ln, kauas));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(karheus, 0.8, kauas);
	SPECULAR = 0.45;
}
