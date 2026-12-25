shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Jäähallin jää (scripts/jaahalli_game.gd _build_ice). Merkinnät (viivat, ympyrät, maalialueet) lasketaan samoilla mitoilla kuin pelin
// _marking(), mutta terävinä: pelin ruudukko on 12,5 cm eikä riitä 10 cm:n viivaan. peite = pelin hoidetut ruudut (_cov, R8: 1/255 =
// hoidettu), jonka reuna pehmennetään tässä. Raavittu jää on himmeä: ohuet ristikkäiset luistimen jäljet ja lumi laitojen vieressä.
// Uusi jää on märkä: tummempi, sileä ja heijastaa kattovalaisimet (rivit z -9, 0 ja 9, 8 m:n välein; keskellä tulostaulu).
// Kaikki kuviot suodatetaan pikselin koon mukaan (fwidth), sillä kenttä näkyy 60 metrin päähän. VERTEX on hallin kehyksessä.
// Värit tulevat source_color-uniformeista ja kertoimista, joten sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform sampler2D peite : filter_nearest, repeat_disable;
uniform vec3 raavittu : source_color = vec3(0.835, 0.87, 0.9);
uniform vec3 naarmu : source_color = vec3(0.975, 0.985, 0.99);
uniform vec3 syva : source_color = vec3(0.47, 0.55, 0.65);
uniform vec3 uusi : source_color = vec3(0.6, 0.71, 0.82);
uniform vec3 puna : source_color = vec3(0.8, 0.12, 0.12);
uniform vec3 sini : source_color = vec3(0.12, 0.25, 0.7);
uniform vec3 alue : source_color = vec3(0.55, 0.75, 0.95);
uniform vec3 lamppu : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 katto : source_color = vec3(0.78, 0.8, 0.82);
uniform vec2 puoli = vec2(30.0, 15.0);  // kentän puolikkaat (HX, HZ)
uniform float sade = 8.5;               // kulmien säde (CR)
uniform float lamppu_y = 9.86;
varying vec3 lp;
varying vec3 silma;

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

// Viivan (puolileveys b, etäisyys keskilinjasta d) peitto px:n levyisessä pikselissä.
float viiva(float d, float b, float px) {
	return clamp((b - d) / px + 0.5, 0.0, 1.0) * min(1.0, 2.0 * b / px);
}

// Yksi kerros luistimen jälkiä: loivasti kaartuvia, päistään oheneviä viivoja suuntaan a. solu = (pituus, väli) metreinä.
// Kun pikseli lähestyy viivojen väliä, kuvio vaihtuu keskimääräiseen sävyyn eikä väreile.
float jaljet(vec2 p, float a, vec2 solu, float lev, float tiheys) {
	float ca = cos(a);
	float sa = sin(a);
	vec2 q = vec2(ca * p.x + sa * p.y, ca * p.y - sa * p.x);
	float px = max(fwidth(q.y), 0.0008);
	q.y += 0.55 * sin(q.x * 0.31 + a * 9.0) + 0.9 * vn(q * 0.11 + a * 5.0);
	vec2 c = q / solu;
	float rivi = floor(c.y);
	c.x += h21(vec2(rivi, a * 3.7)) * 7.0;
	vec2 id = vec2(floor(c.x), rivi);
	float fx = fract(c.x);
	float on = step(1.0 - tiheys, h21(id * 1.31 + a));
	float y0 = 0.25 + 0.5 * h21(id + 5.1) + (fx - 0.5) * (h21(id + 9.7) - 0.5) * 0.45;
	float kapea = smoothstep(0.0, 0.15, fx) * (1.0 - smoothstep(0.7, 1.0, fx));
	float v = viiva(abs(fract(c.y) - y0) * solu.y, lev * 0.5, px) * on * kapea;
	return mix(v, tiheys * 0.7 * lev / solu.y, smoothstep(0.3, 1.0, px / solu.y));
}

// Hoidetun jään peitto: neljän ruudun painotettu keskiarvo (texelFetch, koska arvot 0 ja 1/255 eivät kestä kortin suodatusta).
float hoidettu(vec2 p) {
	ivec2 koko = textureSize(peite, 0);
	vec2 t = (p + puoli) / (2.0 * puoli) * vec2(koko) - 0.5;
	ivec2 i = ivec2(floor(t));
	vec2 f = fract(t);
	ivec2 y = koko - ivec2(1);
	float a = texelFetch(peite, clamp(i, ivec2(0), y), 0).r;
	float b = texelFetch(peite, clamp(i + ivec2(1, 0), ivec2(0), y), 0).r;
	float c = texelFetch(peite, clamp(i + ivec2(0, 1), ivec2(0), y), 0).r;
	float d = texelFetch(peite, clamp(i + ivec2(1, 1), ivec2(0), y), 0).r;
	return smoothstep(0.25, 0.75, mix(mix(a, b, f.x), mix(c, d, f.x), f.y) * 255.0);
}

