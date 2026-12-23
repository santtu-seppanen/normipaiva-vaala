shader_type spatial;
render_mode cull_disabled;
// Koivupölkky, halko tai tukki lieriöstä, jonka akseli on kappaleen oma Y: kyljessä tuohi (tuohijuovat, mustat arvet ja
// punertavat kesinnän reunat), päädyissä vuosirenkaat ja halkaisupinnassa tuore puu syineen. Osa päätellään normaalista
// ja säteestä, joten sama materiaali käy ehjään ja halottuun pölkkyyn (scripts/puupinta.gd).

uniform float sade = 0.11;
uniform float siemen = 0.0;
uniform float havu = 0.0;  // 1 = männyn kaarna tuohen tilalla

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

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 kuori(float u, float v) {
	// Valkoinen tuohi, jossa pehmeitä harmaita ja punertavia alueita.
	vec3 c = mix(vec3(0.80, 0.78, 0.73), vec3(0.62, 0.55, 0.48), smoothstep(0.45, 0.9, kohina(vec2(u * 14.0, v * 30.0) + siemen)) * 0.55);
	c = mix(c, vec3(0.74, 0.52, 0.38), smoothstep(0.72, 0.8, kohina(vec2(u * 9.0, v * 55.0) + siemen + 7.0)) * 0.5);
	// Tuohijuovat: lyhyitä vaakaviivoja riveittäin.
	float rivi = floor(v / 0.011 + siemen);
	float a = h1(vec2(rivi, 3.7));
	float x = u / 0.075 + a * 9.0;
	float r = h1(vec2(rivi, floor(x)));
	float pit = 0.12 + 0.36 * h1(vec2(floor(x), rivi + 5.0));
	float juova = step(0.45, r) * smoothstep(pit, pit - 0.05, abs(fract(x) - 0.5)) * smoothstep(0.24, 0.12, abs(fract(v / 0.011 + siemen) - 0.5));
	c = mix(c, vec3(0.16, 0.12, 0.10), juova * 0.85);
	// Mustat, karheat arvet.
	float arpi = kohina(vec2(u * 11.0, v * 21.0) + siemen * 3.0) * 0.7 + kohina(vec2(u * 60.0, v * 90.0)) * 0.3;
	c = mix(c, vec3(0.035, 0.03, 0.028), smoothstep(0.66, 0.72, arpi));
	return c;
}

vec3 kaarna(float u, float v) {
	// Männyn kilpikaarna: pystyjä laattoja, joiden välissä tummat uurteet.
	vec2 p = vec2(u * 26.0 + 1.6 * kohina(vec2(u * 12.0, v * 9.0)), v * 9.0 + siemen);
	float laatta = h1(vec2(floor(p.x), floor(p.y + h1(vec2(floor(p.x), 1.0)) * 5.0)));
	float ux = abs(fract(p.x) - 0.5);
	float uy = abs(fract(p.y + h1(vec2(floor(p.x), 1.0)) * 5.0) - 0.5);
	float uurre = max(smoothstep(0.34, 0.5, ux), smoothstep(0.42, 0.5, uy));
	vec3 c = mix(vec3(0.30, 0.17, 0.10), vec3(0.44, 0.27, 0.17), laatta);
	c *= 0.82 + 0.36 * kohina(vec2(u * 160.0, v * 70.0));
	return mix(c, vec3(0.07, 0.045, 0.03), uurre * 0.85);
}

vec3 paaty(vec2 p) {
	float k = atan(p.y, p.x);
	float r = length(p) / sade;
	float rr = r + (kohina(vec2(cos(k), sin(k)) * 1.6 + siemen) - 0.5) * 0.10;
	float rengas = 0.5 + 0.5 * sin(rr * 74.0);
	vec3 c = mix(vec3(0.66, 0.46, 0.25), vec3(0.50, 0.32, 0.15), pow(rengas, 3.0) * 0.75);
	c = mix(vec3(0.36, 0.20, 0.09), c, smoothstep(0.05, 0.42, rr));  // tumma sydän
	c *= 0.9 + 0.2 * kohina(p * 900.0);  // sahanjälki
	float hal = smoothstep(0.030, 0.0, abs(fract(k / 6.2832 * 3.0 + siemen + 0.03 * sin(r * 9.0)) - 0.5)) * smoothstep(0.75, 0.2, r);
	c *= 1.0 - 0.5 * hal * step(0.12, r);  // kuivumishalkeamat sydämestä
	c = mix(c, vec3(0.20, 0.10, 0.05), smoothstep(0.90, 0.94, r));  // nila
	return mix(c, havu > 0.5 ? vec3(0.24, 0.14, 0.08) : vec3(0.62, 0.58, 0.52), smoothstep(0.965, 0.985, r));
}

vec3 halkaistu(float r, float v) {
	float syy = kohina(vec2(r * 420.0, v * 9.0) + siemen);
	float iso = kohina(vec2(r * 90.0 + 0.6 * sin(v * 11.0), v * 3.0));
	vec3 c = mix(vec3(0.92, 0.68, 0.38), vec3(0.72, 0.45, 0.21), syy * 0.45 + iso * 0.35);
	return mix(c, vec3(0.46, 0.28, 0.14), smoothstep(0.25, 0.0, r / sade) * 0.6);
}

void fragment() {
	vec3 n = normalize(ln);
	float r = length(lp.xz);
	vec2 ulos = lp.xz / max(r, 0.0001);
	vec3 c;
	ROUGHNESS = 0.85;
	if (abs(n.y) > 0.6) {
		c = paaty(lp.xz);
	} else if (abs(dot(normalize(n.xz + vec2(0.0001)), ulos)) < 0.6 && r < sade * 0.985) {
		c = halkaistu(r, lp.y);
	} else {
		float u = atan(lp.z, lp.x) * sade;
		c = havu > 0.5 ? kaarna(u, lp.y) : kuori(u, lp.y);
		ROUGHNESS = havu > 0.5 ? 0.92 : 0.62;
	}
	ALBEDO = c;
}
