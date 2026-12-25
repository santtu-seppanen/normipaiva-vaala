shader_type spatial;
render_mode diffuse_burley;
// Liikuntasalin seinä: kalkkihiekkatiili (vaalea, limitetty) ja alaosassa lakattu ponttilautapaneeli pallojen takia; ylimpänä maalattu
// betonipalkki. Kuviot suodatetaan pikselin koon mukaan (fwidth), koska sali on 26 m leveä: kalusteet.gd:n tapettivarjostimen
// suodattamaton syykuvio piirtyi kaukaa renkaiksi (moiré). ofs = palan paikka huoneessa (sisustus.gd pinta).
// Ylöspäin osoittava pinta (seinän leikkaus yläkameralle) on tumma.

uniform vec3 tiili : source_color = vec3(0.86, 0.84, 0.78);
uniform vec3 tiili2 : source_color = vec3(0.92, 0.9, 0.85);
uniform vec3 laasti : source_color = vec3(0.7, 0.69, 0.64);
uniform vec3 paneeli : source_color = vec3(0.62, 0.42, 0.22);
uniform vec3 palkki : source_color = vec3(0.88, 0.87, 0.82);
uniform vec3 leikkaus : source_color = vec3(0.16, 0.13, 0.11);
uniform float tiili_l = 0.285;   // tiilen ja sauman moduuli (m)
uniform float tiili_k = 0.085;
uniform float paneeli_y = 1.3;
uniform float lauta = 0.095;     // paneelilaudan leveys
uniform float palkki_y = 100.0;  // tästä ylöspäin betonipalkki
uniform float likaa = 0.15;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;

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

float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}

void fragment() {
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
	vec2 duv = max(fwidth(uv), vec2(0.00001));  // pikselin koko seinällä (m); lasketaan ennen haarautumista
	vec3 col;
	float rough = 0.92;
	if (ln.y > 0.5) {
		col = leikkaus;
	} else if (lp.y < paneeli_y) {
		// Ponttilauta pystyyn: lautojen sävyerot, pitkä syy ja tumma ponttiura.
		float u = uv.x / lauta;
		float w = duv.x / lauta;
		float i = floor(u);
		float d = 1.0 - smoothstep(0.35, 1.1, w);
		float d_syy = 1.0 - smoothstep(0.25, 0.9, w * lauta * 85.0);
		float syy = mix(0.5, vn(vec2(uv.x * 85.0 + i * 5.1, uv.y * 2.4 + i * 1.7)), d_syy) * 0.65 + vn(vec2(uv.x * 23.0 + i, uv.y * 0.9)) * 0.35;
		vec3 lau = paneeli * (0.88 + 0.22 * h21(vec2(i, 5.3))) * (0.86 + 0.26 * syy);
		col = mix(paneeli * 0.97, lau, d);
		col *= 1.0 - 0.5 * sauma(u + 0.04, 0.08, w);
		col *= mix(1.0, 0.8, smoothstep(paneeli_y - 0.05, paneeli_y, lp.y));  // listan varjo
		rough = 0.5;
	} else if (lp.y > palkki_y) {
		// Maalattu betonipalkki: muottilautojen jäljet vaakaan.
		float v = (lp.y - palkki_y) / 0.14;
		float w = duv.y / 0.14;
		col = palkki * (0.96 + 0.05 * vn(uv * vec2(1.5, 14.0)));
		col *= 1.0 - 0.12 * sauma(v + 0.03, 0.06, w);
		col *= mix(0.86, 1.0, smoothstep(palkki_y, palkki_y + 0.03, lp.y));
		rough = 0.8;
	} else {
		vec2 p = uv / vec2(tiili_l, tiili_k);
		vec2 w = duv / vec2(tiili_l, tiili_k);
		float rivi = floor(p.y);
		p.x += mod(rivi, 2.0) * 0.5;
		vec2 id = floor(p);
		float d = 1.0 - smoothstep(0.3, 0.9, max(w.x, w.y));
		float s = clamp(sauma(p.x + 0.021, 0.042, w.x) + sauma(p.y + 0.07, 0.14, w.y), 0.0, 1.0);
		float d_rae = 1.0 - smoothstep(0.25, 0.9, w.x * tiili_l * 60.0);
		vec3 kivi = mix(tiili, tiili2, h21(id * 1.3)) * (0.93 + 0.12 * mix(0.5, vn(uv * 60.0), d_rae));
		vec3 keski = mix(tiili, tiili2, 0.5) * 0.99;
		col = mix(mix(keski, kivi, d), laasti * (0.95 + 0.08 * vn(uv * 40.0) * d_rae), s);
	}
	if (ln.y <= 0.5) {
		// Lika: tahrat ja kulunut alareuna.
		float tahra = smoothstep(0.55, 0.9, vn(uv * 1.3 + 7.0));
		col *= 1.0 - likaa * 0.3 * tahra;
		col *= mix(1.0 - likaa * 0.6, 1.0, smoothstep(0.0, 0.3, lp.y));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
