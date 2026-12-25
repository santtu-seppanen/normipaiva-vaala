shader_type spatial;
// Taidemuseon öljymaalaukset (taidemuseo_interior.gd): aihe lasketaan teos()-funktiossa ja maalataan siveltimenvedoiksi.
// Jokainen veto ottaa värin yhdestä pisteestä, ja vedon harjanjälki kohottaa pintaa, joten valo tarttuu maaliin.
// AIHE valitaan käännösaikana (taidemuseo_interior.gd _maalausvarjostin), ei uniformilla: kortti laskee vain yhden aiheen, ja
// lavapipe (testien ohjelmistopiirturi) kaatui uniformilla haarautuvaan valintaan.
// AIHE 0 maisema (siemen > 4: järvenselkä ja purjevene), 1 abstrakti (> 5: sininen), 2 pakkasaamu (> 6: uittotukit), 3 katu sateessa.
#ifndef AIHE
#define AIHE 0
#endif
uniform float seed = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Kuusi: huippu kohdassa h, leveys w. Palauttaa peiton.
float kuusi(vec2 uv, vec2 h, float korkeus, float w) {
	float t = (uv.y - h.y) / korkeus;
	if (t < 0.0 || t > 1.0) {
		return 0.0;
	}
	float reuna = w * t * (0.75 + 0.35 * abs(fract(t * 6.0) - 0.2));
	return step(abs(uv.x - h.x), reuna);
}

vec3 maisema(vec2 uv) {
	bool selka = seed > 4.0;
	float ranta = selka ? 0.46 : 0.62;
	vec2 aurinko = selka ? vec2(0.3, 0.33) : vec2(0.66, 0.4);
	vec3 col = mix(vec3(0.24, 0.3, 0.55), vec3(0.96, 0.62, 0.3), smoothstep(0.0, ranta * 0.95, uv.y));
	col = mix(col, vec3(0.99, 0.83, 0.5), exp(-length((uv - aurinko) * vec2(1.0, 1.7)) * 5.0));
	float pilvi = noise(vec2(uv.x * 4.0 + seed, uv.y * 17.0));
	col = mix(col, vec3(0.86, 0.38, 0.38), smoothstep(0.55, 0.85, pilvi) * 0.75 * smoothstep(0.45, 0.05, uv.y));
	col = mix(col, vec3(1.0, 0.93, 0.7), smoothstep(0.052, 0.042, length((uv - aurinko) * vec2(1.35, 1.0))));
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float harja = ranta - (selka ? 0.035 : 0.17) + f * (selka ? 0.013 : 0.055) + (selka ? 0.012 : 0.05) * sin(uv.x * (4.0 + f * 2.3) + seed * 3.0 + f * 2.0)
			+ 0.012 * noise(vec2(uv.x * 40.0, f));
		if (uv.y > harja) {
			col = mix(vec3(0.42, 0.4, 0.58), vec3(0.09, 0.2, 0.19), f * 0.5);
		}
	}
	if (uv.y > ranta) {
		float d = (uv.y - ranta) / (1.0 - ranta);
		col = mix(vec3(0.9, 0.55, 0.36), vec3(0.13, 0.2, 0.4), smoothstep(0.0, 0.85, d));
		float vako = noise(vec2(uv.x * 9.0, uv.y * 70.0));
		col = mix(col, vec3(1.0, 0.84, 0.5), smoothstep(0.05 + d * 0.1, 0.0, abs(uv.x - aurinko.x) - 0.012) * step(0.35, vako));
		col = mix(col, vec3(0.1, 0.16, 0.32), 0.45 * smoothstep(0.6, 0.8, vako) * d);
	}
	if (selka) {  // purjevene
		vec2 v = uv - vec2(0.63, 0.55);
		if (v.y < 0.0 && v.y > -0.24 && v.x > 0.0 && v.x < 0.1 * (1.0 + v.y / 0.24)) {
			col = vec3(0.97, 0.94, 0.86);
		}
		if (v.y < 0.0 && v.y > -0.2 && v.x < -0.008 && v.x > -0.07 * (1.0 + v.y / 0.2)) {
			col = vec3(0.86, 0.8, 0.74);
		}
		if (v.y > 0.0 && v.y < 0.035 && abs(v.x) < 0.1 - v.y) {
			col = vec3(0.42, 0.15, 0.1);
		}
	} else {
		float maa = 0.86 + 0.05 * sin(uv.x * 4.0 + 1.0);
		for (int k = 0; k < 5; k++) {
			float f = float(k);
			vec2 h = vec2(0.06 + f * 0.075 + 0.02 * sin(f * 5.0), 0.42 + 0.13 * hash(vec2(f, 3.0)));
			col = mix(col, vec3(0.05, 0.11, 0.1), kuusi(uv, h, 0.94 - h.y, 0.055));
		}
		if (uv.y > maa) {
			col = vec3(0.09, 0.13, 0.09);
		}
		vec2 m = uv - vec2(0.8, 0.86);  // punainen rantasauna, ikkunassa valo
		if (abs(m.x) < 0.075 && m.y > -0.075 && m.y < 0.02) {
			col = vec3(0.5, 0.12, 0.09);
		}
		if (m.y < -0.075 && m.y > -0.135 && abs(m.x) < 0.095 * (m.y + 0.135) / 0.06) {
			col = vec3(0.13, 0.1, 0.12);
		}
		if (abs(m.x + 0.02) < 0.016 && abs(m.y + 0.035) < 0.018) {
			col = vec3(1.0, 0.85, 0.4);
		}
	}
	return col;
}

