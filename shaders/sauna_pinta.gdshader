shader_type spatial;
render_mode diffuse_burley;
// Saunan pinnat (scripts/saunahuone.gd): laji 0 kuusinen ponttipaneeli (vuosilustot, oksat, viistetty ponttiura), 1 pieni lattia- ja
// jalkalistalaatta (sauma, märkä alue kaivon ympärillä), 2 yksittäinen höylätty lauta tai rima (sama puu ilman uraa).
// Esikuva: Wikimedia Commons "Sähkökiuas.png" (huoneistosauna: oksainen kuusipaneeli pystyyn, vaaleanharmaa laattalattia).
// Kuviot suodatetaan pikselin koon mukaan (fwidth) kuten sotku_huone.gdshaderissa: lustot ja saumat häipyvät keskiväriin kaukana ja
// loivassa kulmassa eivätkä väreile. Värit tulevat vain source_color-uniformeista ja kertoimista, joten sRGB-muunnosta ei tarvita.
// ofs = palan paikka huoneessa, joten kuvio jatkuu palasta toiseen (ikkunan ja oven ympäri).

uniform int laji = 0;
uniform vec3 v1 : source_color = vec3(0.8, 0.65, 0.45);  // vaalea puu tai laatta
uniform vec3 v2 : source_color = vec3(0.56, 0.36, 0.18);  // kesäpuu ja oksat tai laatan sauma
uniform float koko = 0.095;  // paneelin hyötyleveys tai laatan sivu (m)
uniform int akseli = 1;  // syiden suunta: 0 = x, 1 = y, 2 = z
uniform float siemen = 0.0;
uniform float oksia = 0.55;  // oksan todennäköisyys 42 cm:n matkalla laudassa
uniform float karheus = 0.62;
uniform vec4 kuuma = vec4(0.0);  // kiukaan paikka (xyz) ja säde: puu on tummunut kuumassa
uniform vec4 marka = vec4(0.0);  // lattiakaivon paikka (xyz) ja säde: laatta kiiltää märkänä
uniform float katonraja = 0.0;  // tätä ylempänä puu on hieman tummempaa (0 = ei)
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying vec3 poikki_v;  // laudan poikkisuunta katselukehyksessä (ponttiuran viiste)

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

// Höylätty kuusi: p = (poikki laudan keskeltä, pitkin) metreinä, w = pikselin koko, id = laudan numero, lev = laudan leveys.
vec3 puu(vec2 p, vec2 w, float id, float lev) {
	float r1 = h21(vec2(id, 3.7));
	float r2 = h21(vec2(id, 8.1));
	// Oksa: tumma ydin ja vaaleampi kehä, ja vuosilustot kiertävät sen.
	float k = p.y / 0.42 + r1 * 7.0;
	float ki = floor(k);
	float on = step(1.0 - oksia, h21(vec2(ki * 1.7, id + 2.3)));
	vec2 o = vec2(p.x - (h21(vec2(ki + 0.5, id)) - 0.5) * lev * 0.62, (fract(k) - 0.2 - 0.6 * h21(vec2(ki, id + 5.0))) * 0.42);
	float sade = mix(0.0035, 0.0105, pow(h21(vec2(ki, id + 9.0)), 1.6));
	float l = length(o * vec2(1.0, 0.72));
	p.x -= o.x * on * exp(-l * l / (sade * sade * 6.0)) * 0.75;
	// Lustot: tangentin suuntaan sahatun laudan pitkät kaaret keskellä ja suorat viivat reunoissa.
	float h = (fract(p.y * 0.42 + r2) - 0.5) * 0.12;
	float d = p.x + (r1 - 0.5) * lev * 0.8 + 0.008 * (vn(vec2(p.y * 2.3, id * 3.1)) - 0.5);
	float tiheys = mix(105.0, 170.0, r2);
	float s = fract(sqrt(d * d + h * h + 0.00002) * tiheys + 0.35 * vn(vec2(p.x * 60.0, p.y * 4.0 + id)));
	float lusto = smoothstep(0.35, 0.92, s) * (1.0 - smoothstep(0.93, 1.0, s));
	float px = (w.x + w.y * 0.08) * tiheys;
	lusto = mix(lusto, 0.3, smoothstep(0.3, 0.95, px));
	float kuitu = mix(0.5, vn(vec2(p.x * 620.0, p.y * 14.0 + id)), 1.0 - smoothstep(0.25, 0.9, w.x * 620.0));
	vec3 c = mix(v1, v2, lusto * mix(0.36, 0.6, h21(vec2(id, 1.9))));
	c *= 0.95 + 0.1 * kuitu;
	c *= 0.93 + 0.12 * vn(vec2(p.x * 9.0 + id, p.y * 1.1));
	float ydin = on * (1.0 - smoothstep(sade * 0.72, sade * 0.95, l));
	float keha = on * (1.0 - smoothstep(sade * 0.95, sade * 1.5, l));
	float d_o = 1.0 - smoothstep(0.4, 1.6, max(w.x, w.y) / sade);
	c = mix(c, v2 * 0.92, keha * 0.55 * d_o);
	c = mix(c, v2 * (0.5 + 0.16 * sin(l * 2600.0) * step(w.x, 0.0009)), ydin * 0.85 * d_o);
	// Laudat ovat eri sävyisiä: osa punertavampaa sydänpuuta.
	c *= mix(vec3(1.0), vec3(0.97, 0.89, 0.8), smoothstep(0.62, 0.95, h21(vec2(id, 6.6))));
	return c * (0.9 + 0.15 * h21(vec2(id, 5.3)));
}

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
	vec3 a = akseli == 0 ? vec3(1.0, 0.0, 0.0) : (akseli == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
	vec3 q = vec3(1.0) - a - step(vec3(0.5), abs(NORMAL));
	poikki_v = MODELVIEW_NORMAL_MATRIX * max(q, vec3(0.0));
}

