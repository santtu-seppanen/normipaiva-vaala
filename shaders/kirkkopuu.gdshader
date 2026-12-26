shader_type spatial;
render_mode diffuse_burley;
// Kirkkosalien puupinnat (kirkkosali.gd): lakattu tai raaka lauta, maalattu ja kulunut lauta, veistetty hirsi ja lankkulattia. Syyt kulkevat
// akselin suuntaan, ja lautajako, saumat, oksat, kuivumishalkeamat ja kuluma lasketaan huoneen mitoissa (ofs = palan paikka), joten kuvio
// jatkuu palasta toiseen. Kaikki kuviot suodatetaan pikselin koon mukaan (fwidth): salit ovat yli 15 m pitkiä, ja suodattamaton syy ja sauma
// väreilisivät kaukaa. Pistevärin harmaasävy (savy) kertoo värin: yhdistetyn verkon osat saavat eri sävyn.

uniform vec3 vari : source_color = vec3(0.8, 0.6, 0.36);
uniform vec3 pohja : source_color = vec3(0.5, 0.4, 0.29);  // paljas puu maalin kulumissa
uniform int akseli = 0;          // syiden suunta: 0 = x, 1 = y, 2 = z
uniform float lauta = 0.0;       // laudan leveys (m), 0 = yksi kappale
uniform float rako = 0.004;      // sauman leveys (m)
uniform float jatko = 0.0;       // lautojen pituus (m), 0 = jatkoksia ei näy
uniform float maali = 0.0;       // 0 = lakka tai paljas puu, 1 = peittävä maali
uniform float kulu = 0.0;        // maalin kuluma (0..1)
uniform float oksia = 0.4;       // oksien määrä (0..1)
uniform float halki = 0.0;       // kuivumishalkeamien määrä (0..1)
uniform float karheus = 0.55;
uniform float vaihtelu = 0.12;   // lautojen sävyero
uniform vec3 leikkaus : source_color = vec3(0.16, 0.13, 0.11);
uniform float leikkaus_y = 1000.0;  // tätä ylempänä ylöspäin osoittava pinta on seinän leikkaus (tumma)
// Paltaniemen seinän alaosa: harmaa roiskemaalaus lattiasta korkeuteen dado_y ja sen päällä okranvärinen raita.
uniform float dado_y = -100.0;
uniform vec3 dado : source_color = vec3(0.62, 0.62, 0.62);
uniform vec3 raita : source_color = vec3(0.76, 0.56, 0.24);
// Kaareva lautapinta (kuvakirkon holvi): paikka luetaan UV:stä, x = matka kaarta pitkin (m), y = matka lautojen suuntaan (akseli 2).
uniform bool kaareva = false;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying float savy;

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
	ln = NORMAL;
	savy = COLOR.g;
	if (kaareva) {
		lp = vec3(0.0, UV.x, UV.y) + ofs;
		ln = vec3(1.0, 0.0, 0.0);
	}
}

