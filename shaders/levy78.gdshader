shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 78 kierroksen sellakkalevy: urat renkaina (valo taittuu niistä tiimalasina), alku- ja loppu-ura, etiketti ja kulumat. Verkko on lieriö,
// akseli +Y ja origo levyn keskellä.
uniform vec3 etiketti : source_color = vec3(0.55, 0.08, 0.07);
uniform vec3 painovari : source_color = vec3(0.86, 0.70, 0.36);
uniform float ulko = 0.1205;    // soivan alueen ulkoreuna (m)
uniform float sisa = 0.052;     // soivan alueen sisäreuna
uniform float etiketin_sade = 0.0415;
uniform float siemen = 0.0;
varying vec3 p;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	p = VERTEX;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(p.xz);
	float a = atan(p.z, p.x);
	vec2 u = p.xz / max(r, 0.0001);
	bool pinta = abs(NORMAL.z) > 0.0 && p.y > 0.0;
	float lbl = 1.0 - smoothstep(etiketin_sade - 0.0003, etiketin_sade + 0.0003, r);
	float ura = smoothstep(sisa - 0.0004, sisa, r) * (1.0 - smoothstep(ulko, ulko + 0.0004, r));
	// Äänen voimakkuus näkyy urissa vaaleampina ja tummempina renkaina
	float rengas = hash(vec2(floor(r * 5200.0), siemen)) * 0.6 + hash(vec2(floor(r * 900.0), siemen + 3.0)) * 0.4;
	vec3 c = vec3(0.012, 0.011, 0.012) * (1.0 + ura * rengas * 1.4);
	// Naarmut ja pöly
	float naarmu = step(0.9985, hash(vec2(floor(a * 90.0 + r * 420.0), floor(r * 380.0) + siemen)));
	c += vec3(0.05) * naarmu * (1.0 - lbl);
	vec3 e = etiketti * (0.92 + 0.1 * hash(floor(p.xz * 2600.0)));
	e = mix(e, painovari, smoothstep(0.0004, 0.0001, abs(r - etiketin_sade * 0.95)));
	e = mix(e, painovari, smoothstep(0.0003, 0.0001, abs(r - etiketin_sade * 0.90)));
	e *= 0.85 + 0.15 * smoothstep(0.0037, 0.0075, r);
	ALBEDO = mix(c, e, lbl);
	ROUGHNESS = mix(mix(0.22, 0.34, ura), 0.75, lbl);
	SPECULAR = mix(0.62, 0.25, lbl);
	ANISOTROPY = 0.92 * ura * (1.0 - lbl);
	ANISOTROPY_FLOW = vec2(-u.y, u.x);
}
