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
uniform vec4 pt = vec4(0.0);  // kauluksen kaarroke: V-aukon kärki y, jyrkkyys, 1 = leikkaus päällä; 2 = pyöreä pääntie: etäisyys kaulasta edessä ja takana, w = neuleisen pystykauluksen korkeus (takit); 3 = pääntie kaulan juuressa joka puolella (UV2.x)
uniform vec4 kaulam = vec4(0.0);  // kaulan rengas: juuren y, keskikohdan z, säde sivulle ja eteen (mpfb_kaulus.gd)
uniform float reuna_alas = 0.0;  // paidan venepääntien reuna alas kaarrokkeen tasoon (m)
uniform vec2 reuna_matka = vec2(0.05, 0.085);  // etäisyys kaulasta, jolla lasku häipyy (m)
uniform float lehti = 0.0;  // kauluksen lehti: COLOR.r = varjo, g = yläpinta, UV = matka etureunasta ja ulkoreunasta (m)
uniform vec4 raita : source_color = vec4(0.0);  // pikeen neulekauluksen reunaraidat (a = 0: ei raitoja, tikkaus)
// Perusvaatteet (perusvaate.gd): paidan malli lepoasennosta. 0 = pelkkä kangas, 1 = t-paita, 2 = kauluspaita, 3 = työtakki,
// 4 = verkkatakki, 5 = verkkopaita, 6 = hiihtohaalari, 7 = pusero (naisten pyöreä pääntie), 8 = pikee (vohvelineule),
// 9 = erämiehen flanelli (kudottu ruutu, läppätaskut, nahkapaikat), 10 = neuleliivi paidan päällä (porukan_asu.gd),
// 11 = toppatakki (toppatakki.gd).
uniform int paita = 0;
uniform vec4 pmitat = vec4(0.19, 1.44, 0.9, 0.33);  // olkanivelen |x| ja y, helman y, hihan suun |x|
uniform float etu_z = 0.0;
uniform float housut_osa = 0.0;  // 1 = hiihtohaalarin housut
uniform vec3 iho : source_color = vec3(0.85, 0.64, 0.52);  // verkkopaidan silmukoista kaukaa kuultava iho
uniform float lika = 0.0;
uniform vec4 kuosi2 : source_color = vec4(0.05, 0.07, 0.05, 1.0);  // flanellin tumma ruutu, liivin salmiakki
uniform vec4 kuosi3 : source_color = vec4(0.72, 0.64, 0.42, 1.0);  // flanellin vaalea lanka, liivin ristilanka
uniform vec4 kuosi4 : source_color = vec4(0.5, 0.13, 0.07, 1.0);  // flanellin punainen lanka, liivin resorin raita
uniform vec3 liivi = vec3(0.0);  // neuleliivi: V-aukon kärjen y, helman y, 1 = päällä (paita saa liivin varjon)
uniform vec2 avaus = vec2(0.0);  // flanellin avoin yläosa: V:n kärjen y ja jyrkkyys (sama kuin kaarrokkeen pt)
uniform float tasku_auki = 0.0;  // eräflanellin vasen rintatasku auki: läppä ylhäällä, suu näkyvissä (kartta taskussa)
uniform float kyynar = 0.45;  // kyynärnivelen |x| lepoasennossa (nahkapaikat)
uniform vec4 toppa = vec4(0.0);  // toppatakki: tikkausväli (m, 0 = sileä), 1 = erivärinen kaarroke, resorin korkeus, pystykauluksen juuren y (0 = ei kaulus)
uniform float neulos = 0.0;  // 1 = neulekinnas, 2 = huivi (karkeampi neulos kaulan ympäri, kaulam)
uniform float maasto = 0.0;  // 1 = sotilaan kaulus ja kaarroke: sama kuvio kuin sotilas.gd camo_shader, UV metreinä
uniform vec4 maastovarit[5] : source_color;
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

// Raita, jonka paikka on m, puolileveys w; pehmenee pikselin mukaan ja haalenee, kun se on pikseliä kapeampi.
float lanka(float s, float m, float w, float px) {
	return (1.0 - smoothstep(w - 0.5 * px, w + 0.5 * px + 0.00005, abs(s - m))) * min(1.0, 2.0 * w / max(px, 0.00005));
}

