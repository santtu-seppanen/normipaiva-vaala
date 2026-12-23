shader_type spatial;
#include "res://shaders/kangas.gdshaderinc"
// MPFB-paita ja -housut: väri, kiilto, tuulipuvun sivuraidat ja flanellin ruudut. Kuosi lasketaan lepoasennosta (T-asento:
// kädet +-X), joka on verkon kanavissa CUSTOM2 ja CUSTOM3 (scripts/kangas_lepo.gd): VERTEX on täällä jo asennon mukainen.
uniform vec4 color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.96, 0.96, 0.98, 1.0);
uniform float stripes = 0.0;
uniform float triple = 1.0;
uniform float flannel = 0.0;  // flanellipaita: ruudutus (sama kuosi kuin character.gdshader), napit ja nappilista
uniform float rough = 0.6;
uniform float raita_hiha = 0.0;  // 1 = paita: raidat hihan ulkosivulla kaulalta ranteeseen, 0 = housut: vyötäröltä nilkkaan
uniform float raita_z = 0.0;  // raajan akselin z lepoasennossa: keskimmäinen raita kulkee sen kohdalla
uniform float sleeve_x = 0.22;
uniform vec4 pt = vec4(0.0);  // kauluksen kaarroke: V-aukon kärki y, jyrkkyys, 1 = leikkaus päällä; 2 = pyöreä pääntie: etäisyys kaulasta edessä ja takana, w = neuleisen pystykauluksen korkeus (takit)
uniform vec4 kaulam = vec4(0.0);  // kaulan rengas: juuren y, keskikohdan z, säde sivulle ja eteen (mpfb_kaulus.gd)
uniform float reuna_alas = 0.0;  // paidan venepääntien reuna alas kaarrokkeen tasoon (m)
uniform float lehti = 0.0;  // kauluksen lehti: COLOR.r = varjo, g = yläpinta, UV = matka etureunasta ja ulkoreunasta (m)
uniform vec4 raita : source_color = vec4(0.0);  // pikeen neulekauluksen reunaraidat (a = 0: ei raitoja, tikkaus)
// Perusvaatteet (perusvaate.gd): paidan malli lepoasennosta. 0 = pelkkä kangas, 1 = t-paita, 2 = kauluspaita, 3 = työtakki,
// 4 = verkkatakki, 5 = verkkopaita, 6 = hiihtohaalari, 7 = pusero (naisten pyöreä pääntie).
uniform int paita = 0;
uniform vec4 pmitat = vec4(0.19, 1.44, 0.9, 0.33);  // olkanivelen |x| ja y, helman y, hihan suun |x|
uniform float etu_z = 0.0;
uniform float housut_osa = 0.0;  // 1 = hiihtohaalarin housut
uniform vec4 henkselit : source_color = vec4(0.0);  // a > 0,5 = henkselit
uniform vec3 iho : source_color = vec3(0.85, 0.64, 0.52);  // verkkopaidan silmukoista kaukaa kuultava iho
uniform float lika = 0.0;
varying vec3 lpos;
varying vec3 lnorm;
varying float ulko;  // 1 = raajan ulkosivu, -1 = sisäsivu
// Hyllyntä (V-307): tiukka yläosa liikkuu rinnan mukana (samat uniformit ja painot kuin iholla, character.gd _set_jiggle);
// muissa vaatteissa ei ole CUSTOM1:tä (paino 0).
uniform vec3 jiggle_rinta = vec3(0.0);
uniform vec3 jiggle_rinta_ero = vec3(0.0);  // rinnat erikseen: vasen +ero, oikea -ero (character.gd _update_jiggle)
uniform vec4 jiggle_rinta_taso = vec4(1.0, 0.0, 0.0, 0.0);  // taso rintojen välissä / sulautusleveys (_set_jiggle_taso)
uniform vec3 jiggle_vatsa = vec3(0.0);
uniform vec3 jiggle_pakara = vec3(0.0);
// Mekon alle jäävät alushousut sisään ihon mukana (m, scripts/mekko.gd PEITTO): muuten ne tulisivat mekon läpi.
uniform float kutistus = 0.0;

// Raita, jonka keskikohta on center ja puolileveys half_w (m); reuna pehmenee pikselin levyiseksi.
float band(float n, float center, float half_w, float reuna) {
	return 1.0 - smoothstep(half_w - reuna, half_w + reuna, abs(n - center));
}