vec3 abstrakti(vec2 uv) {
	bool sini = seed > 5.0;
	vec3 pohja = sini ? vec3(0.9, 0.88, 0.8) : vec3(0.93, 0.87, 0.74);
	vec3 a = sini ? vec3(0.08, 0.22, 0.58) : vec3(0.8, 0.1, 0.07);
	vec3 b = sini ? vec3(0.35, 0.62, 0.82) : vec3(0.95, 0.42, 0.12);
	vec3 col = mix(pohja, pohja * 0.86, noise(uv * 3.0 + seed));
	vec2 c = sini ? vec2(0.2, 0.95) : vec2(0.15, 1.05);
	for (int k = 0; k < 4; k++) {
		float f = float(k);
		float r = 0.34 + f * 0.2 + 0.03 * sin(uv.x * 7.0 + f * 2.0 + seed);
		float e = abs(length((uv - c) * vec2(1.0, 0.85)) - r);
		col = mix(col, mix(a, b, fract(f * 0.5 + 0.1) * 1.4), smoothstep(0.075 - f * 0.012, 0.055 - f * 0.012, e) * step(0.12 + 0.05 * f, uv.x + 0.4 * noise(uv * 20.0 + f)));
	}
	col = mix(col, vec3(0.95, 0.74, 0.16), smoothstep(0.1, 0.09, length((uv - vec2(0.76, 0.26)) * vec2(1.35, 1.0))));
	col = mix(col, vec3(0.07, 0.07, 0.09), smoothstep(0.014, 0.008, abs(uv.y - 0.72 + 0.42 * uv.x - 0.05 * sin(uv.x * 11.0))));
	col = mix(col, vec3(0.07, 0.07, 0.09), smoothstep(0.02, 0.013, abs(uv.x - 0.55 - 0.1 * uv.y)) * step(0.4, uv.y));
	return col;
}

