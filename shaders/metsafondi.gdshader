shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Maalattu metsälavaste (teatterilava.gd metsa) seuranäyttämöiden metsäkulissien malliin (R. Ollikainen, Aalto 2014: honkanummi ja
// järvimaisema fondissa, edessä leikatut koivu- ja mäntykulissit, joiden reuna on vedetty tummalla). kerros 0 = yöllinen fondi,
// 1 = leikattu etukulissi (puut sivuilla, lehvistökaari ylhäällä, varvikko alhaalla), 2 = kesäinen järvimaisema tuvan ikkunan takana,
// 3 = irtokuusi, 4 = irtopensas. Takapuoli on pohjustamatonta kangasta tai vaneria. Paikalliset metrit: x keskeltä, y lattiasta.

uniform int kerros = 0;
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

// Värit on laskettu sRGB:nä: Vulkan ottaa ne lineaarisina, OpenGL (selain) sellaisenaan (docs/kehitys.md).
vec3 ulos(vec3 c) {
	c = clamp(c, vec3(0.0), vec3(1.0));
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

float fbm(vec2 p) {
	return vn(p) * 0.5 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 + 9.1) * 0.2;
}

// Kuusen peitto: q = etäisyys rungosta ja korkeus tyvestä, h = korkeus, lev = puolileveys tyvellä. Positiivinen = puun päällä.
float kuusi(vec2 q, float h, float lev, float s) {
	float t = 1.0 - q.y / h;
	if (t < 0.0 || t > 1.0) { return -1.0; }
	float oksa = fract(q.y * 5.5 / sqrt(h) + abs(q.x) * 1.6 + s);
	float w = lev * pow(t, 0.85) * (0.62 + 0.42 * (1.0 - oksa)) * (0.82 + 0.36 * vn(vec2(q.y * 16.0, s * 7.0 + sign(q.x))));
	return w - abs(q.x);
}

vec3 kuusen_vari(vec2 q, float s, vec3 tumma, vec3 vaalea) {
	float v = vn(vec2(q.x * 26.0 + q.y * 9.0, q.y * 17.0 + s * 5.0));
	float oksa = fract(q.y * 5.5 + abs(q.x) * 1.6 + s);
	return mix(tumma, vaalea, clamp(0.75 * v * (1.0 - oksa) + 0.25 * smoothstep(-0.05, 0.3, q.x), 0.0, 1.0));
}

// Männyn tai koivun runko: palauttaa vec4(väri, peitto).
vec4 runko(vec2 q, float w, bool koivu, float s) {
	float x = q.x + 0.05 * sin(q.y * 1.1 + s * 6.0);
	float a = 1.0 - smoothstep(w * 0.9, w, abs(x));
	float valo = smoothstep(-w, w, x);
	vec3 c;
	if (koivu) {
		c = mix(vec3(0.42, 0.46, 0.52), vec3(0.86, 0.88, 0.86), valo) * (0.9 + 0.15 * vn(q * vec2(30.0, 60.0)));
		float laikku = smoothstep(0.62, 0.7, vn(vec2(x * 9.0 / w * 0.1 + s, q.y * 7.0 + s * 3.0))) * smoothstep(0.2, 0.5, vn(vec2(q.y * 21.0, s)));
		c = mix(c, vec3(0.1, 0.1, 0.11), laikku);
		c = mix(c, vec3(0.12, 0.11, 0.1), (1.0 - smoothstep(0.1, 0.55, q.y)) * smoothstep(0.35, 0.65, vn(q * vec2(24.0, 12.0))));
	} else {
		vec3 ala = mix(vec3(0.15, 0.12, 0.12), vec3(0.42, 0.33, 0.28), valo);
		vec3 yla = mix(vec3(0.33, 0.17, 0.12), vec3(0.78, 0.48, 0.28), valo);
		c = mix(ala, yla, smoothstep(1.5, 2.9, q.y + 0.4 * vn(q * 3.0)));
		c *= 0.72 + 0.45 * vn(vec2(x * 34.0, q.y * 9.0 + s));
	}
	return vec4(c, a);
}

vec3 yofondi(vec2 p) {
	float veto = vn(vec2(p.x * 1.6, p.y * 9.0)) * 0.6 + vn(p * vec2(5.0, 23.0)) * 0.4;
	// Taivas: syvänsininen, horisontissa kuulas vihertävä kajo.
	vec3 col = mix(vec3(0.38, 0.5, 0.54), vec3(0.09, 0.14, 0.29), smoothstep(1.9, 4.1, p.y + 0.35 * (veto - 0.5)));
	col = mix(col, vec3(0.5, 0.58, 0.6), smoothstep(0.55, 0.8, fbm(vec2(p.x * 0.45, p.y * 2.2))) * 0.25 * smoothstep(2.0, 2.8, p.y));
	vec2 tc = floor(p * 5.0);
	vec2 tf = fract(p * 5.0) - 0.5 - 0.6 * (vec2(h21(tc), h21(tc + 7.0)) - 0.5);
	col = mix(col, vec3(0.86, 0.88, 0.8), step(0.87, h21(tc + 3.0)) * (1.0 - smoothstep(0.03, 0.06, length(tf))) * smoothstep(3.0, 3.8, p.y));
	// Vaarat ja järvi.
	float vaara = 2.02 + 0.3 * vn(vec2(p.x * 0.42 + 3.0, 1.0)) + 0.09 * vn(vec2(p.x * 1.7, 4.0));
	col = mix(col, vec3(0.2, 0.29, 0.38) * (0.9 + 0.2 * veto), step(p.y, vaara));
	float ranta = 1.86 + 0.05 * vn(vec2(p.x * 2.0, 8.0));
	vec3 vesi = mix(vec3(0.24, 0.35, 0.44), vec3(0.46, 0.56, 0.6), smoothstep(0.35, 0.75, vn(vec2(p.x * 1.2, p.y * 30.0))));
	col = mix(col, vesi, step(p.y, ranta) * step(1.1, p.y));
	// Saari ja vastarannan metsä.
	for (int i = 0; i < 3; i++) {
		float c = floor(p.x / 0.21) + float(i) - 1.0;
		float s = h21(vec2(c, 11.0));
		vec2 q = vec2(p.x - (c + 0.5 + 0.5 * (s - 0.5)) * 0.21, p.y - ranta + 0.03);
		float aukko = smoothstep(0.35, 1.1, abs(p.x - 0.9));
		col = mix(col, vec3(0.13, 0.2, 0.26) * (0.85 + 0.3 * veto), step(0.0, kuusi(q, 0.24 + 0.36 * s * (0.4 + 0.6 * aukko), 0.11, s)));
	}
	// Etumaa: varvikko siveltimen täplinä, polku järvelle.
	float maa = 1.2 + 0.16 * vn(vec2(p.x * 0.9, 2.0)) + 0.12 * smoothstep(1.5, 5.0, abs(p.x - 0.7));
	float tapla = vn(p * vec2(16.0, 26.0)) * 0.6 + vn(p * vec2(37.0, 51.0)) * 0.4;
	vec3 maac = mix(vec3(0.09, 0.15, 0.12), vec3(0.3, 0.4, 0.26), tapla * smoothstep(0.0, 1.3, p.y + 0.4));
	float polku = abs(p.x - 0.75 - 0.5 * sin(p.y * 2.4)) - 0.16 - 0.5 * max(0.0, 0.95 - p.y);
	maac = mix(maac, vec3(0.42, 0.42, 0.38) * (0.8 + 0.3 * tapla), 1.0 - smoothstep(0.0, 0.14, polku + 0.14 * (tapla - 0.5)));
	col = mix(col, maac, step(p.y, maa));
	// Keskitausta: kuusia, joiden väliin jää aukko järvelle.
	for (int i = 0; i < 4; i++) {
		float c = floor(p.x / 0.62) + float(i) - 1.0;
		float s = h21(vec2(c, 5.0));
		float cx = (c + 0.5 + 0.6 * (s - 0.5)) * 0.62;
		float reuna = smoothstep(1.0, 2.3, abs(cx - 0.9));
		if (reuna < 0.1) { continue; }
		vec2 q = vec2(p.x - cx, p.y - 1.05 - 0.25 * s);
		float m = kuusi(q, (1.3 + 1.6 * h21(vec2(c, 9.0))) * (0.55 + 0.45 * reuna), 0.42, s);
		if (m > 0.0) { col = kuusen_vari(q, s, vec3(0.07, 0.14, 0.15), vec3(0.2, 0.34, 0.3)); }
	}
	// Etummaiset hongat ja koivut.
	for (int i = 0; i < 3; i++) {
		float c = floor(p.x / 1.15) + float(i) - 1.0;
		float s = h21(vec2(c, 2.0));
		float cx = (c + 0.5 + 0.55 * (s - 0.5)) * 1.15;
		if (abs(cx - 0.8) < 1.35) { continue; }
		bool koivu = h21(vec2(c, 7.7)) > 0.6;
		float tyvi = 0.62 + 0.4 * h21(vec2(c, 3.3));
		vec2 q = vec2(p.x - cx, p.y - tyvi);
		if (q.y > 0.0) {
			vec4 r = runko(q, (koivu ? 0.07 : 0.1) * (1.1 - 0.12 * q.y), koivu, s);
			col = mix(col, r.rgb * 0.82, r.a);
		}
		// Latvus: tupsuja, joissa valo yläpinnalla.
		vec2 lq = (p - vec2(cx + 0.1 * (s - 0.5), koivu ? 3.9 : 4.35)) / vec2(0.85, koivu ? 1.15 : 0.75);
		float lat = fbm(p * vec2(4.2, 6.5) + s * 9.0) + 0.42 - 0.75 * dot(lq, lq);
		if (lat > 0.5) {
			float v = vn(p * vec2(30.0, 24.0) + s) * 0.7 + 0.5 * smoothstep(0.5, 0.7, lat) * vn(p * vec2(9.0, 12.0) + vec2(0.0, 0.4));
			col = mix(vec3(0.06, 0.13, 0.13), koivu ? vec3(0.34, 0.46, 0.3) : vec3(0.22, 0.38, 0.33), v);
		}
	}
	return col;
}

// Etukulissin muoto: palauttaa väri ja signeerattu reunaetäisyys (positiivinen = kulissia).
vec4 etukulissi(vec2 p) {
	float m = -1.0;
	vec3 col = vec3(0.1, 0.16, 0.12);
	float tapla = vn(p * vec2(13.0, 19.0)) * 0.6 + vn(p * vec2(31.0, 41.0)) * 0.4;
	// Lehvistökaari: sivuilla alas, keskellä korkealla.
	float kaari = 4.42 - 1.35 * pow(abs(p.x) / 5.6, 3.0) + 0.42 * (fbm(p * vec2(1.7, 1.1) + 2.0) - 0.5) + 0.16 * (vn(p * vec2(8.0, 6.0)) - 0.5);
	float l = p.y - kaari;
	if (l > 0.0) {
		m = l;
		float v = tapla * (0.55 + 0.45 * vn(p * 3.1));
		col = mix(vec3(0.05, 0.12, 0.1), vec3(0.4, 0.52, 0.28), v * smoothstep(-0.1, 0.55, l + 0.35 * tapla));
	}
	// Sivupuut: [x, leveys, koivu] vasemmalla kaksi koivua ja honka, oikealla honka ja kaksi koivua.
	vec4 puut[6] = vec4[6](vec4(-5.25, 0.15, 0.0, 0.1), vec4(-4.45, 0.13, 1.0, 0.4), vec4(-3.85, 0.085, 1.0, 0.8), vec4(4.05, 0.09, 1.0, 0.3), vec4(4.6, 0.16, 0.0, 0.6),
		vec4(5.3, 0.12, 1.0, 0.9));
	for (int i = 0; i < 6; i++) {
		vec2 q = vec2(p.x - puut[i].x, p.y);
		float w = puut[i].y * (1.12 - 0.05 * p.y) + 0.06 * smoothstep(0.35, 0.0, p.y);
		vec4 r = runko(q, w, puut[i].z > 0.5, puut[i].w);
		float d = w - abs(q.x + 0.05 * sin(q.y * 1.1 + puut[i].w * 6.0));
		if (d > 0.0) {
			if (l <= 0.0 || tapla < 0.55) { col = r.rgb; }
			m = max(m, d);
		}
	}
	// Varvikko ja kivet alhaalla.
	float korko = 0.26 + 0.34 * smoothstep(1.6, 5.2, abs(p.x)) + 0.32 * (fbm(vec2(p.x * 1.3, 0.5)) - 0.35) + 0.07 * vn(vec2(p.x * 13.0, 3.0));
	float g = korko - p.y;
	if (g > 0.0) {
		m = max(m, g);
		col = mix(vec3(0.05, 0.11, 0.07), vec3(0.34, 0.44, 0.22), tapla * smoothstep(0.45, 0.0, g));
		col = mix(col, vec3(0.55, 0.3, 0.32), step(0.8, vn(p * 27.0)) * step(0.45, vn(p * 2.0)) * 0.6);  // kanervaa
		float kivi = 1.0 - length((p - vec2(-2.75, 0.02)) / vec2(0.52, 0.34));
		float kivi2 = 1.0 - length((p - vec2(3.05, 0.0)) / vec2(0.4, 0.27));
		if (max(kivi, kivi2) > 0.0) { col = mix(vec3(0.17, 0.19, 0.23), vec3(0.52, 0.55, 0.56), smoothstep(0.0, 0.4, p.y + 0.22 * (tapla - 0.4))); }
	}
	return vec4(col, m);
}

vec3 kesa(vec2 p) {
	float veto = vn(vec2(p.x * 5.0, p.y * 30.0));
	vec3 col = mix(vec3(0.82, 0.85, 0.8), vec3(0.42, 0.56, 0.7), smoothstep(-0.1, 0.75, p.y));
	col = mix(col, vec3(0.58, 0.6, 0.66), smoothstep(0.45, 0.7, fbm(vec2(p.x * 2.0, p.y * 4.0) + 5.0)) * smoothstep(0.1, 0.4, p.y));  // ukkospilvi
	col = mix(col, vec3(0.3, 0.42, 0.44) * (0.9 + 0.2 * veto), step(p.y, 0.02 + 0.1 * vn(vec2(p.x * 3.0, 2.0))));
	col = mix(col, mix(vec3(0.44, 0.58, 0.66), vec3(0.8, 0.86, 0.86), smoothstep(0.5, 0.8, veto)), step(p.y, -0.06) * step(-0.34, p.y));
	float t = vn(p * vec2(40.0, 60.0));
	col = mix(col, mix(vec3(0.34, 0.46, 0.18), vec3(0.72, 0.7, 0.32), t), step(p.y, -0.32 + 0.05 * vn(vec2(p.x * 5.0, 1.0))));
	vec4 r = runko(vec2(p.x + 0.42, p.y + 0.6), 0.035, true, 0.3);
	col = mix(col, r.rgb, r.a);
	float lat = fbm(p * vec2(9.0, 8.0)) + 0.3 - 1.2 * length((p - vec2(-0.4, 0.62)) / vec2(0.62, 0.55));
	col = mix(col, mix(vec3(0.24, 0.38, 0.14), vec3(0.62, 0.72, 0.3), vn(p * 60.0)), step(0.0, lat));
	return col;
}

void vertex() {
	lp = VERTEX + ofs;
}

void fragment() {
	vec2 p = lp.xy;
	float px = max(fwidth(p.x), fwidth(p.y));
	vec3 col;
	float m = 1.0;
	if (kerros == 0) {
		col = yofondi(p);
	} else if (kerros == 1) {
		vec4 e = etukulissi(p);
		col = e.rgb;
		m = e.a;
	} else if (kerros == 2) {
		col = kesa(p);
	} else if (kerros == 3) {
		m = max(kuusi(p, 1.95, 0.62, 0.35), 0.055 - abs(p.x) - 5.0 * max(0.0, p.y - 0.4));
		col = p.y < 0.13 ? vec3(0.3, 0.22, 0.16) : kuusen_vari(p, 0.35, vec3(0.05, 0.12, 0.09), vec3(0.32, 0.48, 0.26));
	} else {
		float reuna = 0.62 * sqrt(max(0.0, 1.0 - p.x * p.x / 0.42)) * (0.75 + 0.5 * fbm(vec2(p.x * 5.0, 2.0)));
		m = min(reuna - p.y, 0.68 - abs(p.x));
		float t = vn(p * vec2(23.0, 29.0)) * 0.6 + vn(p * 51.0) * 0.4;
		col = mix(vec3(0.06, 0.13, 0.08), vec3(0.42, 0.52, 0.26), t * smoothstep(0.0, 0.5, p.y + 0.2));
	}
	if (kerros == 1 || kerros >= 3) {
		if (m < 0.0) { discard; }
		col = mix(vec3(0.03, 0.04, 0.04), col, smoothstep(0.008, 0.016 + px, m));  // reuna vedetty mustalla
	}
	if (!FRONT_FACING) {
		vec3 raaka = kerros == 0 ? vec3(0.68, 0.61, 0.48) : vec3(0.7, 0.55, 0.36);
		col = raaka * (0.88 + 0.16 * vn(p * vec2(3.0, 40.0)));
	}
	// Kankaan laineilu ja vuosien kiillottuneet kohdat.
	col *= 0.95 + 0.1 * vn(vec2(p.x * 1.4, p.y * 0.35 + 2.0));
	ALBEDO = ulos(col);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