void vertex() {
	lp = VERTEX;
	silma = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 p = lp.xz;
	vec2 d2 = max(fwidth(p), vec2(0.0005));
	float px = max(d2.x, d2.y);
	vec2 q = abs(p) - (puoli - sade);
	float ulko = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - sade;  // kentän reunasta ulospäin
	if (ulko > 0.1) {
		discard;
	}
	float h = hoidettu(p);

	// Raavittu jää: jälkiä enimmäkseen pituussuuntaan, laitojen ja maalien edessä lunta.
	float iso = vn(p * 0.35 + 3.0) * 0.6 + vn(p * 1.1) * 0.4;
	float viillot = jaljet(p, 0.08, vec2(4.2, 0.17), 0.011, 0.75) + jaljet(p, -0.45, vec2(3.1, 0.23), 0.01, 0.7)
		+ jaljet(p, 0.72, vec2(2.4, 0.29), 0.01, 0.65) + jaljet(p, 1.5, vec2(1.9, 0.41), 0.012, 0.55);
	vec3 kuiva = raavittu * (0.965 + 0.06 * iso);
	kuiva = mix(kuiva, naarmu, clamp(viillot, 0.0, 1.0) * 0.9);
	// Syvät jarrutus- ja kaarrejäljet: tummia, kaukaa näkyviä viivoja ryppäinä. Niistä hoitamattoman jään erottaa pelin kamerasta.
	float syvat = jaljet(p + 3.3, 0.3, vec2(5.2, 0.8), 0.036, 0.6) + jaljet(p - 7.1, -1.0, vec2(3.4, 0.95), 0.03, 0.55)
		+ jaljet(p + 15.7, 1.2, vec2(4.3, 1.3), 0.042, 0.5) + 0.6 * jaljet(p - 2.9, -0.2, vec2(2.6, 0.42), 0.014, 0.6);
	kuiva = mix(kuiva, syva, 0.8 * clamp(syvat, 0.0, 1.0) * smoothstep(0.12, 0.6, vn(p * 0.27 + 21.0)));
	float maali = 1.0 - smoothstep(1.2, 3.4, length((abs(p) - vec2(puoli.x - 4.0, 0.0)) * vec2(1.0, 0.8)));
	float lumi = clamp(smoothstep(-2.4, -0.05, ulko) * 0.75 + maali * 0.5, 0.0, 1.0);
	lumi *= smoothstep(0.25, 0.75, vn(p * 2.3 + 11.0) * 0.65 + vn(p * 7.0) * 0.35 + lumi * 0.35);

	// Merkinnät (mitat kuten jaahalli_game.gd _marking).
	float ax = abs(p.x);
	float az = abs(p.y);
	float p_puna = max(viiva(ax, 0.15, d2.x), viiva(abs(ax - (puoli.x - 4.0)), 0.05, d2.x));
	float p_sini = viiva(abs(ax - 8.8), 0.15, d2.x);
	float dk = length(p);
	p_sini = max(p_sini, max(viiva(abs(dk - 4.5), 0.05, px), viiva(dk, 0.15, px)));
	vec2 pa = vec2(ax, az);
	p_puna = max(p_puna, viiva(length(pa - vec2(puoli.x - 10.0, 7.0)), 0.3, px));
	p_puna = max(p_puna, viiva(length(pa - vec2(7.3, 7.0)), 0.3, px));
	p_puna = max(p_puna, viiva(abs(length(pa - vec2(puoli.x - 10.0, 7.0)) - 4.5), 0.05, px));
	float dg = length(pa - vec2(puoli.x - 4.0, 0.0));
	float sisa = step(ax, puoli.x - 4.0);
	p_puna = max(p_puna, viiva(abs(dg - 1.805), 0.03, px) * sisa);
	float p_alue = clamp((1.78 - dg) / px + 0.5, 0.0, 1.0) * sisa * 0.8;

	// Uusi jää: märkä kalvo, jossa näkyy heikosti ajokaistan pituussuuntaa ja kuivuvia laikkuja.
	vec3 marka = uusi * (0.985 + 0.05 * vn(p * vec2(0.5, 1.7)) + 0.03 * vn(p * 2.7));

	// Merkinnät ovat jään alla: raavitun jään lumi ja jäljet peittävät ne osin, märän jään läpi ne näkyvät kirkkaina.
	float k = mix(0.62 - 0.2 * iso - 0.35 * lumi, 1.0, h);
	vec3 col = mix(mix(kuiva, naarmu, lumi * 0.8), marka, h);
	col = mix(col, alue, p_alue * k);
	col = mix(col, sini, p_sini * k);
	col = mix(col, puna, p_puna * k);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.0;

	// Kattovalaisinten heijastus: katsesäde peilataan jäästä valaisinten korkeudelle ja lähimmän valaisimen läikkä venyy katseen
	// suuntaan. Märällä jäällä terävämpi, raavitulla vain aavistus. Katto näkyy märässä jäässä vaaleana loivasta kulmasta.
	vec3 v = lp - silma;
	float matka = length(v);
	vec2 aalto = (vec2(vn(p * 5.0), vn(p * 5.0 + 31.0)) - 0.5) * mix(0.1, 0.025, h);
	vec3 r = normalize(vec3(v.x, max(-v.y, 0.001), v.z) / matka + vec3(aalto.x, 0.0, aalto.y));
	float kos = max(r.y, 0.02);
	vec2 osuma = p + r.xz * (lamppu_y / kos);
	vec2 lk = vec2(clamp(round(osuma.x / 8.0), -3.0, 3.0) * 8.0, clamp(round(osuma.y / 9.0), -1.0, 1.0) * 9.0);
	vec2 e = osuma - lk;
	vec2 suunta = normalize(r.xz + vec2(0.0001, 0.0));
	float leve = mix(1.25, 0.72, h);
	float pitkin = dot(e, suunta) / (leve * 1.9);
	float poikki = dot(e, vec2(-suunta.y, suunta.x)) / leve;
	float lampp = exp(-(pitkin * pitkin + poikki * poikki)) * step(0.5, abs(lk.x) + abs(lk.y));
	float fres = 0.04 + 0.96 * pow(1.0 - kos, 5.0);
	EMISSION = lamppu * lampp * min(fres * 16.0, 1.1) * mix(0.08, 0.7, h) + katto * fres * mix(0.02, 0.3, h);
}
