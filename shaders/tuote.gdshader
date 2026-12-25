shader_type spatial;
// Kaupan tuotepakkaukset (sisustus.gd Tavarat): yksi yksikkökokoinen verkko (-0,5..0,5), jota MultiMesh toistaa. INSTANCE_CUSTOM = pakkauksen
// pääväri (rgb) ja siemen (a), joista etiketti piirretään: värikenttä, tuotenimi, kuva, pikkuteksti. Sama siemen = sama tuote.
uniform int muoto = 0;  // 0 laatikko, 1 säilyketölkki, 2 pullo, 3 pussi, 4 lasipurkki, 5 kirja (selkä etupuolella), 6 hedelmä
varying vec3 lp;
varying vec3 ln;
varying flat vec4 cd;

float h11(float p) {
	return fract(sin(p * 127.1 + 3.7) * 43758.5453);
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	cd = INSTANCE_CUSTOM;
}

// Kirjainrivi laatikossa 0..1: n merkkiä, joista jokaisen 3 x 5 ruutua arvotaan kirjaimen näköisiksi. Kaukaa (fw iso) pelkkä harmaa palkki.
float rivi(vec2 p, float n, float siemen, float fw) {
	if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
		return 0.0;
	}
	float i = floor(p.x * n);
	vec2 f = vec2(fract(p.x * n) * 1.3, p.y);
	if (f.x > 1.0) {
		return 0.0;
	}
	vec2 r = floor(f * vec2(3.0, 5.0));
	float m = r.x == 1.0 ? step(0.55, h21(vec2(i * 7.0 + r.y, siemen))) : step(0.18, h21(vec2(i * 3.0 + r.x * 11.0 + r.y, siemen + 2.0)));
	return mix(m, 0.6, smoothstep(0.05, 0.25, fw * n));
}

