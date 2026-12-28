shader_type spatial;
render_mode cull_disabled;
// Koivupölkky, halko tai tukki lieriöstä, jonka akseli on kappaleen oma Y: kyljessä tuohi (tuohijuovat, mustat arvet ja
// punertavat kesinnän reunat), päädyissä vuosirenkaat ja halkaisupinnassa tuore puu syineen. Osa päätellään normaalista
// ja säteestä, joten sama materiaali käy ehjään ja halottuun pölkkyyn (scripts/puupinta.gd).

uniform float sade = 0.11;
uniform float siemen = 0.0;
uniform float havu = 0.0;  // 1 = männyn kaarna tuohen tilalla
uniform float harmaa = 0.0;  // 1 = vuosia ulkona ollut: harmaantunut ja halkeillut sahauspinta
uniform float maa = 0.0;  // maan raja pölkyn alapäästä (m), 0 = ei maassa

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

// Vaakajuovat (huulihuokoset): riveittäin eri mittaisia, päistä suippenevia viivoja. vali = rivien väli (m), jakso = viivojen
// väli kehällä (m), osuus = kuinka moni paikka on tyhjä.
float juovat(float u, float v, float vali, float jakso, float osuus, float s) {
	float rivi = floor(v / vali + s);
	float x = u / jakso + h1(vec2(rivi, 3.7 + s)) * 9.0;
	float r = h1(vec2(rivi + s, floor(x)));
	float pit = 0.16 + 0.32 * h1(vec2(floor(x), rivi + 5.0));
	float k = clamp(1.0 - abs(fract(x) - 0.5) / pit, 0.0, 1.0);
	float y = abs(fract(v / vali + s) - 0.35 - 0.3 * h1(vec2(rivi, floor(x) + 2.0)));
	return step(osuus, r) * smoothstep(0.17 * sqrt(k) + 0.02, 0.17 * sqrt(k) - 0.06, y) * step(0.001, k);
}

vec3 kuori(float u, float v) {
	// Kermanvalkoinen tuohi, jossa harmaita ja punertavanruskeita alueita (auringossa selvästi puuta, ei maalia).
	vec3 c = mix(vec3(0.70, 0.66, 0.59), vec3(0.47, 0.41, 0.35), smoothstep(0.40, 0.85, kohina(vec2(u * 12.0, v * 22.0) + siemen)) * 0.7);
	c = mix(c, vec3(0.60, 0.36, 0.22), smoothstep(0.62, 0.78, kohina(vec2(u * 8.0, v * 34.0) + siemen + 7.0)) * 0.6);
	c *= 0.9 + 0.16 * kohina(vec2(u * 30.0, v * 400.0));  // ohut vaakasyy
	c = mix(c, vec3(0.17, 0.12, 0.09), juovat(u, v, 0.009, 0.06, 0.38, siemen) * 0.85);
	c = mix(c, vec3(0.07, 0.055, 0.05), juovat(u, v, 0.026, 0.13, 0.42, siemen + 2.0) * 0.95);
	// Hilseilevä tuohi: vaakasuora repeämä, jonka alta näkyy ruosteenruskea nila ja reuna kiertyy vaaleaksi.
	float rep = kohina(vec2(u * 7.0, v * 46.0) + siemen * 2.0 + 21.0);
	c = mix(c, vec3(0.45, 0.24, 0.13), smoothstep(0.80, 0.83, rep) * 0.9);
	c = mix(c, vec3(0.86, 0.80, 0.70), smoothstep(0.775, 0.79, rep) * smoothstep(0.815, 0.80, rep));
	// Oksanpaikat: musta salmiakki, sen yllä kaartuvat "viikset".
	float kv = 0.34;
	float solu = floor(v / kv + siemen);
	float ou = (h1(vec2(solu, 11.0 + siemen)) - 0.5) * 6.2832 * sade;
	float du = u - ou;
	du -= 6.2832 * sade * floor(du / (6.2832 * sade) + 0.5);  // kehän ympäri lyhyempää tietä
	float dv = (fract(v / kv + siemen) - 0.35 - 0.3 * h1(vec2(solu, 17.0))) * kv;
	float reuna = (kohina(vec2(u * 90.0, v * 90.0)) - 0.5) * 0.35;
	float silma = abs(du) / 0.045 + abs(dv) / 0.024 + reuna;
	c = mix(c, vec3(0.035, 0.03, 0.028), smoothstep(1.05, 0.85, silma));
	c = mix(c, vec3(0.30, 0.20, 0.13), smoothstep(0.35, 0.2, silma));
	float viiksi = abs(dv - 0.030 + abs(du) * 0.45) / 0.008 + reuna;
	c = mix(c, vec3(0.06, 0.05, 0.045), smoothstep(1.0, 0.6, viiksi) * smoothstep(0.10, 0.07, abs(du)));
	// Mustat, karheat halkeamat: kaarnoittunut tyvi.
	float arpi = kohina(vec2(u * 11.0, v * 17.0) + siemen * 3.0) * 0.7 + kohina(vec2(u * 60.0, v * 90.0)) * 0.3;
	return mix(c, vec3(0.04, 0.034, 0.03), smoothstep(0.71, 0.77, arpi));
}