// Etäisyys kaulan juuresta kankaan pintaa pitkin (likimäärin): x = etäisyys, y = etupuoli (0 takana, 1 edessä), z = korkeus
// juuresta kaulan vieressä (muualla negatiivinen).
vec3 kaulasta(vec3 p) {
	vec2 q = vec2(p.x, p.z - kaulam.y);
	float l = max(length(q), 0.001);
	float ed = 0.5 + 0.5 * q.y / l;
	float sade = kaulam.z * kaulam.w / length(vec2(q.x * kaulam.w, q.y * kaulam.z) / l);
	float h = p.y - kaulam.x + 0.022 * ed;
	return vec3(length(vec2(max(l - sade, 0.0), max(-h, 0.0))), ed, l - sade < 0.03 || ed > 0.7 ? h : -1.0);
}

void vertex() {
	lpos = CUSTOM2.w > 0.5 ? CUSTOM2.xyz : VERTEX;
	lnorm = CUSTOM2.w > 0.5 ? CUSTOM3.xyz : NORMAL;
	ulko = CUSTOM2.w > 0.5 ? CUSTOM3.w : -1.0;
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;  // raidat siirtoa edeltävästä paikasta
	VERTEX -= NORMAL * kutistus;
	if (reuna_alas > 0.0) {
		VERTEX -= NORMAL * reuna_alas * (1.0 - smoothstep(0.05, 0.085, kaulasta(lpos).x)) * step(kaulam.x - 0.1, lpos.y);
	}
}