// Erämiehen flanellin lankajärjestys (66 mm:n toisto) yhteen suuntaan: vihreä pohja, musta palkki ja sen keskellä punainen
// lanka, vaalea kaksoislanka.
vec3 ruutulanka(float t) {
	float s = fract(t / 0.066) * 0.066;
	float px = fwidth(t);
	vec3 c = mix(color.rgb, kuosi2.rgb, lanka(s, 0.015, 0.0125, px) * 0.92);
	c = mix(c, kuosi4.rgb, lanka(s, 0.015, 0.0014, px) * 0.9);
	c = mix(c, kuosi3.rgb, (lanka(s, 0.044, 0.0011, px) + lanka(s, 0.0495, 0.0011, px)) * 0.8);
	return c;
}

// Vartalon ja hihan pinnan mitat (m): x = matka ympäri, y = pituussuunta, z = 1 hihassa.
vec3 pinnalla(vec3 p) {
	if (abs(p.x) > pmitat.x + 0.02) {
		return vec3(atan(p.z - etu_z, p.y - pmitat.y) * 0.056, abs(p.x), 1.0);
	}
	// Etu- ja takakappale mitataan kumpikin keskeltään; hartioilla suora pala, jonka pituussuunta kulkee selästä rinnalle.
	float w = clamp((p.y - pmitat.y + 0.27) / 0.29, 0.0, 1.0);  // loiva siirtymä: jyrkkä venyttäisi raidan rinnassa
	float dz = abs(p.z - etu_z);
	return vec3(mix(atan(p.x, dz) * 0.158, p.x, w), p.y - dz * 0.6 * w, 0.0);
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

// Neuleliivin alue: x = etäisyys lähimpään reunaan (positiivinen liivin sisällä), y = helmasta.
vec2 liivin_reuna(vec3 p) {
	float ax = abs(p.x);
	vec2 e = (vec2(ax - pmitat.x - 0.040, p.y - pmitat.y + 0.030)) / vec2(0.062, 0.108);
	float kadentie = ax > pmitat.x + 0.040 && e.y > 0.0 ? -1.0 : (length(e) - 1.0) * 0.075;
	float v = (ax - (p.y - liivi.x) * 0.31) * 0.955;
	float niska = kaulasta(p).x - 0.034;
	float paantie = mix(niska, v, smoothstep(-0.015, 0.035, p.z - kaulam.y));
	return vec2(min(kadentie, paantie), p.y - liivi.y);
}

void vertex() {
	lpos = CUSTOM2.w > 0.5 ? CUSTOM2.xyz : VERTEX;
	lnorm = CUSTOM2.w > 0.5 ? CUSTOM3.xyz : NORMAL;
	ulko = CUSTOM2.w > 0.5 ? CUSTOM3.w : -1.0;
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;  // raidat siirtoa edeltävästä paikasta
	VERTEX -= NORMAL * kutistus;
	if (reuna_alas > 0.0) {
		VERTEX -= NORMAL * reuna_alas * (1.0 - smoothstep(reuna_matka.x, reuna_matka.y, kaulasta(lpos).x)) * step(kaulam.x - 0.1, lpos.y);
	}
}

void fragment() {
	float reunasta = 1.0;  // etäisyys pyöreän pääntien reunasta
	if (pt.z > 0.0) {
		// UV = lepoasennon x ja y, UV2 = korkeus kauluksen taitteesta ja normaalin z (mpfb_kaulus.gd): lpos on jo asennon mukainen.
		if (pt.z > 1.5) {
			// Pyöreä pääntie: reuna pt.x (edessä) ja pt.y (takana) kaulan juuresta.
			vec3 k = kaulasta(lpos);
			reunasta = pt.z > 2.5 ? -UV2.x : pt.w > 0.0 ? pt.w - k.z : min(k.x - mix(pt.y, pt.x, k.y), k.z > 0.004 ? -1.0 : 1.0);
			if (reunasta < 0.0) {
				discard;
			}
		} else if (UV2.x > 0.0 || (UV2.y > 0.0 && abs(UV.x) < (UV.y - pt.x) * pt.y)) {
			discard;
		}
	}
	if (avaus.y > 0.0 && lehti < 0.5 && lpos.z > kaulam.y && abs(lpos.x) < (lpos.y - avaus.x) * avaus.y) {
		discard;
	}
	vec3 c = color.rgb;
	if (maasto > 0.5) {
		vec2 mp = UV * 14.0;
		c = maastovarit[0].rgb;
		c = kg_fbm(mp + 11.0) > 0.52 ? maastovarit[1].rgb : c;
		c = kg_fbm(mp * 1.3 + 41.0) > 0.6 ? maastovarit[2].rgb : c;
		c = kg_fbm(mp * 1.1 + 77.0) > 0.64 ? maastovarit[3].rgb : c;
	}
	if (stripes > 0.5) {
		float s = 0.0;
		float z = lpos.z - raita_z;
		if (ulko > 0.3 && (raita_hiha < 0.5 || abs(lpos.x) > 0.085)) {
			float r = clamp(fwidth(z), 0.0006, 0.004);
			s = triple > 0.5 ? max(band(z, 0.0, 0.0055, r), max(band(z, 0.019, 0.0055, r), band(z, -0.019, 0.0055, r))) : band(z, 0.0, 0.015, r);
		}
		c = mix(c, stripe_color.rgb, s);
	}
	if (paita == 9) {
		// Kudottu flanelli: loimi ja kude vuorottelevat toimikkaana, joten värit sekoittuvat ruutujen risteyksissä.
		vec3 q = pinnalla(lpos);
		float toimi = fract((q.x + q.y) * 380.0);
		float lahi = 1.0 - smoothstep(0.35, 1.1, fwidth(q.x + q.y) * 380.0);
		c = mix(ruutulanka(q.x), ruutulanka(q.y), mix(0.5, smoothstep(0.35, 0.65, abs(toimi - 0.5) * 2.0), lahi));
		c *= 0.90 + 0.16 * kg_vn(lpos * 34.0) + 0.10 * (kg_vn(lpos * 620.0) - 0.5) * lahi;  // nukka ja haalistuma
	} else if (flannel > 0.5) {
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
		bool hihassa = ax > pmitat.x + 0.02 && (paita != 11 || lpos.y > pmitat.y - 0.2);  // toppatakin leveä helma ei ole hiha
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
		float rk = paita == 11 ? toppa.z : 0.036;  // resorin korkeus
		if (paita == 4 || paita == 6 || paita == 11) {
			// Vetoketju ja sen vedin, resorit helmassa ja hihansuissa.
			if (lnorm.z > 0.1 && ax < 0.02 && housut_osa < 0.5 && (paita != 11 || lpos.z > etu_z)) {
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
				c = mix(c, c * (0.7 + 0.25 * uurre), 1.0 - smoothstep(rk, rk + 0.001, re));
				c = mix(c, tumma, kg_viiva(re - rk - 0.0015, 0.0010));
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
		if (paita == 11) {
			// Toppatakki: hartiakaarroke ja sen raita, vaakatikkaus kanavineen, tuulilista vetoketjun reunoilla ja vinot taskut.
			bool kaulus = toppa.w > 0.0;
			float res = kaulus ? 1.0 : hihassa ? hihasta : helmasta;
			float taytetty = smoothstep(rk, rk + 0.004, res);
			float raja = hihassa ? pmitat.x + 0.135 - ax : lpos.y - (pmitat.y - 0.088);  // > 0 = kaarroke
			vec3 pinta = kaulus || raja > 0.0 ? kuosi2.rgb : raja > -0.024 ? kuosi3.rgb : color.rgb;
			float ketju = step(0.1, lnorm.z) * step(etu_z, lpos.z) * step(ax, 0.0085) * (hihassa ? 0.0 : 1.0);
			c = mix(c, pinta * (0.95 + 0.07 * kg_vn(lpos * 60.0)), taytetty * (1.0 - ketju));
			tumma = mix(tumma, pinta * 0.55, taytetty);
			float sauma = kg_viiva(raja, 0.0009) + kg_viiva(raja + 0.024, 0.0009) * step(0.5, toppa.y);
			c = mix(c, tumma, clamp(sauma, 0.0, 1.0) * taytetty * (kaulus ? 0.0 : 0.8));
			float vali = max(toppa.x, 0.001);
			float t = kaulus ? (lpos.y - toppa.w) / 0.027 : hihassa ? ax / vali : lpos.y / vali;
			float k = abs(fract(t) - 0.5) * 2.0;  // 1 = sauman kohdalla
			float paalla = kaulus ? 1.0 : step(0.001, toppa.x) * taytetty * (hihassa ? 1.0 : smoothstep(0.0, -0.012, raja + 0.024 * toppa.y));
			float kanava = sqrt(max(0.0, 1.0 - k * k));
			// Rypyt lähtevät saumasta kohtisuoraan ja häipyvät kanavan harjalla.
			float pitkin = kaulus ? atan(lpos.x, lpos.z - kaulam.y) * 0.1 : hihassa ? atan(lpos.z - etu_z, lpos.y - pmitat.y) * 0.075 : atan(lpos.x, lpos.z - etu_z) * 0.17;
			float ryppy = kg_vn(vec3(pitkin * 95.0, floor(t + 0.5) * 7.3, 0.5)) - 0.5;
			korko = mix(korko, korko * 0.6, taytetty) + paalla * ((kaulus ? 0.0045 : 0.0085) * kanava + 0.0042 * ryppy * smoothstep(0.35, 0.95, k));
			// Sileä täyte: loivat painaumat.
			korko += (1.0 - paalla) * taytetty * 0.0055 * kg_vn(lpos * vec3(13.0, 17.0, 13.0));
			float px = fwidth(t);
			c = mix(c, c * 0.62, paalla * (1.0 - smoothstep(0.02, 0.05 + px, 1.0 - k)) * 0.8);
			if (!kaulus && !hihassa && edessa > 0.5) {
				c = mix(c, tumma, kg_viiva(ax - 0.026, 0.0008) * taytetty * 0.8);
				c = mix(c, tumma, kg_tikki(ax - 0.022, lpos.y) * taytetty * 0.6);
				// Vino tasku: vetoketjullinen suu sivulla.
				vec2 a = vec2(0.085, pmitat.z + 0.215);
				vec2 b = vec2(0.118, pmitat.z + 0.085);
				vec2 q = vec2(ax, lpos.y);
				float h = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
				float sd = length(q - a - (b - a) * h);
				c = mix(c, tumma, 1.0 - smoothstep(0.0062, 0.0070, sd));
				c = mix(c, vec3(0.55, 0.56, 0.58), (1.0 - smoothstep(0.0016, 0.0022, sd)) * 0.8);
				korko -= 0.0016 * (1.0 - smoothstep(0.004, 0.008, sd));
			}
			karheus = mix(0.92, rough, taytetty);
		}
		if (paita == 8) {
			// Pikee: vohvelisidos, resori hihansuussa vihrein raidoin ja kirjailtu lippu rinnassa.
			vec3 q = pinnalla(lpos);
			vec2 g = q.xy / vec2(0.0024, 0.0021);
			g.x += 0.5 * mod(floor(g.y), 2.0);
			float lahi = 1.0 - smoothstep(0.3, 0.9, max(fwidth(g.x), fwidth(g.y)));
			float kuoppa = 1.0 - smoothstep(0.12, 0.46, length(fract(g) - 0.5));
			c *= 1.0 - 0.13 * kuoppa * lahi;
			korko -= 0.00030 * kuoppa * lahi;
			if (hihassa) {
				float ur = atan(lpos.z - etu_z, lpos.y - pmitat.y) * 190.0;
				float uurre = mix(0.5 + 0.5 * sin(ur), 0.5, smoothstep(0.5, 1.6, fwidth(ur)));
				float re = 1.0 - smoothstep(0.0265, 0.0270, hihasta);
				c = mix(c, color.rgb * (0.84 + 0.18 * uurre), re);
				float px = fwidth(hihasta);
				c = mix(c, kuosi2.rgb, max(lanka(hihasta, 0.0165, 0.0024, px), lanka(hihasta, 0.0095, 0.0011, px)));
				c = mix(c, tumma, kg_viiva(hihasta - 0.0275, 0.0007) * 0.7);
				korko += 0.0007 * uurre * re + 0.0006 * re;
			}
			if (liivi.z > 0.5 && !hihassa) {
				float lr = -liivin_reuna(lpos).x;  // liivin reunan varjo paidalla
				c *= 1.0 - 0.42 * smoothstep(0.013, 0.0, lr) * step(0.0, lr);
			}
			if (liivi.z > 0.5 && hihassa) {
				float lr = -liivin_reuna(lpos).x;
				c *= 1.0 - 0.30 * smoothstep(0.014, 0.0, lr) * step(0.0, lr);
			}
		}
		if (paita == 9) {
			vec3 q = pinnalla(lpos);
			vec3 nahka = vec3(0.115, 0.052, 0.022) * (0.75 + 0.5 * kg_vn(lpos * 90.0));
			vec3 sarvi = vec3(0.20, 0.11, 0.05);
			if (!hihassa) {
				// Hartiakaarroke: edessä saumalinja olan alla, takana lapojen päällä.
				float ks = lpos.y - (lpos.z > etu_z ? pmitat.y - 0.012 : pmitat.y - 0.052);
				c = mix(c, tumma, kg_viiva(ks, 0.0010) * 0.85);
				c = mix(c, tumma, max(kg_tikki(ks - 0.004, lpos.x), kg_tikki(ks - 0.010, lpos.x)) * 0.6);
				korko += 0.0009 * smoothstep(-0.0005, 0.0008, ks);
				if (edessa > 0.5) {
					// Nappilista: kaksoistikkaus ja sarvinapit, joissa on reunus ja neljä reikää.
					c = mix(c, tumma, kg_viiva(ax - 0.0175, 0.0010) * 0.85);
					c = mix(c, tumma, kg_tikki(ax - 0.0125, lpos.y) * 0.6);
					korko += 0.0020 * (1.0 - smoothstep(0.0165, 0.0185, ax));
					// Rintataskut: palje, suippo läppä ja nappi.
					vec2 tq = vec2(ax - 0.096, lpos.y - (pmitat.y - 0.118));
					float sd = kg_laatikko(tq, vec2(0.051, 0.060));
					c = mix(c, tumma * 0.8, kg_viiva(sd, 0.0011) * 0.9);
					c = mix(c, tumma, kg_tikki(sd + 0.004, tq.x + tq.y) * 0.6);
					c = mix(c, tumma, kg_viiva(abs(tq.x) - 0.007, 0.0008) * step(sd, -0.001) * 0.55);
					korko += 0.0022 * (1.0 - smoothstep(-0.0022, 0.0004, sd));
					bool auki = tasku_auki > 0.5 && lpos.x > 0.0;
					float ly = auki ? 0.066 - (tq.y - 0.066) / 0.92 : tq.y;  // avoin läppä on kääntynyt saumastaan ylös
					if (auki) {
						// Taskun suu: tumma rako saumatun yläreunan takana.
						float suu = smoothstep(0.0585, 0.0600, tq.y) * (1.0 - smoothstep(0.0650, 0.0668, tq.y)) * step(abs(tq.x), 0.0505);
						c = mix(c, c * 0.16, suu);
						c = mix(c, tumma, kg_tikki(tq.y - 0.0520, tq.x) * step(abs(tq.x), 0.050) * 0.7);
						korko -= 0.0030 * suu;
					}
					float karki = 0.016 + 0.018 * (1.0 - clamp(abs(tq.x) / 0.053, 0.0, 1.0));
					float la = max(max(abs(tq.x) - 0.0535, ly - 0.066), 0.052 - karki - ly);
					c = mix(c, c * 0.45, (1.0 - smoothstep(0.0, 0.005, la)) * step(0.0, la) * 0.55);  // läpän varjo
					vec3 qla = ruutulanka(tq.x * 0.94 + 0.013) * 0.5 + ruutulanka(ly + 0.027) * 0.5;
					c = mix(c, qla * (auki ? 0.84 : 1.06), 1.0 - smoothstep(-0.0004, 0.0004, la));
					c = mix(c, tumma, kg_tikki(la + 0.0045, tq.x + tq.y) * step(la, 0.0) * 0.7);
					korko += 0.0024 * (1.0 - smoothstep(-0.0014, 0.0004, la));
					if (auki) {  // napinläpi
						c = mix(c, tumma * 0.5, kg_viiva(kg_laatikko(vec2(tq.x, ly - 0.026), vec2(0.0062, 0.0001)), 0.0009) * 0.9);
					}
					vec2 np = vec2(lpos.x, (fract((lpos.y - pmitat.z) / 0.088) - 0.5) * 0.088);
					vec2 lp = vec2(tq.x, tq.y - 0.026);
					vec2 nq = length(lp) < 0.012 ? lp : np;
					float nd = length(nq);
					float reiat = 1.0 - smoothstep(0.0006, 0.0011, length(abs(nq) - 0.0014));
					vec3 nc = sarvi * (0.7 + 0.9 * smoothstep(-0.004, 0.004, nq.y + nq.x * 0.4)) * (1.0 + 0.7 * kg_viiva(nd - 0.0047, 0.0006));
					c = mix(c, c * 0.5, (1.0 - smoothstep(0.0058, 0.0085, length(nq + vec2(0.0, 0.0012)))) * 0.7);
					c = mix(c, mix(nc, vec3(0.03), reiat), 1.0 - smoothstep(0.0056, 0.0061, nd));
					korko += 0.0016 * (1.0 - smoothstep(0.0048, 0.0060, nd));
					karheus = mix(karheus, 0.35, 1.0 - smoothstep(0.0054, 0.0062, nd));
				}
			} else {
				// Kalvosin tikkeineen ja nappeineen, kyynärpäässä nahkapaikka (T-asennossa kyynärpää osoittaa taakse, -Z).
				c = mix(c, tumma, kg_viiva(hihasta - 0.064, 0.0011) * 0.9);
				c = mix(c, tumma, max(kg_tikki(hihasta - 0.059, q.x), kg_tikki(hihasta - 0.005, q.x)) * 0.7);
				korko += 0.0018 * (1.0 - smoothstep(0.0625, 0.065, hihasta));
				float nk = length(vec2(hihasta - 0.032, q.x + 0.038));
				c = mix(c, sarvi * 1.3, 1.0 - smoothstep(0.0052, 0.0058, nk));
				korko += 0.0014 * (1.0 - smoothstep(0.0045, 0.0058, nk));
				vec2 pk = vec2(ax - kyynar + 0.004, q.x + 0.088);
				pk.y = min(abs(pk.y), abs(pk.y - 0.352));
				float pd = (length(pk / vec2(0.066, 0.040)) - 1.0) * 0.045;
				c = mix(c, nahka, 1.0 - smoothstep(-0.0004, 0.0004, pd));
				c = mix(c, nahka * 2.6, kg_tikki(pd + 0.0042, atan(pk.y, pk.x) * 0.05) * step(pd, 0.0));
				korko += 0.0016 * (1.0 - smoothstep(-0.0016, 0.0002, pd));
				karheus = mix(karheus, 0.72, step(pd, 0.0));
			}
		}
		if (paita == 10) {
			// Neuleliivi: salmiakkikuvio edessä, takana sileää, resorit V-aukossa, kädenteissä ja helmassa.
			vec2 lr = liivin_reuna(lpos);
			if (lr.x < 0.0 || lr.y < 0.0) {
				discard;
			}
			vec3 q = pinnalla(lpos);
			vec2 sil = vec2(0.0050, 0.0040);  // silmukka
			vec2 g = q.xy / sil;
			float lahi = 1.0 - smoothstep(0.35, 1.0, max(fwidth(g.x), fwidth(g.y)));
			vec2 fr = fract(g) - 0.5;
			vec2 p2 = mix(q.xy, (floor(g) + 0.5) * sil, lahi);  // kuvio askeltaa silmukoittain
			vec2 d = p2 / vec2(0.096, 0.138);
			vec2 r = vec2(d.x + d.y, d.x - d.y);
			float ruutu = mod(floor(r.x) + floor(r.y), 2.0);
			c = color.rgb;
			if (lpos.z > etu_z - 0.005) {
				vec3 toinen = mod(floor(r.x * 0.5 + r.y * 0.5 + 0.25), 2.0) < 0.5 ? kuosi2.rgb : mix(kuosi2.rgb, color.rgb, 0.55);
				c = mix(c, toinen, ruutu);
				vec2 vali = abs(fract(r) - 0.5);
				float ohut = max(1.0 - smoothstep(0.018, 0.030, vali.x), 1.0 - smoothstep(0.018, 0.030, vali.y));
				c = mix(c, kuosi3.rgb, ohut * 0.85);
			}
			float vv2 = abs(fract(g.y + abs(fr.x) * 0.9) - 0.5) * 2.0;  // silmukan V
			c *= mix(0.86, 0.68 + 0.34 * smoothstep(0.05, 0.6, vv2) * smoothstep(0.5, 0.36, abs(fr.x)), lahi);
			korko = korko * 0.8 + 0.0011 * smoothstep(0.0, 0.7, vv2) * smoothstep(0.5, 0.3, abs(fr.x)) * lahi;
			// Resorit.
			float hr = 1.0 - smoothstep(0.0455, 0.0460, lr.y);
			float rr = 1.0 - smoothstep(0.0215, 0.0220, lr.x);
			float ur = mix(q.x, lpos.x * 0.6 + lpos.y + lpos.z * 0.6, max(rr - hr, 0.0)) * 1250.0;
			float uurre = mix(0.5 + 0.5 * sin(ur), 0.5, smoothstep(0.5, 1.6, fwidth(ur)));
			float res = max(hr, rr);
			c = mix(c, color.rgb * (0.55 + 0.45 * uurre), res);
			float rm = hr > 0.5 ? lr.y - 0.018 : lr.x - 0.011;
			c = mix(c, kuosi4.rgb * (0.62 + 0.4 * uurre), res * lanka(rm, 0.0, hr > 0.5 ? 0.0040 : 0.0024, fwidth(rm)));
			korko = mix(korko, 0.0016 * uurre + 0.0010, res);
			c *= 0.70 + 0.30 * smoothstep(0.0, 0.0030, min(lr.x, lr.y));  // pyöristyvä reuna
			karheus = 0.95;
		}
		if (paita == 5) {
			// Verkkopaita: silmukat lomittain; kaukaa iho kuultaa tasaisesti.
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
			if (reuna > 0.014) {
				if (kaukana < 0.5 && reika > 0.5) {
					discard;
				}
				c = mix(c, mix(c, iho, 0.42), kaukana);
				korko += 0.002 * smoothstep(0.36, 0.5, length(fr)) * (1.0 - kaukana);
			}
		}
	}
	if (neulos > 0.5) {
		// Neulekinnas: silmukkajonot sormen suuntaan.
		vec2 g = neulos > 1.5 ? vec2(atan(lpos.x, lpos.z - kaulam.y) * 0.1 / 0.0075, lpos.y / 0.006) : vec2((lpos.z + lpos.y) / 0.0042, abs(lpos.x) / 0.0034);
		float lahi = 1.0 - smoothstep(0.35, 1.1, max(fwidth(g.x), fwidth(g.y)));
		float vv = abs(fract(g.y + abs(fract(g.x) - 0.5) * 0.9) - 0.5) * 2.0;
		c *= mix(0.86, 0.68 + 0.36 * smoothstep(0.05, 0.6, vv), lahi);
		korko += 0.0007 * vv * lahi;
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
	} else if (pt.z < 1.5 && (pt.z > 0.0 || reuna_alas > 0.0)) {
		// Lehden varjo kaulan ympärillä samalla kaavalla kaarrokkeella ja paidalla (pyöreässä pääntiessä pt.z on 2 tai 3): vain
		// kaarrokkeelle piirrettynä varjo päättyi hartialla paidan rosoiseen reunaan.
		c *= 1.0 - 0.3 * smoothstep(0.05, 0.02, kaulasta(lpos).x);
	}
	ALBEDO = c;
	ROUGHNESS = karheus;
	SPECULAR = 0.35;
}