// Pitkät pystyuurteet: joka sarakkeessa yksi mutkitteleva viiva, jonka leveys vaihtelee ja katkeaa. vali = sarakkeen leveys (m),
// lev = suurin leveys (m). Sarakkeet jatkuvat saumatta kehän ympäri.
float uurteet(float u, float v, float vali, float lev, float s) {
	float n = max(4.0, floor(6.2832 * sade / vali));
	float x = (u / (6.2832 * sade) + 0.5) * n;
	float w = 6.2832 * sade / n;  // sarakkeen todellinen leveys
	float o = 0.0;
	for (int k = -1; k <= 1; k++) {
		float i = mod(floor(x) + float(k), n);
		float kohta = 0.5 + 0.35 * (h1(vec2(i, s)) - 0.5) + (kohina(vec2(v * 16.0 + s, i * 3.7)) - 0.5) * 0.55 + (kohina(vec2(v * 75.0, i * 5.1 + s)) - 0.5) * 0.16;
		float d = abs(fract(x) - float(k) - kohta) * w;
		float leveys = lev * smoothstep(0.34, 0.74, kohina(vec2(v * 7.0 + 3.0 * s, i * 9.3)));
		o = max(o, smoothstep(leveys + 0.0008, leveys * 0.35, d) * step(0.0004, leveys));
	}
	return o;
}

// Männyn tyven kaarna: harmaanruskeita, eri sävyisiä pieniä suomuja (Voronoi, saumaton kehän ympäri), syvät pystyuurteet ja
// irronneiden suomujen alta näkyvä ruosteenruskea kerros. w = korkeus (0..1) valaistusta varten.
vec4 kaarna(float u, float v) {
	float n = max(8.0, floor(6.2832 * sade * 58.0));
	vec2 p = vec2((u / (6.2832 * sade) + 0.5) * n, v * 27.0 + siemen);
	p += (vec2(kohina(vec2(u * 90.0, v * 60.0) + siemen), kohina(vec2(u * 90.0, v * 60.0) + 31.0)) - 0.5) * 0.8;
	vec2 c0 = floor(p);
	float f1 = 9.0;
	float f2 = 9.0;
	float suomu = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			vec2 id = vec2(mod(c.x, n), c.y);
			float d = length(c + 0.1 + 0.8 * vec2(h1(id + 3.1), h1(id + 17.7)) - p);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				suomu = h1(id + 5.3);
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	float hieno = kohina(vec2(u * 300.0, v * 110.0));
	float laikku = kohina(vec2(u * 17.0, v * 9.0) + siemen + 4.0);
	float rako = smoothstep(0.16, 0.02, f2 - f1) * smoothstep(0.30, 0.65, kohina(vec2(u * 40.0, v * 30.0) + 9.0));
	float syva = max(uurteet(u, v, 0.055, 0.0042, siemen), uurteet(u, v, 0.034, 0.0020, siemen + 5.0));
	vec3 c = mix(vec3(0.235, 0.19, 0.15), vec3(0.355, 0.30, 0.24), clamp(suomu * 0.45 + hieno * 0.30 + laikku * 0.40, 0.0, 1.0));
	float irti = step(0.80, suomu + (laikku - 0.5) * 0.55);  // koko suomu irronnut
	c = mix(c, vec3(0.31, 0.19, 0.12), irti * 0.60);
	c *= 0.80 + 0.40 * kohina(vec2(u * 620.0, v * 240.0));
	c = mix(c, vec3(0.10, 0.07, 0.052), rako * 0.62);
	c = mix(c, vec3(0.05, 0.035, 0.026), syva * 0.88);
	// Maan raja: roiskunut hiekka ja multa.
	c = mix(c, vec3(0.36, 0.30, 0.22), smoothstep(maa + 0.055, maa, v + 0.03 * kohina(vec2(u * 40.0, 2.0))) * 0.7 * step(0.001, maa));
	return vec4(c, (1.0 - syva) * 0.60 + (1.0 - rako) * 0.12 + suomu * 0.20 - irti * 0.12 + hieno * 0.10);
}