void fragment() {
	int b = (akseli + 1) % 3;
	int c = (akseli + 2) % 3;
	vec3 d = max(fwidth(lp), vec3(0.00001));
	vec3 an = abs(ln);
	bool puoli = an[b] > an[c];
	float l = lp[akseli];
	float t = puoli ? lp[c] : lp[b];
	float dt = puoli ? d[c] : d[b];
	float dl = d[akseli];
	float lev = lauta > 0.0 ? lauta : 0.4;
	float i = lauta > 0.0 ? floor(t / lev) : 0.0;
	float id = i + (puoli ? 17.0 : 0.0);
	float u = lauta > 0.0 ? fract(t / lev) : 0.5;
	float jk = 0.0;
	float s_jatko = 0.0;
	if (jatko > 0.0) {
		float lj = l / jatko + h21(vec2(id, 3.7));
		jk = floor(lj);
		s_jatko = sauma(lj + rako / jatko * 0.5, rako / jatko, dl / jatko);
	}
	float savylauta = 1.0 + (h21(vec2(id * 1.7 + 0.3, jk + 5.1)) - 0.5) * 2.0 * vaihtelu;
	// Syyt: hieno juova ja leveämpi vuosirenkaiden kaari.
	float d_syy = 1.0 - smoothstep(0.25, 0.9, dt * 110.0);
	float d_kaari = 1.0 - smoothstep(0.3, 1.0, dt * 22.0);
	float syy = mix(0.5, vn(vec2(l * 2.6 + id * 7.3, t * 110.0 + jk * 3.0)), d_syy);
	float kt = t * 22.0 + 2.4 * vn(vec2(l * 0.8 + id * 3.1, t * 7.0 + jk * 9.0));
	float kaari = mix(0.5, smoothstep(0.1, 0.9, abs(fract(kt) - 0.5) * 2.0), d_kaari);
	// Oksat: yksi mahdollinen kohta puolen metrin matkalla lautaa.
	float oksa = 0.0;
	float kehys = 0.0;
	if (oksia > 0.0) {
		float ok_t = lauta > 0.0 ? 0.0 : floor(t / 0.16) * 3.0;
		float lk = l / 0.5 + h21(vec2(id + ok_t, 11.3));
		float ki = floor(lk);
		float h = h21(vec2(ki + 2.3, id * 1.3 + ok_t + jk));
		if (h < oksia) {
			float tl = lauta > 0.0 ? lev : 0.16;
			float tu = lauta > 0.0 ? u : fract(t / 0.16);
			vec2 e = vec2((fract(lk) - (0.25 + 0.5 * h21(vec2(ki, id + 4.4)))) * 0.5, (tu - (0.3 + 0.4 * h21(vec2(id, ki + 8.8)))) * tl);
			float r = mix(0.0045, 0.0115, h21(vec2(ki * 3.1, id)));
			float m = length(e * vec2(0.7, 1.0));
			float vara = max(dt, dl);
			float nak = 1.0 - smoothstep(0.012, 0.035, vara);
			oksa = (1.0 - smoothstep(r - vara, r + vara + 0.001, m)) * nak;
			kehys = (1.0 - smoothstep(r, r * 2.1 + vara, m)) * nak;
		}
	}
	vec3 puu = vari;
	if (maali > 0.0) {
		puu = pohja;
	}
	vec3 raaka = puu * savylauta * (0.8 + 0.24 * syy + 0.16 * (1.0 - kaari));
	raaka = mix(raaka, puu * vec3(0.7, 0.56, 0.42), kehys * 0.5);
	raaka = mix(raaka, puu * vec3(0.42, 0.28, 0.18), oksa * 0.8);
	vec3 col = raaka;
	float rough = karheus + 0.1 * (syy - 0.5);
	if (maali > 0.0) {
		float reuna = lauta > 0.0 ? 1.0 - smoothstep(0.0, 0.16, min(u, 1.0 - u)) : 0.0;
		float laikku = vn(vec2(l * 2.2 + id * 5.0, t * 9.0)) * 0.5 + vn(vec2(l * 9.0, t * 42.0 + id)) * 0.32 + vn(vec2(l * 26.0, t * 120.0)) * 0.18 * d_syy + 0.09 * (1.0 - d_syy);
		float paljas = smoothstep(1.0 - kulu * 0.72, 1.08 - kulu * 0.62, laikku + reuna * 0.16 * step(0.001, kulu)) * step(0.001, kulu);
		vec3 pinta = vari;
		if (lp.y < dado_y) {
			// Roiskeet: tummat ja vaaleat pisarat, kaukana tasainen harmaa.
			float dr = 1.0 - smoothstep(0.2, 0.8, max(dl, dt) * 45.0);
			vec2 rq = vec2(l, t) * 45.0;
			float roiske = step(0.7, h21(floor(rq))) * (1.0 - smoothstep(0.2, 0.42, length(fract(rq) - 0.5)));
			float roiske2 = step(0.78, h21(floor(rq * 0.6) + 9.0)) * (1.0 - smoothstep(0.22, 0.45, length(fract(rq * 0.6) - 0.5)));
			pinta = dado * (1.0 - 0.09) * mix(1.0, 1.0 - 0.45 * roiske + 0.4 * roiske2, dr);
		} else if (lp.y < dado_y + 0.1) {
			pinta = raita;
		}
		vec3 m = pinta * savylauta * (0.95 + 0.08 * vn(vec2(l * 1.1, t * 3.0 + id))) * (0.965 + 0.07 * syy);
		m *= 1.0 - 0.1 * kehys;  // oksa kuultaa maalin läpi
		col = mix(m, raaka, paljas * maali);
		rough = mix(karheus, 0.85, paljas);
	}
	if (halki > 0.0) {
		// Halkeama: ohut tumma viiva, joka mutkittelee syiden mukana ja päättyy ennen palan loppua.
		float jako = 0.085;
		float ht = t + 0.02 * (vn(vec2(l * 1.7, id + 2.0)) - 0.5);
		float hi = floor(ht / jako);
		float osuus = smoothstep(1.0 - halki * 0.62, 1.12 - halki * 0.62, vn(vec2(l * 0.9 + hi * 5.7, hi * 1.9 + id)));
		float keski = (hi + 0.25 + 0.5 * h21(vec2(hi, id * 2.1))) * jako;
		float hl = 0.0035 * osuus;
		float peitto = clamp(hl / dt, 0.0, 1.0) * (1.0 - smoothstep(hl * 0.5, hl * 0.5 + dt, abs(ht - keski))) * step(0.02, osuus);
		col *= 1.0 - 0.6 * peitto;
	}
	if (lauta > 0.0) {
		float s = sauma(t / lev + rako / lev * 0.5, rako / lev, dt / lev);
		col *= 1.0 - 0.68 * clamp(s + s_jatko, 0.0, 1.0);
		// Laudan pyöristetty reuna: vaalea viiste sauman toisella puolella.
		col *= 1.0 + 0.1 * sauma((t - rako * 1.4) / lev, rako * 1.2 / lev, dt / lev);
	}
	if (an[akseli] > max(an[b], an[c])) {
		// Pää: vuosirenkaat.
		vec2 q = vec2(lp[b], lp[c]) - vec2(0.03, 0.05);
		float r = length(q) * 150.0;
		float f = 1.0 - smoothstep(0.3, 1.0, max(d[b], d[c]) * 150.0);
		col = (maali > 0.5 ? vari * 0.9 : puu * 0.78) * (0.9 + 0.2 * mix(0.5, abs(fract(r) - 0.5) * 2.0, f * (1.0 - 0.8 * maali)));
	}
	if (ln.y > 0.5 && lp.y > leikkaus_y) {
		col = leikkaus;
		rough = 0.95;
	}
	ALBEDO = col * savy;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = maali > 0.0 ? 0.35 : 0.45;
}
