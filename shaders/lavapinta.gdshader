shader_type spatial;
// Oulujärven lavan pinnat (oulujarven_lava.gd) kappaleen omassa avaruudessa: limilaudoitus (kulma 0), pystylaudat (90), vinolaudoitus
// (45) ja poimupelti. Laudan raja suodatetaan pikselin koon mukaan (fwidth): kaukana raidat sulautuvat keskisävyyn eikä seinä väreile.
// Seinän suunta tulee normaalista: x- tai z-seinä. poikki = muu kuin nolla: laudoituksen poikkisuunta itse (katto ja lattia).
uniform vec3 vari : source_color = vec3(0.46, 0.50, 0.54);
uniform float kulma = 0.0;    // laudan suunta asteina vaakasuorasta
uniform float leveys = 0.12;  // laudan näkyvä leveys (m)
uniform float rako = 0.05;    // sauman osuus leveydestä
uniform float limi = 1.0;     // 1 = limilauta: ylempi lauta varjostaa alemman yläreunan
uniform float syy = 0.0;      // 1 = maalaamaton puu: syyt ja oksat näkyvät
uniform float kuluma = 0.5;   // haalistuneet laikut ja lika sokkelin rajassa
uniform float poimu = 0.0;    // 1 = poimupelti, leveys = aallon pituus
uniform float karheus = 0.85;
uniform vec3 poikki = vec3(0.0);
uniform float tayte = 0.0;    // 1 = sisäpinta lamppujen valossa: taivaan sininen täytevalo pois, lämmin tilalle
varying vec3 p;
varying flat float x_seina;
varying vec3 sivu;

float haja(float v) {
	return fract(sin(v * 127.1) * 43758.5453);
}

float koh(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	float a = i.x + i.y * 57.0;
	return mix(mix(haja(a), haja(a + 1.0), f.x), mix(haja(a + 57.0), haja(a + 58.0), f.x), f.y);
}

void vertex() {
	p = VERTEX;
	x_seina = step(abs(NORMAL.x), abs(NORMAL.z));
	vec3 v = dot(poikki, poikki) > 0.0 ? poikki : mix(vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), x_seina);
	sivu = (MODELVIEW_MATRIX * vec4(v, 0.0)).xyz;
}

void fragment() {
	bool taso = dot(poikki, poikki) > 0.0;
	float h = mix(p.z, p.x, x_seina);
	float a = radians(kulma);
	float s = taso ? dot(p, poikki) : p.y * cos(a) + h * sin(a);
	float pit = taso ? dot(p, vec3(poikki.z, 0.0, poikki.x)) : h * cos(a) - p.y * sin(a);
	float q = s / leveys;
	float w = max(fwidth(q), 0.0005);
	float lauta = floor(q);
	float f = fract(q);
	float tarkka = 1.0 - smoothstep(0.10, 0.42, w);  // alle kahden pikselin laudat keskisävyksi (väreily)
	vec3 c = vari;
	if (poimu > 0.5) {
		float aalto = sin(q * TAU);
		c *= mix(1.0, 0.90 + 0.12 * aalto, tarkka);
		NORMAL = normalize(NORMAL + normalize(sivu) * cos(q * TAU) * 0.55 * tarkka);
	} else {
		float sauma = clamp((min(f + w * 0.5, rako) - max(f - w * 0.5, 0.0)) / w, 0.0, 1.0) + clamp((f + w * 0.5 - 1.0) / w, 0.0, 1.0);
		float varjo = limi * smoothstep(0.80, 1.0, f) * 0.22;
		float jatko = floor(pit / 4.2 + haja(lauta + 9.0) * 7.0);
		float savy = mix(0.95, 1.05, haja(lauta * 1.7 + jatko * 13.0 + x_seina * 41.0));
		c *= mix(1.0 - rako * 0.55 - limi * 0.05, savy * (1.0 - varjo) * mix(1.0, 0.52, clamp(sauma, 0.0, 1.0)), tarkka);
		if (syy > 0.0) {
			float lahella = 1.0 - smoothstep(4.0, 13.0, length(VERTEX));
			float juova = koh(vec2(s * 140.0, pit * 3.0 + lauta * 17.0)) * 0.65 + koh(vec2(s * 45.0, pit * 0.8 + lauta * 5.0)) * 0.35;
			c *= mix(1.0, mix(0.70, 1.18, juova), syy * mix(0.25, 1.0, lahella));
			vec2 ok = vec2(pit / 0.9 + haja(lauta) * 5.0, 0.0);
			float d = length(vec2((fract(ok.x) - 0.5) * 0.9, (f - 0.3 - 0.4 * haja(lauta + floor(ok.x) * 3.0)) * leveys));
			c *= mix(1.0, mix(0.45, 1.0, smoothstep(0.008, 0.018, d)), syy * lahella * step(0.45, haja(lauta * 3.1 + floor(ok.x))));
		}
	}
	float laikku = koh(vec2(h, p.y) * 0.55 + vec2(h * 0.13, 3.0)) * 0.6 + koh(vec2(h * 3.5, p.y * 0.7)) * 0.4;
	c *= mix(1.0, mix(0.86, 1.10, laikku), kuluma);
	if (!taso) {
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.72, 0.70, 0.60), kuluma * 0.55 * (1.0 - smoothstep(0.05, 0.55, p.y + laikku * 0.25)));
	}
	ALBEDO = c;
	AO = 1.0 - 0.7 * tayte;
	EMISSION = c * vec3(0.50, 0.38, 0.25) * tayte;
	ROUGHNESS = karheus;
	METALLIC = poimu * 0.2;
}