vec3 talvi(vec2 uv) {
	vec3 col = mix(vec3(0.42, 0.55, 0.8), vec3(0.98, 0.74, 0.68), smoothstep(0.0, 0.55, uv.y));
	if (seed > 6.0) {  // uittotukit: joki, rantametsä ja tukkilautta
		if (uv.y > 0.26 + 0.03 * noise(vec2(uv.x * 30.0, 1.0)) - 0.05 * sin(uv.x * 4.0)) {
			col = vec3(0.1, 0.2, 0.15);
		}
		if (uv.y > 0.36) {
			col = mix(vec3(0.42, 0.55, 0.62), vec3(0.1, 0.22, 0.32), smoothstep(0.36, 1.0, uv.y));
			col = mix(col, vec3(0.75, 0.82, 0.85), 0.6 * smoothstep(0.7, 0.85, noise(vec2(uv.x * 7.0, uv.y * 50.0))));
		}
		for (int k = 0; k < 7; k++) {
			float f = float(k);
			float y = 0.47 + f * 0.072;
			float x0 = 0.04 + 0.3 * hash(vec2(f, 2.0));
			float d = abs(uv.y - y - 0.05 * (uv.x - 0.5) * sin(f * 3.0));
			if (d < 0.024 && uv.x > x0 && uv.x < x0 + 0.62) {
				col = mix(vec3(0.68, 0.45, 0.24), vec3(0.3, 0.17, 0.09), smoothstep(-0.02, 0.024, uv.y - y));
				if (uv.x > x0 + 0.59) {
					col = vec3(0.88, 0.7, 0.44);
				}
			}
		}
		return col;
	}
	col = mix(col, vec3(1.0, 0.92, 0.72), exp(-length((uv - vec2(0.24, 0.42)) * vec2(1.0, 1.6)) * 8.0));
	float metsa = 0.45 + 0.02 * noise(vec2(uv.x * 45.0, 2.0)) + 0.02 * sin(uv.x * 5.0);
	if (uv.y > metsa) {
		col = vec3(0.4, 0.46, 0.63);
	}
	float hanki = 0.55 + 0.03 * sin(uv.x * 5.0 + 1.0);
	if (uv.y > hanki) {
		col = mix(vec3(0.99, 0.87, 0.83), vec3(0.62, 0.72, 0.9), smoothstep(hanki, 1.0, uv.y));
		col = mix(col, vec3(0.45, 0.56, 0.82), 0.7 * smoothstep(0.58, 0.72, noise(vec2(uv.x * 3.0 + uv.y * 6.0, uv.y * 13.0))));
	}
	vec2 m = uv - vec2(0.36, 0.6);  // harmaa pirtti, luminen katto, savu ja valo ikkunassa
	if (abs(m.x) < 0.085 && m.y > -0.07 && m.y < 0.025) {
		col = vec3(0.36, 0.25, 0.2);
	}
	if (m.y < -0.065 && m.y > -0.135 && abs(m.x) < 0.11 * (m.y + 0.145) / 0.08) {
		col = vec3(0.97, 0.96, 0.99);
	}
	if (abs(m.x - 0.03) < 0.018 && abs(m.y + 0.03) < 0.02) {
		col = vec3(1.0, 0.8, 0.32);
	}
	float savu = abs(m.x + 0.03 - 0.05 * sin(m.y * 14.0) + m.y * 0.15);
	if (m.y < -0.13 && savu < 0.012 - m.y * 0.045) {
		col = mix(col, vec3(0.97, 0.93, 0.93), 0.75);
	}
	for (int k = 0; k < 6; k++) {
		float f = float(k);
		float iso = 0.3 + 0.24 * hash(vec2(f, seed));
		vec2 h = vec2(k < 2 ? 0.05 + f * 0.1 : 0.56 + (f - 2.0) * 0.115, 0.78 - iso + 0.05 * sin(f * 4.0));
		if (kuusi(uv, h, iso, 0.075) > 0.5) {
			float t = (uv.y - h.y) / iso;
			col = mix(vec3(0.12, 0.24, 0.27), vec3(0.95, 0.95, 1.0), step(0.5, fract(t * 6.0 + 0.1)) * step(-0.018, h.x - uv.x));
		}
	}
	return col;
}

vec3 katu(vec2 uv) {
	vec3 col = mix(vec3(0.24, 0.3, 0.42), vec3(0.62, 0.6, 0.62), smoothstep(0.0, 0.5, uv.y));
	bool heijastus = uv.y > 0.68;
	vec2 p = uv;
	if (heijastus) {  // märkä katu peilaa talot väreilevänä
		p.y = 0.68 - (uv.y - 0.68) * 1.5;
		p.x += 0.012 * sin(uv.y * 90.0) + 0.02 * (noise(vec2(uv.x * 4.0, uv.y * 40.0)) - 0.5);
	}
	float bx = floor(p.x * 5.0);
	float katto = 0.16 + 0.17 * hash(vec2(bx, seed));
	vec2 q = vec2(fract(p.x * 5.0), p.y);
	if (p.y > katto) {
		float h = hash(vec2(bx, 2.0));
		col = h < 0.33 ? vec3(0.83, 0.62, 0.28) : (h < 0.66 ? vec3(0.62, 0.26, 0.2) : vec3(0.78, 0.76, 0.66));
		col *= 0.85 + 0.15 * q.x;
		if (p.y < katto + 0.035) {
			col = vec3(0.16, 0.16, 0.2);
		}
		vec2 w = vec2(fract(q.x * 3.0), fract((p.y - katto) * 9.0));
		if (w.x > 0.28 && w.x < 0.72 && w.y > 0.38 && w.y < 0.82 && p.y > katto + 0.05 && p.y < 0.55) {
			col = hash(vec2(bx * 3.0 + floor(q.x * 3.0), floor((p.y - katto) * 9.0))) > 0.45 ? vec3(1.0, 0.8, 0.36) : vec3(0.2, 0.26, 0.36);
		}
		if (p.y > 0.57 && q.x > 0.08 && q.x < 0.92) {
			col = mix(vec3(1.0, 0.86, 0.5), vec3(0.95, 0.6, 0.25), q.x);
		}
	}
	if (heijastus) {
		col = mix(col * 0.72, vec3(0.13, 0.15, 0.2), 0.35 + 0.35 * smoothstep(0.68, 1.0, uv.y));
	}
	for (int k = 0; k < 2; k++) {  // kulkijat sateenvarjojen alla
		float f = float(k);
		vec2 m = (uv - vec2(0.34 + f * 0.36, 0.8 + f * 0.07)) / (0.85 + f * 0.3);
		if (abs(m.x) < 0.02 + 0.012 * smoothstep(-0.12, 0.0, m.y) && m.y > -0.17 && m.y < 0.0) {
			col = vec3(0.09, 0.09, 0.13);
		}
		if (m.y < -0.15 && length((m - vec2(0.0, -0.15)) * vec2(1.0, 1.25)) < 0.085) {
			col = f < 0.5 ? vec3(0.78, 0.1, 0.1) : vec3(0.1, 0.25, 0.5);
		}
	}
	if (fract(uv.x * 26.0 + uv.y * 4.0 + 0.3 * noise(uv * 9.0)) < 0.07 && noise(uv * vec2(60.0, 9.0)) > 0.45) {
		col = mix(col, vec3(0.86, 0.89, 0.95), 0.4);
	}
	return col;
}