// Korkeuskartta normaaliksi ruudun derivaatoista (w metreinä).
vec3 kohota(vec3 n, vec3 paikka, float w) {
	vec3 dx = dFdx(paikka);
	vec3 dy = dFdy(paikka);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * n - sign(det) * (dFdx(w) * r1 + dFdy(w) * r2));
}

vec3 paaty(vec2 p) {
	float k = atan(p.y, p.x);
	float r = length(p) / sade;
	float rr = r + (kohina(vec2(cos(k), sin(k)) * 1.6 + siemen) - 0.5) * 0.10;
	float tiheys = max(74.0, sade * 900.0);  // vuosirengas noin 7 mm
	float rengas = 0.5 + 0.5 * sin(rr * tiheys) * smoothstep(3.0, 1.0, fwidth(rr) * tiheys);  // kaukana tasainen
	vec3 c = mix(vec3(0.66, 0.46, 0.25), vec3(0.50, 0.32, 0.15), pow(rengas, 3.0) * 0.75);
	c = mix(vec3(0.36, 0.20, 0.09), c, smoothstep(0.05, 0.42, rr));  // tumma sydän
	c *= 0.9 + 0.2 * kohina(p * 900.0);  // sahanjälki
	float hal = smoothstep(0.030, 0.0, abs(fract(k / 6.2832 * 3.0 + siemen + 0.03 * sin(r * 9.0)) - 0.5)) * smoothstep(0.75, 0.2, r);
	c *= 1.0 - 0.5 * hal * step(0.12, r);  // kuivumishalkeamat sydämestä
	if (harmaa > 0.0) {
		float kulu = kohina(p * 34.0 + siemen) * 0.6 + kohina(p * 130.0) * 0.4;
		vec3 vanha = vec3(0.40, 0.355, 0.30) * (0.55 + 1.15 * dot(c, vec3(0.33))) * (0.80 + 0.4 * kulu);
		c = mix(c, vanha, harmaa * (0.78 + 0.22 * smoothstep(0.3, 0.6, kulu)));
		// Säteittäiset halkeamat reunasta sisään, yksi niistä iso ja ytimeen asti.
		for (int i = 0; i < 7; i++) {
			float ka = (float(i) + 0.7 * h1(vec2(float(i), siemen + 2.0))) * 0.8976;
			vec2 su = vec2(cos(ka), sin(ka));
			float pit = dot(p, su);
			float alku = (i == 0 ? 0.02 : 0.35 + 0.45 * h1(vec2(float(i) + 9.0, siemen))) * sade;
			float lev = (i == 0 ? 0.0052 : 0.0022) * smoothstep(alku, sade, pit) + 0.0004;
			float sivu = abs(dot(p, vec2(-su.y, su.x)) + (kohina(vec2(pit * 60.0, float(i) * 7.0)) - 0.5) * 0.007);
			c = mix(c, vec3(0.055, 0.042, 0.032), smoothstep(lev, lev * 0.45, sivu) * step(alku, pit) * harmaa);
		}
	}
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
		if (havu > 0.5) {
			vec4 k = kaarna(u, lp.y);
			c = k.rgb;
			ROUGHNESS = 0.94;
			NORMAL = kohota(NORMAL, VERTEX, k.w * 0.008 * smoothstep(9.0, 3.0, length(VERTEX)));  // kaukana litteä: ei välky
		} else {
			c = kuori(u, lp.y);
			ROUGHNESS = 0.62;
		}
	}
	ALBEDO = c;
}
