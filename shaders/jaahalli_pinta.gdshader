shader_type spatial;
render_mode diffuse_burley;
// Jäähallin isot pinnat (scripts/jaahalli_osat.gd). laji: 0 seinän profiilipelti (vaakaurat, elementtien saumat), 1 kattopelti alta
// (aallotus z:n suuntaan), 2 betonilattia (liikuntasaumat, kosteat läikät), 3 katsomon betoniportaat (elementtisaumat, kuluneet reunat),
// 4 kaukalon laitalevy (muovilevyn saumat, kiekkojen mustat jäljet; UV = matka kehää pitkin ja korkeus), 5 kumimatto, 6 maalattu harkkoseinä
// (alhaalla v2, ylhäällä v1). Halli on 92 m pitkä, joten kaikki kuviot suodatetaan pikselin koon mukaan (fwidth) kuten
// sali_seina.gdshader:ssa. VERTEX on hallin kehyksessä (verkot kootaan sisustus.gd:n Era:lla), joten kuvio jatkuu palasta toiseen.
// Värit tulevat source_color-uniformeista ja kertoimista, joten sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform int laji = 0;
uniform vec3 v1 : source_color = vec3(0.86, 0.86, 0.83);
uniform vec3 v2 : source_color = vec3(0.6, 0.6, 0.58);
uniform float karheus = 0.8;
uniform float katsomo_z = -17.2;  // katsomon etureuna (STAND_Z), portaan syvyys 0,8 m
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
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 an = abs(ln);
	vec2 uv = an.y > 0.5 ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
	if (laji == 4) {
		uv = UV;
	}
	vec2 duv = max(fwidth(uv), vec2(0.00001));  // pikselin koko pinnalla (m); lasketaan ennen haarautumista
	float px = max(duv.x, duv.y);
	vec3 col = v1;
	float rough = karheus;
	if (laji == 0) {
		// Vaakaurat 12 cm:n välein: uran varjo ja sen alla valoisa taite; elementin sauma 1,2 m:n välein ja pystysauma 6,5 m:n välein pilareilla.
		float w = duv.y / 0.12;
		float y = uv.y / 0.12;
		col *= 1.0 - 0.17 * sauma(y, 0.2, w) + 0.07 * sauma(y + 0.16, 0.16, w);
		col *= 1.0 - 0.22 * sauma(uv.y / 1.2 + 0.006, 0.012, duv.y / 1.2);
		col *= 1.0 - 0.25 * sauma((uv.x + 3.5) / 6.5 + 0.002, 0.004, duv.x / 6.5);
		col *= 0.95 + 0.07 * vn(vec2(uv.x * 0.9, uv.y * 0.25)) + 0.02 * h21(floor(vec2((uv.x + 3.5) / 6.5, uv.y / 1.2)));
		col *= mix(0.8, 1.0, smoothstep(0.0, 1.4, uv.y + 0.5 * vn(vec2(uv.x * 1.7, 2.0))));  // pölyinen alareuna
	} else if (laji == 1) {
		float w = duv.x / 0.25;
		float x = uv.x / 0.25;
		col *= 1.0 - 0.3 * sauma(x, 0.42, w) + 0.06 * sauma(x + 0.1, 0.1, w);
		col *= 1.0 - 0.12 * sauma(uv.y / 6.0 + 0.002, 0.004, duv.y / 6.0);
		col *= 0.94 + 0.08 * vn(uv * 0.4);
	} else if (laji == 2) {
		float d = 1.0 - smoothstep(0.2, 0.9, px * 30.0);
		float hiekka = mix(0.5, vn(uv * 34.0), d);
		float laikku = vn(uv * 0.55 + 4.0) * 0.6 + vn(uv * 1.9) * 0.4;
		col = mix(v1, v2, smoothstep(0.3, 0.75, laikku)) * (0.93 + 0.12 * hiekka);
		col *= 1.0 - 0.35 * max(sauma(uv.x / 4.0 + 0.002, 0.004, duv.x / 4.0), sauma(uv.y / 4.0 + 0.002, 0.004, duv.y / 4.0));
		rough = mix(karheus, karheus * 0.55, smoothstep(0.55, 0.8, vn(uv * 0.45 + 17.0)));  // kostea läikkä
	} else if (laji == 3) {
		float d = 1.0 - smoothstep(0.2, 0.9, px * 26.0);
		col *= 0.9 + 0.1 * vn(uv * 1.1) + 0.12 * (mix(0.5, vn(uv * 26.0), d) - 0.5);
		if (an.y > 0.5) {
			// Askelma: etureuna kulunut vaaleaksi, takana nousun juuressa likaa.
			float f = fract((katsomo_z - lp.z) / 0.8);
			col *= 1.0 + 0.1 * (1.0 - smoothstep(0.03, 0.12, f)) - 0.2 * smoothstep(0.6, 1.0, f);
			col *= 1.0 - 0.18 * smoothstep(0.55, 0.85, vn(uv * vec2(1.6, 3.4) + 9.0));
		} else {
			col *= 0.8 + 0.06 * vn(vec2(uv.x * 7.0, uv.y * 0.8));
			col = mix(col, v2, 0.25 * smoothstep(0.5, 0.9, vn(vec2(uv.x * 2.1, uv.y * 0.6) + 3.0)));
		}
		col *= 1.0 - 0.4 * sauma(uv.x / 3.0 + 0.0025, 0.005, duv.x / 3.0);
	} else if (laji == 4) {
		col *= 1.0 - 0.45 * sauma(uv.x / 2.4 + 0.0015, 0.003, duv.x / 2.4);
		// Kiekon osumat: lyhyitä vinoja mustia viiruja, eniten laidan alaosassa.
		vec2 c = uv / vec2(0.62, 0.21);
		vec2 id = floor(c);
		float r = h21(id * 1.7 + 0.3);
		vec2 o = (fract(c) - vec2(0.25 + 0.5 * h21(id + 3.1), 0.25 + 0.5 * h21(id + 7.7))) * vec2(0.62, 0.21);
		float kallis = (h21(id + 5.5) - 0.5) * 0.9;
		o.y -= o.x * kallis;
		float pit = 0.03 + 0.11 * h21(id + 1.9);
		float osa = (1.0 - smoothstep(pit * 0.5, pit, abs(o.x))) * clamp((0.009 - abs(o.y)) / max(duv.y, 0.002) + 0.5, 0.0, 1.0) * min(1.0, 0.018 / max(duv.y, 0.001));
		col *= 1.0 - 0.55 * osa * step(0.62, r + 0.12 * (1.0 - uv.y));
		// Luistinten ja mailojen hankaama harmaa vyö.
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.15, 0.6, uv.y)) * vn(vec2(uv.x * 3.0, uv.y * 14.0));
		col *= 0.97 + 0.04 * vn(uv * vec2(0.8, 2.0));
	} else if (laji == 5) {
		float d = 1.0 - smoothstep(0.2, 0.9, px * 90.0);
		float rae = mix(0.5, h21(floor(uv * 90.0)), d);
		col = mix(v1, v2, smoothstep(0.82, 0.95, rae)) * (0.88 + 0.2 * vn(uv * 0.9));
		col *= 1.0 - 0.3 * max(sauma(uv.x + 0.004, 0.008, duv.x), sauma(uv.y + 0.004, 0.008, duv.y));
	} else {
		// Maalattu harkko 0,6 x 0,2 m limittäin; raja 1,6 m:n korkeudella.
		vec2 c = uv / vec2(0.6, 0.2);
		vec2 w = duv / vec2(0.6, 0.2);
		c.x += mod(floor(c.y), 2.0) * 0.5;
		float d = 1.0 - smoothstep(0.3, 0.9, max(w.x, w.y));
		col = mix(v2, v1, clamp((uv.y - 1.6) / duv.y + 0.5, 0.0, 1.0));
		col *= mix(1.0, 0.95 + 0.09 * h21(floor(c)), d) * (0.97 + 0.05 * vn(uv * 1.3));
		col *= 1.0 - 0.2 * max(sauma(c.x + 0.01, 0.02, w.x), sauma(c.y + 0.035, 0.07, w.y));
		col *= mix(0.8, 1.0, smoothstep(0.0, 0.35, uv.y));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
