shader_type spatial;
render_mode diffuse_burley;
// Teatterin näyttämön lattia (teatterilava.gd): kapeat mäntylankut katsomoa kohti (akseli 0) tai poikittain (1), päällä mattamusta
// lattiamaali, joka on kulunut lankkujen reunoista ja näyttelijöiden kulkureiteiltä puulle. Kuvio suodatetaan pikselin koon mukaan
// (fwidth), koska näyttämö näkyy pelissä kymmenen metrin päästä. ofs = palan paikka näyttämöllä (sisustus.gd pinta).

uniform vec3 maali : source_color = vec3(0.17, 0.135, 0.115);
uniform vec3 puu : source_color = vec3(0.42, 0.3, 0.2);
uniform vec3 rako : source_color = vec3(0.045, 0.035, 0.03);
uniform float leveys = 0.135;   // lankun leveys (m)
uniform float pituus = 3.6;      // lankun pituus (m)
uniform int akseli = 0;
uniform float kulu = 1.0;
uniform vec2 alue = vec2(4.6, 2.4);  // kulunut näyttelemisalue (puolikkaat, m)
uniform vec2 alue_kesk = vec2(0.0, -1.7);
uniform vec3 ofs = vec3(0.0);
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

// Jaksollisen sauman (leveys a jaksosta 1) peitto w:n levyiseltä alueelta kohdan x ympäriltä.
float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX + ofs;
}

void fragment() {
	vec2 p = akseli == 0 ? lp.xz : lp.zx;
	vec2 w = max(fwidth(p), vec2(0.0001));
	float u = p.x / leveys;
	float i = floor(u);
	float jatko = p.y / pituus + h21(vec2(i, 3.1));
	float osa = floor(jatko);
	float d_lankku = 1.0 - smoothstep(0.35, 1.1, w.x / leveys);
	float d_syy = 1.0 - smoothstep(0.25, 0.9, w.x * 85.0);
	float syy = mix(0.5, vn(vec2(p.x * 85.0 + i * 5.3, p.y * 3.1 + osa * 7.0)), d_syy) * 0.6 + vn(vec2(p.x * 21.0 + i, p.y * 1.3)) * 0.4;
	float savy = mix(0.5, h21(vec2(i, osa * 1.7 + 0.3)), d_lankku);
	// Kuluma: lankun reunat ja kuperat kohdat ensin, eniten näyttelemisalueella.
	float fx = fract(u);
	float reuna = max(smoothstep(0.24, 0.02, fx), smoothstep(0.76, 0.98, fx)) * d_lankku;
	vec2 e = (lp.xz - alue_kesk) / alue;
	float keski = 1.0 - smoothstep(0.35, 1.25, length(e));
	float laikku = vn(lp.xz * vec2(1.7, 0.8) + 4.0) * 0.6 + vn(lp.xz * 4.3) * 0.4;
	float k = kulu * (0.1 + 0.5 * keski) * smoothstep(0.3, 0.85, laikku + 0.28 * reuna + 0.22 * (syy - 0.5));
	vec3 m = maali * (0.88 + 0.24 * savy) * (0.93 + 0.14 * syy);
	vec3 pu = puu * (0.8 + 0.34 * savy) * (0.78 + 0.4 * syy);
	vec3 col = mix(m, pu, clamp(k, 0.0, 0.85));
	// Raahatut kalusteet: vaaleita naarmuja viistoon.
	vec2 q = vec2(lp.x * 0.94 + lp.z * 0.34, lp.z * 0.94 - lp.x * 0.34);
	float d_n = 1.0 - smoothstep(0.4, 1.2, w.x * 60.0);
	float naarmu = smoothstep(0.93, 0.99, vn(vec2(q.x * 42.0, q.y * 0.9))) * smoothstep(0.45, 0.8, vn(q * 0.8 + 9.0));
	col = mix(col, puu * 0.95, naarmu * 0.4 * d_n * kulu);
	// Raot ja lankkujen jatkokset sekä jatkosten naulat.
	float s = sauma(u + 0.025, 0.05, w.x / leveys);
	float sj = sauma(jatko + 0.0008, 0.0016, w.y / pituus);
	col = mix(col, rako, clamp(s + sj, 0.0, 1.0) * 0.85);
	float dn = 1.0 - smoothstep(0.004, 0.0065 + w.x, length(vec2((abs(fx - 0.5) - 0.26) * leveys, (fract(jatko + 0.5) - 0.5) * pituus - 0.035)));
	col = mix(col, rako * 1.6, dn * d_lankku * 0.7);
	col *= 0.93 + 0.12 * vn(lp.xz * 0.6 + 2.0);
	ALBEDO = col;
	ROUGHNESS = 0.62 + 0.2 * laikku - 0.12 * k;
}