void fragment() {
	vec3 an = abs(ln);
	vec3 col;
	float rough = karheus;
	if (laji == 1) {
		vec2 uv = an.y > 0.5 ? lp.xz : (an.x > 0.5 ? lp.zy : lp.xy);
		vec2 w = max(fwidth(uv), vec2(0.00001));
		vec2 t = uv / koko;
		vec2 id = floor(t);
		float fw = max(w.x, w.y) / koko;
		float lahi = 1.0 - smoothstep(0.35, 1.1, fw);
		float laik = mix(0.5, vn(uv * 90.0) * 0.6 + vn(uv * 28.0) * 0.4, 1.0 - smoothstep(0.3, 0.9, fw * koko * 60.0));
		col = v1 * mix(0.98, (0.93 + 0.1 * h21(id * 1.7 + siemen)) * (0.94 + 0.12 * laik), lahi);
		float s = max(sauma(t.x + 0.02, 0.04, w.x / koko), sauma(t.y + 0.02, 0.04, w.y / koko));
		col = mix(col, v2 * (0.92 + 0.12 * vn(uv * 17.0)), s);
		rough = mix(karheus, 0.9, s);
		if (marka.w > 0.0) {
			float m = 1.0 - smoothstep(marka.w * 0.55, marka.w, length(lp.xz - marka.xz) + marka.w * 0.35 * (vn(lp.xz * 6.0) - 0.5));
			col *= 1.0 - 0.24 * m;
			rough = mix(rough, 0.07, m * 0.9);
		}
		// Viiste laatan reunassa: pieni varjo ja kiilto sauman vieressä.
		col *= 1.0 - 0.1 * lahi * (1.0 - smoothstep(0.0, 0.05, min(min(fract(t.x), 1.0 - fract(t.x)), min(fract(t.y), 1.0 - fract(t.y)))));
	} else {
		float pitkin = akseli == 0 ? lp.x : (akseli == 1 ? lp.y : lp.z);
		float poikki = akseli == 0 ? (an.y > 0.5 ? lp.z : lp.y) : (akseli == 1 ? (an.x > 0.5 ? lp.z : lp.x) : (an.y > 0.5 ? lp.x : lp.y));
		vec2 w = max(vec2(fwidth(poikki), fwidth(pitkin)), vec2(0.00001));
		if (laji == 0) {
			float u = poikki / koko;
			float id = floor(u) + siemen * 17.0;
			float fx = fract(u);
			float wu = w.x / koko;
			col = puu(vec2((fx - 0.5) * koko, pitkin), w, id, koko);
			// Ponttiura: 4 mm tumma rako ja 6 mm viiste kummallakin puolella (valo osuu viisteeseen vinosti).
			float ura = sauma(u + 0.021, 0.042, wu);
			float v = 0.065;
			float viiste = (1.0 - smoothstep(0.0, v, fx)) * -1.0 + smoothstep(1.0 - v, 1.0, fx);
			viiste *= 1.0 - smoothstep(0.4, 1.4, wu / v);
			NORMAL = normalize(NORMAL + normalize(poikki_v) * viiste * 0.75);
			col *= 1.0 - 0.13 * sauma(u + v, v * 2.0, wu);
			col *= 1.0 - 0.72 * ura;
		} else {
			col = puu(vec2(poikki, pitkin), w, siemen, 0.09);
		}
		if (katonraja > 0.0) {
			col *= 1.0 - 0.14 * smoothstep(katonraja, katonraja + 0.45, lp.y);
		}
		if (kuuma.w > 0.0) {
			vec3 e = (lp - kuuma.xyz) * vec3(1.0, 0.55, 1.0);
			col *= mix(vec3(1.0), vec3(0.72, 0.6, 0.5), 0.8 * (1.0 - smoothstep(kuuma.w * 0.35, kuuma.w, length(e))));
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
