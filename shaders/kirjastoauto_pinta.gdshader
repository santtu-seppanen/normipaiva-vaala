shader_type spatial;
render_mode diffuse_burley;
// Kirjastoauton pinnat (scripts/kirjastoauto_osat.gd). laji: 0 seinäpaneeli (nahkakuvioitu muovilaminaatti, kolhuja alhaalla),
// 1 urakumimatto (urat auton pituussuuntaan x, kulunut käytävän keskeltä), 2 reiällinen kattopaneeli, 3 maisema ikkunan takana
// (taivas ja kuusikko, oma valo), 4 kupera peili (auton sisätila litistettynä pinnan normaalin mukaan). Kuviot suodatetaan pikselin koon mukaan (fwidth). VERTEX on auton kehyksessä (sisustus.gd Era).
// Värit tulevat source_color-uniformeista ja kertoimista, joten sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform int laji = 0;
uniform vec3 v1 : source_color = vec3(0.85, 0.83, 0.76);
uniform vec3 v2 : source_color = vec3(0.5, 0.5, 0.48);
uniform float karheus = 0.6;
uniform float raja = 1.3;    // laji 3: metsän juuren korkeus (m)
uniform float puut = 0.35;   // laji 3: puiden korkeus (m)
uniform vec2 kaytava = vec2(0.35, 1.7);  // laji 1: kulkuväylän reunat z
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

