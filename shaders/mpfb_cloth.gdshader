shader_type spatial;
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
uniform vec4 pt = vec4(0.0);  // kauluksen kaarroke: V-aukon kärki y, jyrkkyys, 1 = leikkaus päällä
uniform float lehti = 0.0;  // kauluksen lehti: COLOR.r = varjo, g = yläpinta, UV = matka etureunasta ja ulkoreunasta (m)
uniform vec4 raita : source_color = vec4(0.0);  // pikeen neulekauluksen reunaraidat (a = 0: ei raitoja, tikkaus)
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

void vertex() {
	lpos = CUSTOM2.w > 0.5 ? CUSTOM2.xyz : VERTEX;
	lnorm = CUSTOM2.w > 0.5 ? CUSTOM3.xyz : NORMAL;
	ulko = CUSTOM2.w > 0.5 ? CUSTOM3.w : -1.0;
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;  // raidat siirtoa edeltävästä paikasta
	VERTEX -= NORMAL * kutistus;
}

void fragment() {
	if (pt.z > 0.0) {
		// UV = lepoasennon x ja y, UV2 = korkeus kauluksen taitteesta ja normaalin z (mpfb_kaulus.gd): lpos on jo asennon mukainen.
		if (UV2.x > 0.0 || (UV2.y > 0.0 && abs(UV.x) < (UV.y - pt.x) * pt.y)) {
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
	} else if (pt.z > 0.0) {
		// Lehden varjo kaarrokkeella: kaulan juuresta alas noin 5 cm.
		c *= 1.0 - 0.34 * smoothstep(0.080, 0.045, -UV2.x);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