vec3 teos(vec2 uv) {
#if AIHE == 0
	return maisema(uv);
#elif AIHE == 1
	return abstrakti(uv);
#elif AIHE == 2
	return talvi(uv);
#else
	return katu(uv);
#endif
}

// Vetojen suunnan vaihtelu: abstraktissa isompi.
#if AIHE == 1
#define KAANTO 3.6
#else
#define KAANTO 1.3
#endif

// Yksi vetokerros: jokaisessa ruudussa yksi veto, jonka väri tulee vedon keskeltä. rgb = väri, a = maalin paksuus.
void vedot(vec2 uv, vec2 tiheys, float siemen, inout vec4 maali) {
	vec2 g = uv * tiheys;
	vec2 i0 = floor(g);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 i = i0 + vec2(float(x), float(y));
			float h = hash(i + siemen);
			vec2 c = i + 0.5 + 0.7 * (vec2(h, hash(i.yx + siemen + 7.0)) - 0.5);
			float kulma = (noise(c * 0.23 + siemen) - 0.5) * KAANTO;
			vec2 d = g - c;
			d = vec2(d.x * cos(kulma) + d.y * sin(kulma), -d.x * sin(kulma) + d.y * cos(kulma));
			float harjakset = noise(vec2(d.x * 1.3 + h * 40.0, d.y * 13.0 + h * 90.0));
			float peitto = 1.0 - smoothstep(0.7, 0.95, length(d * vec2(0.85, 1.55)) + 0.45 * (harjakset - 0.5));
			if (peitto > 0.01) {
				vec3 v = teos(clamp(c / tiheys, 0.0, 1.0));
				v *= 0.93 + 0.14 * h;
				maali = mix(maali, vec4(v, 0.35 + 0.65 * harjakset), peitto);
			}
		}
	}
}

void fragment() {
	vec4 maali = vec4(teos(UV), 0.3);
	vedot(UV, vec2(26.0, 30.0), 1.7 + seed, maali);
	vedot(UV, vec2(52.0, 58.0), 5.3 + seed, maali);
	float lahella = 1.0 - smoothstep(3.0, 7.0, -VERTEX.z);
	vec2 dk = vec2(dFdx(maali.a), dFdy(maali.a));
	NORMAL = normalize(NORMAL - vec3(dk.x, -dk.y, 0.0) * 0.55 * lahella);
	float kangas = 0.97 + 0.03 * sin(UV.x * 900.0) * sin(UV.y * 700.0) * lahella;
	vec3 lin = OUTPUT_IS_SRGB ? maali.rgb * kangas : pow(maali.rgb * kangas, vec3(2.2));  // OpenGL (selain) ottaa värin sRGB:nä
	ALBEDO = lin * 0.75;
	EMISSION = lin * 0.38;  // taulun oma valo: aihe erottuu myös hämärällä seinällä
	ROUGHNESS = 0.42;
	SPECULAR = 0.35;
}