// Kuusikon siluetti: puun peitto kohdassa u (m) korkeudella y puiden juuresta, jako d ja siemen s.
float kuuset(float u, float y, float d, float s, float korkeus, float px) {
	float c = u / d + s * 0.37;
	float peitto = 0.0;
	for (int i = -1; i <= 1; i++) {
		float id = floor(c) + float(i);
		float kesk = id + 0.5 + (h21(vec2(id, s)) - 0.5) * 0.5;
		float h = korkeus * (0.55 + 0.45 * h21(vec2(id, s + 4.0)));
		float t = clamp(1.0 - y / h, 0.0, 1.0);
		float oksat = 0.75 + 0.25 * abs(fract(t * 7.0) * 2.0 - 1.0);
		float lev = d * 0.55 * t * oksat;
		peitto = max(peitto, clamp((lev - abs(c - kesk) * d) / px + 0.5, 0.0, 1.0) * step(y, h));
	}
	return peitto;
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 an = abs(ln);
	vec2 uv = an.y > 0.5 ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
	vec2 duv = max(fwidth(uv), vec2(0.00001));
	float px = max(duv.x, duv.y);
	vec3 col = v1;
	float rough = karheus;
	if (laji == 0) {
		float d = 1.0 - smoothstep(0.25, 0.9, px * 260.0);
		col *= 0.97 + 0.05 * vn(uv * 3.1);
		col *= mix(1.0, 0.95 + 0.1 * vn(uv * 260.0), d);
		float lika = (1.0 - smoothstep(0.0, 0.7, uv.y)) * smoothstep(0.45, 0.8, vn(uv * vec2(2.3, 5.0) + 7.0));
		col = mix(col, v2, 0.3 * lika);
		vec2 q = uv * vec2(5.0, 11.0);
		float jalki = step(0.86, h21(floor(q))) * smoothstep(0.35, 0.0, abs(fract(q.y) - 0.5)) * smoothstep(0.5, 0.2, abs(fract(q.x) - 0.5));
		col *= 1.0 - 0.12 * jalki * (1.0 - smoothstep(0.3, 0.9, uv.y));
	} else if (laji == 1) {
		float ura = sauma(uv.y / 0.014, 0.42, duv.y / 0.014);
		col = mix(v1, v2, 0.75 * ura);
		float kulu = smoothstep(kaytava.x, kaytava.x + 0.3, uv.y) * (1.0 - smoothstep(kaytava.y - 0.3, kaytava.y, uv.y));
		col *= 1.0 + 0.16 * kulu * (0.6 + 0.6 * vn(uv * vec2(1.6, 3.0)));
		col *= 0.92 + 0.14 * vn(uv * vec2(9.0, 21.0));
		col = mix(col, vec3(0.42, 0.38, 0.32), 0.3 * smoothstep(0.62, 0.85, vn(uv * vec2(3.0, 4.5) + 3.0)) * kulu);  // kuivunutta hiekkaa kengistä
	} else if (laji == 2) {
		vec2 c = fract(uv / 0.022) - 0.5;
		float w = px / 0.022;
		float d = 1.0 - smoothstep(0.35, 0.9, w);
		float reika = clamp((0.16 - length(c)) / max(w, 0.02) + 0.5, 0.0, 1.0);
		col *= 1.0 - mix(0.05, 0.6 * reika, d);
		col *= 0.97 + 0.04 * vn(uv * 2.0);
	} else if (laji == 4) {
		// Heijastussuunta kuperasta pinnasta: keskellä käytävä ja vastakkaisen kyljen hylly, ylhäällä katto valaisimineen, alhaalla matto.
		vec3 n = normalize(ln);
		float korko = n.y * 2.0 + 0.1;
		float sivu = n.x * 2.4 - n.z * 0.5;
		float w = max(fwidth(korko), 0.004);
		vec3 k = v1 * 0.85;
		vec2 h = vec2(sivu * 14.0, korko * 7.0);
		vec3 kirja = mix(vec3(0.3, 0.14, 0.1), vec3(0.2, 0.3, 0.42), h21(floor(h))) * (0.6 + 0.8 * h21(floor(h) + 3.0));
		k = mix(k, mix(kirja, vec3(0.5, 0.5, 0.5), sauma(h.y, 0.16, w * 7.0)), step(-0.45, korko) * step(korko, 0.42) * step(-0.75, sivu) * step(sivu, 0.35));
		k = mix(k, vec3(0.62, 0.72, 0.8), step(-0.25, korko) * step(korko, 0.3) * step(0.5, sivu) * step(sivu, 0.85));  // ovi
		k = mix(v2, k, smoothstep(-0.55 - w, -0.55 + w, korko));
		float kattoa = smoothstep(0.55 - w, 0.55 + w, korko);
		k = mix(k, vec3(0.7, 0.69, 0.66), kattoa);
		k = mix(k, vec3(1.0, 0.97, 0.9), kattoa * step(abs(abs(sivu + 0.2) - 0.35), 0.07));
		col = k * 0.15;
		EMISSION = k * 0.62;
		rough = karheus;
	} else {
		float y = uv.y - raja;
		vec3 taivas = mix(v1, v2, clamp(y / 1.2, 0.0, 1.0));
		taivas = mix(taivas, vec3(0.96, 0.97, 0.98), 0.75 * smoothstep(0.5, 0.8, vn(vec2(uv.x * 1.3, uv.y * 4.0) + 5.0)));
		vec3 kaukana = vec3(0.16, 0.24, 0.2);
		vec3 lahella = vec3(0.04, 0.085, 0.045);
		vec3 k = mix(taivas, kaukana, kuuset(uv.x, y, 0.11, 3.0, puut * 0.72, px));
		k = mix(k, lahella * (0.8 + 0.6 * vn(uv * vec2(40.0, 18.0))), kuuset(uv.x, y, 0.23, 8.0, puut, px));
		k = mix(k, lahella * 1.5, step(y, puut * (0.1 + 0.16 * vn(vec2(uv.x * 9.0, 2.0)))));  // pensaikko puiden juurella
		k = mix(k, vec3(0.24, 0.32, 0.12) * (0.85 + 0.3 * vn(uv * vec2(14.0, 40.0))), step(y, 0.0));  // piha ja pellon reuna
		col = vec3(0.0);
		EMISSION = k * 0.85;
		rough = 1.0;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = laji == 3 ? 0.0 : 0.35;
}
