shader_type spatial;
render_mode diffuse_burley;
// Kansannäytelmän tupalavaste (teatterilava.gd tupa ja uuni): aihe 0 = hirsiseinä maalattuna kankaalle, joka on pingotettu
// puukehikoille (lohkojen saumat, siveltimenvedot, kolhiintunut alareuna), 1 = kalkittu muuri, 2 = ryijy, 3 = pohjustamaton kangas.
// Seinän takapuoli (paikallinen -Z) on raakaa kangasta, josta maali kuultaa läpi. Esikuva: seuranäyttämöiden maalatut hirsikulissit
// (R. Ollikainen, Suomalainen ideaalimaisema näyttämön tyyppikulisseissa, Aalto 2014).

uniform int aihe = 0;
uniform vec3 ofs = vec3(0.0);
uniform float lohko = 2.24;     // kulissilohkon leveys (m)
uniform float puoli = 5.6;      // seinän puolileveys
uniform vec2 koko = vec2(1.3, 1.7);  // ryijy
varying vec3 lp;
varying vec3 ln;

const float HIRSI = 0.31;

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

// Värit on laskettu sRGB:nä: Vulkan ottaa ne lineaarisina, OpenGL (selain) sellaisenaan (docs/kehitys.md).
vec3 ulos(vec3 c) {
	c = clamp(c, vec3(0.0), vec3(1.0));
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

vec3 kangas(vec2 uv, float px) {
	float d = 1.0 - smoothstep(0.25, 0.9, px * 260.0);
	float kude = mix(0.5, vn(uv * vec2(260.0, 40.0)) * 0.5 + vn(uv * vec2(40.0, 260.0)) * 0.5, d);
	vec3 c = vec3(0.7, 0.63, 0.5) * (0.86 + 0.24 * kude) * (0.92 + 0.12 * vn(uv * 1.7));
	return mix(c, c * vec3(0.8, 0.7, 0.55), smoothstep(0.62, 0.8, vn(uv * 0.9 + 5.0)) * 0.5);
}

vec3 hirsi(vec2 uv, vec2 duv) {
	float px = max(duv.x, duv.y);
	float lk = floor((uv.x + puoli) / lohko);
	// Lohkot on maalattu lattialla erikseen: hirret eivät osu saumoissa aivan kohdakkain, ja sävy vaihtuu hieman.
	float y = uv.y + (h21(vec2(lk, 1.7)) - 0.5) * 0.03 + 0.022 * (vn(vec2(uv.x * 0.7, uv.y * 0.6)) - 0.5);
	float r = floor(y / HIRSI);
	float f = fract(y / HIRSI);
	float jatkos = (h21(vec2(r, 8.3)) - 0.5) * 8.0;
	float pala = step(jatkos, uv.x) + r * 2.0;
	// Pyöreys maalattu muutamalla sävyllä: valo ylhäältä, alaosa umbraa, siveltimenveto pitkin hirttä.
	float d_v = 1.0 - smoothstep(0.25, 0.9, px * 60.0);
	float veto = mix(0.5, vn(vec2(uv.x * 2.1 + pala * 7.0, y * 60.0)), d_v);
	float veto2 = vn(vec2(uv.x * 1.1 + pala * 3.0, y * 17.0));
	float s = smoothstep(0.0, 0.62, f + (veto2 - 0.5) * 0.28) * (1.0 - 0.55 * smoothstep(0.84, 1.0, f));
	s = mix(s, floor(s * 5.0 + veto) / 5.0, 0.45);
	vec3 umbra = vec3(0.27, 0.17, 0.1);
	vec3 okra = vec3(0.66, 0.46, 0.26);
	vec3 col = mix(umbra, okra, s) * (0.84 + 0.3 * h21(vec2(pala, 2.9))) * (0.9 + 0.2 * veto);
	col = mix(col, vec3(0.8, 0.62, 0.38), smoothstep(0.62, 0.8, veto2) * smoothstep(0.5, 0.65, f) * (1.0 - smoothstep(0.75, 0.88, f)) * 0.55);
	// Halkeamat ja oksat.
	float hy = 0.42 + 0.2 * (vn(vec2(uv.x * 0.8, pala)) - 0.5) + 0.14 * (h21(vec2(pala, 5.0)) - 0.5);
	float halk = (1.0 - smoothstep(0.012, 0.03 + px * 3.0, abs(f - hy))) * smoothstep(0.42, 0.55, vn(vec2(uv.x * 0.9 + pala * 4.0, 1.0)));
	col = mix(col, vec3(0.13, 0.08, 0.05), halk * 0.75);
	vec2 ok = vec2((fract(uv.x / 1.15 + h21(vec2(r, 4.4))) - 0.5) * 1.15, (f - 0.35 - 0.35 * h21(vec2(r, 6.1))) * HIRSI);
	float od = length(ok * vec2(1.0, 1.35));
	float on = step(0.4, h21(vec2(floor(uv.x / 1.15 + h21(vec2(r, 4.4))), r)));
	col = mix(col, vec3(0.2, 0.11, 0.06), on * (1.0 - smoothstep(0.02, 0.034, od)) * 0.8);
	col = mix(col, vec3(0.24, 0.14, 0.08), on * (1.0 - smoothstep(0.004, 0.012, abs(od - 0.046))) * 0.45);
	// Sammalrive hirsien välissä.
	float rive = 1.0 - smoothstep(0.045, 0.1 + 0.05 * veto2, f);
	col = mix(col, mix(vec3(0.13, 0.12, 0.07), vec3(0.3, 0.29, 0.16), veto2 * veto), rive * 0.9);
	// Salvos seinän päissä: poikittaisten hirsien päät maalattuina.
	float sx = abs(uv.x) - (puoli - 0.27);
	if (sx > -0.17) {
		float e = length(vec2(sx / 0.15, (f - 0.5) / 0.46));
		vec3 paa = vec3(0.72, 0.54, 0.33) * (0.8 + 0.25 * sin(e * 22.0 + vn(uv * 9.0) * 3.0)) * (0.85 + 0.3 * f);
		col = mix(vec3(0.16, 0.1, 0.06), paa, 1.0 - smoothstep(0.92, 1.0, e));
	}
	// Uunin noki ja kuluneet kohdat: alareunasta maali on kolhiintunut pohjusteelle.
	float noki = smoothstep(1.25, 0.2, abs(uv.x + 3.5)) * smoothstep(1.6, 4.2, uv.y);
	col *= 1.0 - 0.5 * noki;
	float kolhu = smoothstep(0.7, 0.8, vn(uv * vec2(6.0, 11.0)) + 0.32 * (1.0 - smoothstep(0.0, 0.34, uv.y)) - 0.12);
	col = mix(col, vec3(0.74, 0.68, 0.56), kolhu * (1.0 - smoothstep(0.18, 0.42, uv.y)) * 0.8);
	// Lohkojen saumat ja kehikon naulat reunassa.
	float u = (uv.x + puoli) / lohko;
	col *= 1.0 - 0.6 * sauma(u + 0.0025, 0.005, max(duv.x / lohko, 0.0001));
	float nx = (abs(fract(u + 0.5) - 0.5) * lohko - 0.035);
	float ny = (fract(uv.y / 0.22) - 0.5) * 0.22;
	col = mix(col, vec3(0.2, 0.14, 0.1), (1.0 - smoothstep(0.004, 0.008 + px, length(vec2(nx, ny)))) * 0.5 * d_v);
	return col;
}

vec3 kalkki(vec2 uv, float px) {
	vec2 t = uv / vec2(0.27, 0.085);
	t.x += mod(floor(t.y), 2.0) * 0.5;
	vec2 f = fract(t);
	float s = smoothstep(0.0, 0.06, min(f.x, 1.0 - f.x)) * smoothstep(0.0, 0.17, min(f.y, 1.0 - f.y));
	float d = 1.0 - smoothstep(0.3, 1.0, px / 0.085);
	float veto = vn(uv * vec2(9.0, 22.0)) * 0.6 + vn(uv * vec2(31.0, 7.0)) * 0.4;
	vec3 col = vec3(0.86, 0.83, 0.75) * (0.84 + 0.2 * veto);
	col *= mix(1.0, 0.84 + 0.16 * s, d);
	col = mix(col, col * vec3(0.94, 0.88, 0.78), h21(floor(t)) * 0.5 * d);
	float lohjennut = smoothstep(0.76, 0.84, vn(uv * 4.0 + 2.0));
	col = mix(col, vec3(0.62, 0.34, 0.24) * (0.8 + 0.3 * veto), lohjennut * 0.65);
	return col;
}

vec3 ryijy(vec2 p, float px) {
	vec2 q = p / (koko * 0.5);        // -1..1
	vec2 a = abs(p);
	vec3 pun = vec3(0.5, 0.12, 0.1);
	vec3 kul = vec3(0.8, 0.6, 0.24);
	vec3 sin_ = vec3(0.15, 0.24, 0.38);
	vec3 vih = vec3(0.24, 0.36, 0.2);
	vec3 luu = vec3(0.86, 0.8, 0.64);
	vec3 col = pun;
	float rx = koko.x * 0.5 - a.x;
	float ry = koko.y * 0.5 - a.y;
	float r = min(rx, ry);
	if (r < 0.17) {  // reunus: sininen, jossa kultaiset vinoneliöt
		col = sin_;
		vec2 m = rx < ry ? vec2(rx, p.y) : vec2(ry, p.x);
		float v = abs(m.x - 0.085) + abs(fract(m.y / 0.13) - 0.5) * 0.13;
		col = mix(col, kul, step(v, 0.052));
		col = mix(col, pun, step(v, 0.024));
		if (r < 0.022 || r > 0.148) { col = luu; }
	} else {
		// Elämänpuu: ruukku, runko, kaartuvat oksat ja tulppaanit, puolelta toiselle peilattuna, sekä vuosiluvun paikalla ruudut.
		float y = p.y + koko.y * 0.5;
		if (a.x < 0.02 && y > 0.36 && y < koko.y - 0.34) { col = vih; }
		for (int i = 0; i < 4; i++) {
			float y0 = 0.52 + float(i) * 0.24;
			float ox = 0.31 - 0.045 * float(i);
			float ky = y0 + a.x * a.x * 1.6;
			if (a.x < ox && abs(y - ky) < 0.014) { col = vih; }
			vec2 k = vec2(a.x - ox, y - (y0 + ox * ox * 1.6 + 0.05));
			float ku = abs(k.x) * 1.25 + abs(k.y);
			vec3 kc = i % 2 == 0 ? kul : luu;
			col = mix(col, kc, step(ku, 0.075));
			col = mix(col, sin_, step(ku, 0.035));
			vec2 l = vec2(a.x - ox * 0.55, y - (y0 + ox * ox * 0.48 - 0.05));
			col = mix(col, vih * 1.35, step(length(l * vec2(1.0, 1.9)), 0.045));
		}
		float la = abs(p.x) * 1.1 + abs(y - (koko.y - 0.31));
		col = mix(col, kul, step(la, 0.12));
		col = mix(col, pun, step(la, 0.07));
		col = mix(col, luu, step(la, 0.03));
		if (y > 0.2 && y < 0.38 && a.x < 0.09 + (y - 0.2) * 0.45) { col = kul; }
		if (y > 0.25 && y < 0.3 && a.x < 0.1) { col = sin_; }
	}
	// Nukkarivit vaakaan, tupsut ja haalistuminen.
	float d = 1.0 - smoothstep(0.3, 1.0, px * 55.0);
	float rivi = mix(0.6, fract(p.y * 55.0 + vn(p * 40.0) * 0.7), d);
	col *= 0.72 + 0.36 * rivi;
	col *= 0.88 + 0.22 * vn(p * vec2(70.0, 26.0));
	return mix(col, vec3(dot(col, vec3(0.33))), 0.12);
}

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}

void fragment() {
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : (abs(ln.y) > 0.5 ? lp.xz : lp.xy);
	vec2 duv = max(fwidth(uv), vec2(0.00001));
	float px = max(duv.x, duv.y);
	vec3 col;
	if (aihe == 1) {
		col = kalkki(uv, px);
	} else if (aihe == 2) {
		col = ryijy(uv, px);
	} else if (aihe == 3 || ln.z < 0.5) {
		col = kangas(uv, px);
		if (aihe == 0) {
			// Maali kuultaa läpi: hirsien välit tummina raitoina ja valumat.
			float f = fract(uv.y / HIRSI);
			col *= 1.0 - 0.2 * (1.0 - smoothstep(0.05, 0.25, f)) - 0.1 * vn(vec2(uv.x * 2.0, uv.y * 14.0));
			col = mix(col, vec3(0.36, 0.25, 0.16), smoothstep(0.76, 0.86, vn(vec2(uv.x * 5.0, uv.y * 1.6))) * 0.5);
		}
	} else {
		col = hirsi(uv, duv);
	}
	ALBEDO = ulos(col);
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
}