void fragment() {
	float s = cd.a * 97.0;
	vec3 c1 = cd.rgb;
	float hv = h11(s + 1.0);
	vec3 val = vec3(0.93, 0.92, 0.88);
	vec3 c2 = hv < 0.35 ? val : (hv < 0.55 ? vec3(0.9, 0.68, 0.12) : (hv < 0.75 ? vec3(0.09, 0.14, 0.36) : c1 * 0.45));
	vec3 tek = dot(c1, vec3(0.3, 0.6, 0.1)) > 0.45 ? vec3(0.12, 0.1, 0.14) : val;
	vec2 uv;
	bool etu = true;
	if (muoto == 0 || muoto == 3 || muoto == 5) {
		if (abs(ln.y) > 0.7) {
			uv = vec2(lp.x + 0.5, lp.z + 0.5);
			etu = false;
		} else if (abs(ln.x) > 0.7) {
			uv = vec2(-lp.z * sign(ln.x) + 0.5, lp.y + 0.5);
			etu = false;
		} else {
			uv = vec2(lp.x * sign(ln.z) + 0.5, lp.y + 0.5);
		}
	} else {
		uv = vec2(atan(lp.x, lp.z) / 3.14159 + 0.5, lp.y + 0.5);  // etupuolen puolikas 0..1
	}
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	vec3 col = c1;
	float kiilto = 0.45;
	float metal = 0.0;
	float asu = floor(h11(s + 5.0) * 5.0);
	if (muoto == 6) {
		// Hedelmä tai juures: laikkuja, pilkkuja ja tumma kannan kuoppa.
		float l = sin(lp.x * 9.0 + s) * sin(lp.y * 7.0 + s * 1.7) * sin(lp.z * 8.0 + s * 0.6);
		col = c1 * (0.92 + 0.14 * l) * (0.8 + 0.25 * smoothstep(-0.5, 0.3, lp.y));
		col *= 1.0 - 0.25 * step(0.93, h21(floor(lp.xy * 22.0) + floor(lp.z * 22.0) + s));
		col = mix(col, vec3(0.25, 0.2, 0.1), smoothstep(0.1, 0.03, length(lp.xz)) * step(0.0, lp.y));
		kiilto = 0.4;
	} else if (muoto == 5) {
		// Kirjan selkä: nimi pystyyn, kaksi viivaa ja kustantajan merkki; sivut ylhäällä ja päässä vaaleat.
		if (etu) {
			col = c1 * (0.9 + 0.1 * h11(s));
			float v = step(abs(uv.y - 0.86), 0.012) + step(abs(uv.y - 0.2), 0.012);
			col = mix(col, tek, min(v, 1.0) * 0.8);
			vec2 p = (vec2(uv.y, 1.0 - uv.x) - vec2(0.26, 0.28)) / vec2(0.56, 0.44);
			col = mix(col, tek, rivi(p, 7.0 + floor(h11(s + 9.0) * 6.0), s, fw * 2.0) * 0.9);
			col *= 1.0 - 0.35 * pow(abs(uv.x - 0.5) * 2.0, 4.0);
		} else if (abs(ln.y) > 0.7) {
			col = vec3(0.86, 0.82, 0.72) * (0.85 + 0.15 * step(0.5, fract(uv.x * 9.0)));
		}
		kiilto = 0.6;
	} else {
		bool etiketti = uv.x > 0.0 && uv.x < 1.0;
		float kansi = muoto == 1 ? step(0.47, abs(lp.y)) : 0.0;
		if (muoto == 2) {  // pullo: etiketti keskellä, korkki ylhäällä
			etiketti = etiketti && lp.y > -0.36 && lp.y < 0.06;
			uv.y = (lp.y + 0.36) / 0.42;
			if (lp.y > 0.4) {
				col = c2;
			}
		} else if (muoto == 4) {  // lasipurkki: sisältö näkyy, kansi metallia
			etiketti = etiketti && lp.y > -0.32 && lp.y < 0.22;
			uv.y = (lp.y + 0.32) / 0.54;
			if (lp.y > 0.36) {
				col = c2;
				metal = 0.5;
			} else {
				col = c1 * (0.75 + 0.3 * h21(floor(vec2(atan(lp.x, lp.z) * 5.0, lp.y * 9.0)) + s));
				kiilto = 0.12;
			}
		} else if (muoto == 1) {
			uv.y = (uv.y - 0.04) / 0.92;
		}
		if (etiketti && kansi < 0.5) {
			vec3 e = c1;
			vec2 q = uv;
			if (asu < 1.0) {  // väripohja, vaalea soikio ja alareunan nauha
				float o = length((q - vec2(0.5, 0.62)) * vec2(1.0, 1.5));
				e = mix(e, val, step(o, 0.4));
				e = mix(e, c2, step(q.y, 0.16));
				e = mix(e, c1 * 0.6, rivi((q - vec2(0.2, 0.55)) / vec2(0.6, 0.14), 6.0, s, fw));
				e = mix(e, vec3(0.3), rivi((q - vec2(0.3, 0.42)) / vec2(0.4, 0.05), 9.0, s + 3.0, fw * 2.0) * 0.7);
			} else if (asu < 2.0) {  // vaalea pohja, värillinen yläosa, pyöreä kuva
				e = mix(val, c1, step(0.66, q.y));
				e = mix(e, tek, rivi((q - vec2(0.12, 0.74)) / vec2(0.76, 0.16), 7.0, s, fw));
				float o = length((q - vec2(0.5, 0.36)) * vec2(1.0, 1.1));
				vec3 kuva = mix(c2, c1, 0.5 + 0.5 * sin(q.x * 19.0 + s) * sin(q.y * 17.0 + s * 2.0));
				e = mix(e, kuva, step(o, 0.24));
				e = mix(e, vec3(0.35), rivi((q - vec2(0.2, 0.05)) / vec2(0.6, 0.05), 11.0, s + 3.0, fw * 2.0) * 0.6);
			} else if (asu < 3.0) {  // vino värijako
				e = mix(c1, c2, step(q.x * 0.7 + 0.12, q.y));
				vec3 t2 = dot(c2, vec3(0.3, 0.6, 0.1)) > 0.45 ? vec3(0.12, 0.1, 0.14) : val;
				e = mix(e, t2, rivi((q - vec2(0.08, 0.78)) / vec2(0.62, 0.13), 6.0, s, fw));
				e = mix(e, tek, rivi((q - vec2(0.45, 0.14)) / vec2(0.46, 0.06), 8.0, s + 5.0, fw * 1.5) * 0.8);
			} else if (asu < 4.0) {  // raita keskellä ja kuva alhaalla
				e = mix(c2, val, 0.75);
				e = mix(e, c1, step(abs(q.y - 0.68), 0.15));
				e = mix(e, tek, rivi((q - vec2(0.1, 0.61)) / vec2(0.8, 0.14), 7.0, s, fw));
				float maa = 0.24 + 0.06 * sin(q.x * 9.0 + s);
				e = mix(e, mix(c1, c2, 0.5), step(q.y, maa) * step(0.04, q.y));
			} else {  // ruutukuvio ja nimilappu
				float r = step(0.5, fract(q.x * 6.0)) * 0.5 + step(0.5, fract(q.y * 7.0)) * 0.5;
				e = mix(val, c1, r);
				float l = step(abs(q.x - 0.5), 0.36) * step(abs(q.y - 0.56), 0.17);
				e = mix(e, val, l);
				e = mix(e, c1 * 0.7, rivi((q - vec2(0.2, 0.5)) / vec2(0.6, 0.14), 6.0, s, fw));
			}
			col = etu ? e : mix(e, c1, 0.75);
		}
		if (kansi > 0.5) {
			col = vec3(0.72, 0.72, 0.7);
			metal = 0.6;
			kiilto = 0.35;
		}
		if (muoto == 3) {  // pussi: ryppyjä ja saumat ylä- ja alareunassa
			col *= 0.9 + 0.14 * sin(lp.x * 23.0 + lp.y * 9.0 + s) * smoothstep(0.1, 0.5, abs(lp.y));
			col = mix(col, col * 0.75, step(0.46, abs(lp.y)));
		}
		if (muoto == 1) {
			col *= 0.94 + 0.06 * sin(lp.y * 90.0);  // tölkin uurteet
		}
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(OUTPUT_IS_SRGB ? 1.0 : 2.2));  // OpenGL (selain) ottaa värin sRGB:nä
	ROUGHNESS = kiilto;
	METALLIC = metal;
}