void fragment() {
	float reunasta = 1.0;  // etäisyys pyöreän pääntien reunasta
	if (pt.z > 0.0) {
		// UV = lepoasennon x ja y, UV2 = korkeus kauluksen taitteesta ja normaalin z (mpfb_kaulus.gd): lpos on jo asennon mukainen.
		if (pt.z > 1.5) {
			// Pyöreä pääntie: reuna pt.x (edessä) ja pt.y (takana) kaulan juuresta.
			vec3 k = kaulasta(lpos);
			reunasta = pt.w > 0.0 ? pt.w - k.z : min(k.x - mix(pt.y, pt.x, k.y), k.z > 0.004 ? -1.0 : 1.0);
			if (reunasta < 0.0) {
				discard;
			}
		} else if (UV2.x > 0.0 || (UV2.y > 0.0 && abs(UV.x) < (UV.y - pt.x) * pt.y)) {
			discard;
		}
	}
	vec3 c = color.rgb;
	if (stripes > 0.5) {
		float s = 0.0;
		float z = lpos.z - raita_z;
		if (ulko > 0.3 && (raita_hiha < 0.5 || abs(lpos.x) > 0.085)) {
			float r = clamp(fwidth(z), 0.0006, 0.004);
			s = triple > 0.5 ? max(band(z, 0.0, 0.0055, r), max(band(z, 0.019, 0.0055, r), band(z, -0.019, 0.0055, r))) : band(z, 0.0, 0.015, r);
		}
		c = mix(c, stripe_color.rgb, s);
	}
	if (flannel > 0.5) {
		// Ruudut paidan pituus- ja poikkisuuntaan; hihoissa (T-asento, |x| yli sleeve_x) hihan suunta on x ja ympärys z tai y.
		float hiha = step(sleeve_x, abs(lpos.x));
		float ymp = abs(lnorm.y) > abs(lnorm.z) ? lpos.z : lpos.y;
		float poikki = abs(lnorm.x) > 0.75 ? lpos.z : lpos.x;
		vec2 ck = mix(vec2(poikki, lpos.y), vec2(ymp, lpos.x), hiha) * 11.0;
		float bx = smoothstep(0.52, 0.56, fract(ck.x)) * smoothstep(0.92, 0.88, fract(ck.x));
		float by = smoothstep(0.52, 0.56, fract(ck.y)) * smoothstep(0.92, 0.88, fract(ck.y));
		c *= 1.0 - 0.38 * bx - 0.38 * by;
		float ohut = max(1.0 - smoothstep(0.012, 0.028, abs(fract(ck.x) - 0.25)), 1.0 - smoothstep(0.012, 0.028, abs(fract(ck.y) - 0.25)));
		c = mix(c, vec3(0.7, 0.58, 0.28), ohut * 0.4);
		if (lnorm.z > 0.2 && abs(lpos.x) < 0.016 && hiha < 0.5) {
			c *= abs(lpos.x) > 0.0135 ? 0.55 : 0.92;  // nappilistan reuna
			float nappi = length(vec2(lpos.x, (fract(lpos.y / 0.085) - 0.5) * 0.085));
			c = mix(vec3(0.82, 0.78, 0.68), c, smoothstep(0.0048, 0.0058, nappi));
		}
	}
	float korko = 0.0;
	float karheus = rough;
	if (paita > 0 && lehti < 0.5) {
		float ax = abs(lpos.x);
		bool hihassa = ax > pmitat.x + 0.02;
		float edessa = step(0.15, lnorm.z);
		float helmasta = lpos.y - pmitat.z;
		float hihasta = pmitat.w - ax;
		vec3 tumma = c * 0.6;
		c *= 0.95 + 0.07 * kg_vn(lpos * 60.0);
		// Laskokset: vyötäröllä vaakaan, kainalosta viistosti rinnalle ja kyynärtaipeessa hihan ympäri.
		float vv = kg_vn(lpos * 8.0);
		float vyotaro = smoothstep(0.02, 0.09, helmasta) * smoothstep(0.34, 0.17, helmasta);
		float kainalo = (1.0 - smoothstep(0.03, 0.16, length(vec2(ax - pmitat.x + 0.015, lpos.y - pmitat.y + 0.1))));
		float f1 = kg_vn(vec3(lpos.x * 9.0 + vv * 2.0, lpos.y * 42.0 + vv * 5.0, lpos.z * 9.0)) - 0.5;
		float f2 = kg_vn(vec3((ax + lpos.y) * 40.0 + vv * 4.0, (ax - lpos.y) * 9.0, lpos.z * 7.0)) - 0.5;
		float f3 = kg_vn(vec3(ax * 46.0 + vv * 5.0, lpos.y * 11.0, lpos.z * 11.0)) - 0.5;
		korko = mix(f1 * 0.0065 * vyotaro + f2 * 0.0060 * kainalo, f3 * 0.0065 * smoothstep(0.0, 0.05, hihasta), smoothstep(pmitat.x - 0.01, pmitat.x + 0.05, ax));
		if (!hihassa || paita == 1) {
			// Kädentien ja kyljen saumat.
			c = mix(c, tumma, kg_viiva(ax - pmitat.x - 0.004 + 0.25 * max(0.0, pmitat.y - 0.03 - lpos.y), 0.0008) * step(pmitat.y - 0.115, lpos.y) * 0.7);
		}
		if (!hihassa) {
			c = mix(c, tumma, kg_viiva(lpos.z - etu_z, 0.0008) * step(0.6, abs(lnorm.x)) * step(pmitat.x * 0.5, ax) * step(lpos.y, pmitat.y - 0.1) * 0.6);
		}
		if (paita == 1 || paita == 2 || paita == 3 || paita == 7) {
			// Helman ja hihansuun päärme.
			c = mix(c, tumma, max(kg_tikki(helmasta - 0.020, lpos.x + lpos.z), kg_tikki(helmasta - 0.0235, lpos.x + lpos.z) * step(float(paita), 1.5)) * (hihassa ? 0.0 : 0.6));
			c = mix(c, tumma, (hihassa ? kg_tikki(hihasta - 0.020, lpos.y + lpos.z) : 0.0) * 0.6);
		}
		if ((paita == 1 || paita == 7) && pt.z > 1.5) {
			// Pääntien resori ja sen sauma.
			float re = reunasta;
			float uurre = mix(0.5 + 0.5 * sin(atan(lpos.x, lpos.z - etu_z) * 260.0), 0.5, smoothstep(0.4, 1.4, fwidth(lpos.x) * 2600.0));
			c = mix(c, c * (0.86 + 0.16 * uurre), 1.0 - smoothstep(0.016, 0.017, re));
			c = mix(c, tumma, kg_viiva(re - 0.0175, 0.0009) * 0.8);
			korko += 0.0012 * (1.0 - smoothstep(0.014, 0.018, re));
		}
		if (paita == 2 || paita == 3) {
			if (edessa > 0.5 && !hihassa) {
				// Nappilista ja napit; työtakissa kaksi läpällistä rintataskua, paidassa yksi tasku vasemmalla.
				float nl = kg_viiva(ax - 0.0155, 0.0009);
				c = mix(c, tumma, nl * 0.75);
				korko += 0.0016 * (1.0 - smoothstep(0.0145, 0.0165, ax));
				float ny = (fract((lpos.y - pmitat.z) / 0.088) - 0.5) * 0.088;
				float nd = length(vec2(lpos.x, ny));
				vec3 nappi = paita == 3 ? vec3(0.32, 0.3, 0.28) : mix(color.rgb * 1.6 + vec3(0.10), vec3(0.9, 0.88, 0.84), step(0.35, dot(color.rgb, vec3(0.33))));
				c = mix(c, nappi * (0.75 + 0.4 * smoothstep(0.0055, 0.001, length(vec2(lpos.x + 0.0015, ny - 0.0015)))), 1.0 - smoothstep(0.0050, 0.0058, nd));
				if (paita == 3 || lpos.x > 0.0) {
					vec2 tq = vec2(ax - 0.092, lpos.y - (pmitat.y - 0.105));
					float sd = kg_laatikko(tq, vec2(0.05, 0.058));
					c = mix(c, tumma, kg_viiva(sd, 0.0009) * 0.8);
					c = mix(c, tumma, kg_tikki(sd + 0.004, tq.x + tq.y) * 0.5);
					c = mix(c, tumma, kg_viiva(tq.y - (paita == 3 ? 0.028 : 0.04), 0.0009) * step(sd, 0.0) * 0.8);
					korko += 0.0014 * (1.0 - smoothstep(-0.002, 0.0005, sd));
				}
			}
		}
		if (paita == 4 || paita == 6) {
			// Vetoketju ja sen vedin, resorit helmassa ja hihansuissa.
			if (lnorm.z > 0.1 && ax < 0.02 && housut_osa < 0.5) {
				float h = step(0.5, fract(lpos.y / 0.0042)) * (1.0 - smoothstep(0.4, 1.4, fwidth(lpos.y) / 0.0042));
				c = mix(c, tumma * 0.8, 1.0 - smoothstep(0.0075, 0.0085, ax));
				c = mix(c, vec3(0.72, 0.73, 0.76) * (0.7 + 0.3 * h), 1.0 - smoothstep(0.0028, 0.0034, ax));
			}
			float re = min(hihassa ? 1.0 : helmasta, hihassa ? hihasta : 1.0);
			float ur = hihassa ? lpos.y + lpos.z : lpos.x + lpos.z;
			float uurre = mix(0.5 + 0.5 * sin(ur * 1500.0), 0.5, smoothstep(0.4, 1.4, fwidth(ur) * 1500.0));
			if (pt.w > 0.0 && reunasta < 0.6) {
				// Neuleinen pystykaulus kaulan ympäri; vetoketju jatkuu sen läpi.
				float ku = atan(lpos.x, lpos.z - kaulam.y) * 0.065;
				float kr = mix(0.5 + 0.5 * sin(ku * 1500.0), 0.5, smoothstep(0.4, 1.4, fwidth(ku) * 1500.0));
				c = mix(c, c * (0.7 + 0.25 * kr), (1.0 - smoothstep(pt.w + 0.006, pt.w + 0.007, reunasta)) * step(0.0085, ax));
			}
			if (housut_osa < 0.5) {
				c = mix(c, c * (0.7 + 0.25 * uurre), 1.0 - smoothstep(0.036, 0.037, re));
				c = mix(c, tumma, kg_viiva(re - 0.0375, 0.0010));
			}
		}
		if (paita == 6) {
			// Kasarin hiihtohaalari: valkoinen hartiakaarroke ja kyynärvarret, V-raidat rinnalla, sivuraita lahkeessa, tikattu toppaus.
			vec3 valko = vec3(0.93, 0.93, 0.96);
			vec3 kelta = vec3(1.0, 0.86, 0.05);
			vec3 turkki = vec3(0.0, 0.7, 0.78);
			if (housut_osa > 0.5) {
				float ulkoa = smoothstep(0.35, 0.4, ulko);
				float z = abs(lpos.z - raita_z);
				c = mix(c, turkki, ulkoa * (1.0 - smoothstep(0.030, 0.0305, z)));
				c = mix(c, kelta, ulkoa * (1.0 - smoothstep(0.013, 0.0135, z)));
			} else if (!hihassa) {
				float d = lpos.y - (pmitat.y - 0.115) - 0.42 * ax;
				c = d > 0.0 ? valko : c;
				c = mix(c, kelta, step(-0.03, d) * step(d, 0.0));
				c = mix(c, turkki, step(-0.055, d) * step(d, -0.03));
			} else {
				float d = ax - pmitat.x;
				c = d < 0.10 ? valko : c;
				c = mix(c, kelta, step(0.10, d) * step(d, 0.13));
				c = mix(c, turkki, step(0.13, d) * step(d, 0.155));
				c = d > 0.36 && hihasta > 0.037 ? valko : c;
			}
			float t = hihassa ? ax / 0.085 : lpos.y / 0.085;
			float tik = abs(fract(t) - 0.5);
			korko += 0.006 * sqrt(max(0.0, 1.0 - 4.0 * tik * tik));
			c = mix(c, c * 0.78, 1.0 - smoothstep(0.0, 0.03, 0.5 - tik));
		}
		float henk = 1.0;  // etäisyys henkselin keskilinjasta: edessä suorina olkapäille, selässä yhdistyvät Y:ksi
		if (henkselit.a > 0.5 && !hihassa) {
			float y01 = clamp((lpos.y - pmitat.z) / (pmitat.y - pmitat.z), 0.0, 1.2);
			henk = abs(ax - (lnorm.z > 0.0 || lpos.y > pmitat.y + 0.01 ? 0.088 : mix(0.0, 0.088, smoothstep(0.45, 1.05, y01))));
			float d = henk;
			float on = 1.0 - smoothstep(0.0165, 0.0172, d);
			vec3 hv = henkselit.rgb * (0.85 + 0.2 * step(0.5, fract(lpos.y * 160.0)) * (1.0 - smoothstep(0.4, 1.2, fwidth(lpos.y) * 160.0)));
			hv = mix(hv, hv * 0.55, kg_viiva(d - 0.0135, 0.0009));
			c = mix(c, hv, on);
			korko += 0.0022 * (1.0 - smoothstep(0.0150, 0.0175, d));
		}
		if (paita == 5) {
			// Verkkopaita: silmukat lomittain; kaukaa iho kuultaa tasaisesti. Henkselien alla ei reikiä.
			float poikki = abs(lnorm.x) > 0.75 ? lpos.z : lpos.x;
			float ymp = abs(lnorm.y) > abs(lnorm.z) ? lpos.z : lpos.y;
			vec2 g = (hihassa ? vec2(ymp, lpos.x) : vec2(poikki, lpos.y)) / 0.0105;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 fr = fract(g) - 0.5;
			float reika = 1.0 - smoothstep(0.34, 0.38, length(fr));
			float kaukana = smoothstep(0.25, 0.7, max(fwidth(g.x), fwidth(g.y)));
			float reuna = min(hihassa ? hihasta : 1.0, hihassa ? 1.0 : helmasta);
			if (pt.z > 1.5) {
				reuna = min(reuna, reunasta);
			}
			if (reuna > 0.014 && henk > 0.017) {
				if (kaukana < 0.5 && reika > 0.5) {
					discard;
				}
				c = mix(c, mix(c, iho, 0.42), kaukana);
				korko += 0.002 * smoothstep(0.36, 0.5, length(fr)) * (1.0 - kaukana);
			}
		}
	}
	if (lika > 0.0) {
		float laikku = smoothstep(0.52, 0.8, kg_vn(lpos * 21.0)) * 0.6 + smoothstep(0.66, 0.85, kg_vn(lpos * 85.0)) * 0.5;
		c = mix(c, c * vec3(0.5, 0.42, 0.33), clamp(laikku, 0.0, 1.0) * lika);
	}
	if (korko != 0.0) {
		NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	}
	if (lehti > 0.5) {
		c *= COLOR.r;
		if (raita.a > 0.5) {
			float w = smoothstep(0.0045, 0.0055, UV.y) * (1.0 - smoothstep(0.0095, 0.0105, UV.y))
				+ smoothstep(0.0135, 0.0142, UV.y) * (1.0 - smoothstep(0.0158, 0.0165, UV.y));
			c = mix(c, raita.rgb * COLOR.r, w * step(0.5, COLOR.g));
		} else {
			float t = min(UV.x, UV.y);  // tikkaus puoli senttiä reunasta
			c *= 1.0 - 0.35 * COLOR.g * smoothstep(0.0048, 0.0054, t) * (1.0 - smoothstep(0.0064, 0.0070, t));
		}
	} else if (pt.z > 0.0 && pt.z < 1.5) {
		// Lehden varjo kaarrokkeella: kaulan juuresta alas noin 5 cm.
		c *= 1.0 - 0.34 * smoothstep(0.080, 0.045, -UV2.x);
	}
	ALBEDO = c;
	ROUGHNESS = karheus;
	SPECULAR = 0.35;
}
