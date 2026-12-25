shader_type spatial;
render_mode diffuse_burley;
// Vaalan kunnantalon salin seinä (scripts/vaalisali.gd): maalattu lasikuitutapetti ja alaosassa lakattu mäntypaneeli (pystyponttilauta,
// oksat). Kuviot suodatetaan pikselin koon mukaan (fwidth) kuten sali_seina.gdshader:ssa: sali on 12,6 m leveä ja pelin kamera katsoo
// takaseinää yli 10 metrin päästä, jolloin suodattamaton syy ja ponttiura väreilevät. ofs = palan paikka huoneessa (sisustus.gd pinta).
// Värit tulevat vain source_color-uniformeista ja kertoimista, joten erillistä sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform vec3 maali : source_color = vec3(0.87, 0.84, 0.74);
uniform vec3 paneeli : source_color = vec3(0.66, 0.45, 0.24);
uniform float paneeli_y = 0.0;   // tämän alla paneeli (0 = pelkkä maali, iso luku = pelkkä paneeli)
uniform float lauta = 0.095;     // paneelilaudan leveys
uniform float tapetti = 1.06;    // lasikuitutapetin vuodan leveys
uniform float likaa = 0.12;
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

// Jaksollisen sauman (leveys a jaksosta 1) peitto w:n levyiseltä alueelta kohdan x ympäriltä.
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
	if (abs(ln.y) > 0.5) {
		uv = lp.xz;  // listan tai paneelin yläpinta: syy pinnan suuntaan, ei uria
	}
	vec2 duv = max(fwidth(uv), vec2(0.00001));  // pikselin koko seinällä (m); lasketaan ennen haarautumista
	vec3 col;
	float rough = 0.9;
	if (abs(ln.y) > 0.5 && paneeli_y > 0.0) {
		col = paneeli * (0.9 + 0.14 * vn(vec2(uv.x * 3.0, uv.y * 60.0)));
		rough = 0.5;
	} else if (lp.y < paneeli_y) {
		// Ponttilauta pystyyn: lautojen sävyerot, pitkä syy, tumma ponttiura ja oksat.
		float u = uv.x / lauta;
		float w = duv.x / lauta;
		float i = floor(u);
		float d = 1.0 - smoothstep(0.35, 1.1, w);
		float d_syy = 1.0 - smoothstep(0.25, 0.9, duv.x * 85.0);
		float syy = mix(0.5, vn(vec2(uv.x * 85.0 + i * 5.1, uv.y * 2.4 + i * 1.7)), d_syy) * 0.65 + vn(vec2(uv.x * 23.0 + i, uv.y * 0.9)) * 0.35;
		vec3 lau = paneeli * (0.88 + 0.22 * h21(vec2(i, 5.3))) * (0.86 + 0.26 * syy);
		// Oksa: enintään yksi 0,6 m:n jaksossa, soikea ja tumma, ympärillä vaaleampi kehä.
		float ky = uv.y / 0.6 + h21(vec2(i, 9.1)) * 3.0;
		float kid = floor(ky);
		float on = step(0.5, h21(vec2(i * 1.3 + 4.0, kid * 2.1)));
		vec2 kc = vec2((fract(u) - 0.25 - 0.5 * h21(vec2(i + 2.0, kid))) * lauta, (fract(ky) - 0.5) * 0.6);
		float kr = length(kc * vec2(1.0, 0.55));
		float d_oksa = 1.0 - smoothstep(0.3, 1.0, duv.x / 0.012);
		lau *= 1.0 - 0.5 * on * d_oksa * (1.0 - smoothstep(0.004, 0.011, kr));
		lau *= 1.0 + 0.1 * on * d_oksa * (1.0 - smoothstep(0.011, 0.024, kr)) * smoothstep(0.008, 0.012, kr);
		col = mix(paneeli * 0.97, lau, d);
		col *= 1.0 - 0.5 * sauma(u + 0.04, 0.08, w);
		col *= mix(1.0, 0.82, smoothstep(paneeli_y - 0.04, paneeli_y, lp.y) * step(paneeli_y, 50.0));  // listan varjo
		rough = 0.45;
	} else {
		// Maalattu lasikuitutapetti: 4 mm:n kudos läheltä, telan jäljet ja vuotien saumat; kaukaa tasainen.
		float px = max(duv.x, duv.y);
		float d_kudos = 1.0 - smoothstep(0.2, 0.8, px / 0.004);
		vec2 kq = uv / 0.004;
		float kudos = sin(kq.x * 6.2832) * sin(kq.y * 6.2832);
		col = maali * (0.975 + 0.035 * vn(uv * vec2(3.0, 0.8)) + 0.025 * kudos * d_kudos);
		col *= 1.0 - 0.07 * sauma(uv.x / tapetti + 0.0012, 0.0024, duv.x / tapetti);
	}
	if (abs(ln.y) <= 0.5) {
		// Lika: tahrat ja kulunut alareuna.
		float tahra = smoothstep(0.55, 0.9, vn(uv * 1.3 + 7.0));
		col *= 1.0 - likaa * 0.3 * tahra;
		col *= mix(1.0 - likaa * 0.5, 1.0, smoothstep(0.0, 0.3, lp.y));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
