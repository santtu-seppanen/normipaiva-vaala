shader_type spatial;
// Haulikon tukki (omat_tyokalut.gd): öljytty pähkinäpuu, jossa tummat suonet kulkevat piipun suuntaan (z) ja lainehtivat perää kohti.
// karhennus = ruutukuvio pistoolikahvassa tai etutukissa: (z alku, z loppu, reunan y ylhäällä, reunan y alhaalla) mallin
// koordinaateissa; ruudut kaivetaan urina, ja kentän ympärillä kulkee kehysviiva.

uniform vec3 vari : source_color = vec3(0.235, 0.118, 0.055);
uniform vec3 suoni : source_color = vec3(0.090, 0.043, 0.022);
uniform float siemen = 0.0;
uniform vec4 karhennus = vec4(9.0, 9.1, 0.0, 0.0);
uniform float vino = 0.0;  // kentän keskiviivan lasku metriä / metri (kahva laskee taaksepäin)

varying vec3 p;

float h(vec3 q) { q = fract(q * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.x + q.y) * q.z); }
float k(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 q = p + siemen;
	// Syy laskee perää kohti kuten veistetyssä tukissa; laine vääntää suonia.
	float laine = k(vec3(q.x * 6.0, q.y * 9.0, q.z * 7.0));
	float kohta = (q.y + q.z * 0.22 + laine * 0.028) * 135.0 + q.x * 40.0;
	float juova = k(vec3(kohta, q.z * 5.0, 1.7)) * 0.65 + k(vec3(kohta * 2.7, q.z * 11.0, 4.1)) * 0.35;
	float hieno = k(vec3(q.x * 900.0, q.y * 900.0, q.z * 38.0));
	vec3 c = mix(suoni, vari, smoothstep(0.24, 0.62, juova));
	c *= mix(0.86, 1.12, hieno) * mix(0.85, 1.15, k(q * 14.0));
	float karheus = 0.38 + 0.12 * hieno;
	// Ruutukarhennus.
	float y = p.y + (p.z - karhennus.x) * vino;
	float zt = (p.z - karhennus.x) / (karhennus.y - karhennus.x);
	float yt = (y - karhennus.w) / max(karhennus.z - karhennus.w, 0.001);
	float reuna = min(min(zt, 1.0 - zt) * (karhennus.y - karhennus.x), min(yt, 1.0 - yt) * (karhennus.z - karhennus.w));
	float px = max(fwidth(p.y) + fwidth(p.z), 0.00002);
	if (reuna > -px) {
		float kentta = smoothstep(0.0008, 0.0008 + px, reuna);
		vec2 u = vec2(p.z * 0.55 + y, p.z * 0.55 - y) / 0.00155;
		vec2 d = abs(fract(u) - 0.5) * 2.0;  // 1 = ura
		float hae = 1.0 - smoothstep(0.35, 1.1, px / 0.0011);  // kaukaa ruudut sulautuvat tasaiseksi tummaksi
		float ura = max(smoothstep(0.62, 1.0, d.x), smoothstep(0.62, 1.0, d.y));
		c *= mix(1.0, mix(0.72, mix(1.02, 0.32, ura), hae), kentta);
		c *= mix(1.0, 0.35, smoothstep(px + 0.0004, 0.0, abs(reuna - 0.0004)));
		karheus = mix(karheus, 0.75, kentta);
	}
	ALBEDO = c;
	ROUGHNESS = karheus;
	SPECULAR = 0.45;
}
