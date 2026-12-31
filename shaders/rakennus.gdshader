shader_type spatial;
// Rakennuksen puu-, betoni- ja peltipinnat yhdellä materiaalilla (mokki_ulko.gd): koko ulkokuori on yksi piirtokutsu.
// COLOR.rgb = sävy (sRGB), COLOR.a = laudan rako / 4 cm. UV = metrejä laudan poikki ja pitkin, UV2.x = laudan leveys (0 = yksi lauta),
// UV2.y = pinta: 0 maalattu puu ... 1 maalaamaton puu, -1 betoni, -2 maalattu pelti. TANGENT = laudan poikkisuunta.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float haja(float v) {
	return fract(sin(v * 127.1) * 43758.5453);
}

void fragment() {
	float s = UV.x;
	float pit = UV.y;
	float lev = UV2.x;
	float pinta = UV2.y;
	float puu = clamp(pinta, 0.0, 1.0);
	vec3 c = pow(COLOR.rgb, vec3(2.2));  // sävyt lasketaan lineaarisina molemmissa piirtotavoissa
	float lauta = 0.0;
	float kallistus = 0.0;
	if (lev > 0.0) {
		// Rako piirtyy sen mukaan, kuinka suuren osan kuvapisteestä se peittää: kaukana laudoitus sulaa tasaiseksi eikä väreile.
		float q = s / lev;
		float w = max(fwidth(q), 0.0005);
		float f = fract(q);
		float r = COLOR.a * 0.04 / lev;
		lauta = floor(q);
		float tarkka = 1.0 - smoothstep(0.25, 0.7, w);
		float v = w * 0.9;  // suodatus hieman kuvapistettä leveämpi: vino rako ei katkeile
		float sauma = clamp((min(f + v, r) - max(f - v, 0.0)) / (v * 2.0), 0.0, 1.0) + clamp(min(f + v - 1.0, r) / (v * 2.0), 0.0, 1.0);
		c *= mix(1.0 - r * 0.85, mix(0.86, 1.10, haja(lauta + 3.0)) * mix(1.0, 0.13, clamp(sauma, 0.0, 1.0)), tarkka);
		float viiste = 0.012 / lev;
		kallistus = (smoothstep(1.0 - viiste, 1.0, f) - 1.0 + smoothstep(r, r + viiste, f)) * (1.0 - smoothstep(0.04, 0.12, w));
	}
	float lahella = 1.0 - smoothstep(5.0, 18.0, length(VERTEX));
	float laikku = texture(noise_tex, vec2(s * 0.23 + lauta * 0.37, pit * 0.11 + lauta * 0.61)).r;
	if (pinta > -0.5) {
		float syy = texture(noise_tex, vec2(s * 2.3 + lauta * 0.31, pit * 0.10 + lauta * 0.73)).r;
		float juova = texture(noise_tex, vec2(s * 7.0, pit * 0.35 + lauta * 0.19)).r;
		syy = mix(0.5, syy * 0.6 + juova * 0.4, lahella);
		c *= mix(mix(0.88, 1.12, syy), mix(0.45, 1.5, syy), puu) * mix(0.86, 1.14, laikku);
		c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(1.05, 1.0, 0.92), puu * 0.45 * smoothstep(0.35, 0.65, laikku));  // harmaantunut puu
		ROUGHNESS = mix(0.72, 0.9, puu);
		SPECULAR = 0.35;
	} else if (pinta > -1.5) {
		float rae = texture(noise_tex, vec2(s, pit) * 2.7).r;
		c *= mix(0.72, 1.2, rae * 0.5 + laikku * 0.5);
		ROUGHNESS = 0.95;
		SPECULAR = 0.2;
	} else {
		c *= mix(0.82, 1.10, laikku);  // säänyt maalipinta
		ROUGHNESS = mix(0.42, 0.6, laikku);
		METALLIC = 0.25;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
	NORMAL = normalize(NORMAL + TANGENT * kallistus * 0.5);
}
