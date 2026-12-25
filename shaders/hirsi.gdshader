shader_type spatial;
// Pyöröhirsi (hirsi.gd): harmaantunut mänty, syyt hirren suuntaan, kuivumishalkeamat, oksat ja päissä vuosirenkaat. Terva on
// läpikuultava kalvo puun päällä: ohut on kullanruskea ja paksu lähes musta, tuore kiiltää. Kalvon paksuus tulee kartasta
// (terva_game.gd: R = paksuus / 2, seinän taso UV2) tai koko hirrelle samana (tervattu).
// Verkko: UV = (matka hirren suuntaan m, kulma 0..1), UV2 = kohta kartalla (< 0 = ei kartalla), COLOR.r = 1 vaippa / 0 pää,
// COLOR.g = hirren sävy, COLOR.b = siemen.

uniform float tervattu : hint_range(0.0, 1.5) = 0.0;
uniform float tuore : hint_range(0.0, 1.0) = 0.0;  // 1 = märkä kiilto, 0 = imeytynyt
uniform bool kartalla = false;
uniform float umpeen : hint_range(0.0, 1.0) = 0.0;  // valmis seinä: paljaat raot ja paksut kohdat tasoittuvat
uniform sampler2D kartta : filter_linear, repeat_disable;
uniform vec2 kartan_koko = vec2(2.8, 1.96);  // m
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

float ko(vec2 p) {
	return texture(noise_tex, p).r;
}

void fragment() {
	float s = COLOR.b * 17.0;
	float vaippa = COLOR.r;
	float a = UV.x + s;
	// Kulma metreiksi (säde n. 0,09 m): kuvion mittakaava on sama kaikkialla vaipalla.
	float b = UV.y * 0.565;
	float laikku = ko(vec2(a * 0.35, b * 0.9 + s));
	float syy = ko(vec2(a * 0.22 + laikku * 0.04, b * 7.5 + s * 0.3));
	float hieno = ko(vec2(a * 0.9, b * 26.0 + s * 0.7));
	// Pitkittäiset kuivumishalkeamat: kapea tumma viiva, joka vaeltaa hieman ja katkeilee.
	float linja = abs(b - 0.565 * fract(COLOR.b * 3.7 + 0.13) - (ko(vec2(a * 0.12, s)) - 0.5) * 0.05);
	float linja2 = abs(b - 0.565 * fract(COLOR.b * 7.9 + 0.55) - (ko(vec2(a * 0.17, s + 0.4)) - 0.5) * 0.06);
	float auki = smoothstep(0.42, 0.56, ko(vec2(a * 0.31, s * 1.7)));
	float auki2 = smoothstep(0.5, 0.6, ko(vec2(a * 0.43, s * 2.9)));
	// Pikselin koko pinnalla: pikseliä kapeampi halkeama levenee ja haalenee eikä kohoa, muuten viiva katkeilee välkkyviksi pisteiksi.
	float px = max(fwidth(b), 1e-5);
	float halkeama = max((1.0 - smoothstep(0.0008, 0.0030 + px, linja)) * auki, (1.0 - smoothstep(0.0006, 0.0022 + px, linja2)) * auki2)
		* min(1.0, 0.0036 / px) * vaippa;
	float halki_koho = halkeama * smoothstep(0.7, 3.0, 0.0030 / px);
	// Oksat: soikea tumma kohta harvakseltaan, syyt kiertävät sen.
	vec2 ruutu = vec2(a / 0.62, UV.y * 4.0);
	vec2 ri = floor(ruutu);
	vec2 arpa = fract(sin(vec2(dot(ri, vec2(127.1, 311.7)), dot(ri, vec2(269.5, 183.3))) + s) * 43758.5);
	vec2 rk = (fract(ruutu) - (0.25 + 0.5 * arpa)) * vec2(0.62, 0.141);
	float ok_r = length(rk * vec2(0.75, 1.0));
	float oksa = (1.0 - smoothstep(0.009, 0.0125, ok_r)) * step(arpa.x, 0.55);
	float oksan_keha = (1.0 - smoothstep(0.011, 0.024, ok_r)) * step(arpa.x, 0.55);

	vec3 ruskea = vec3(0.3, 0.215, 0.135);
	vec3 harmaa = vec3(0.285, 0.265, 0.235);
	vec3 puu = mix(ruskea, harmaa, smoothstep(0.3, 0.62, laikku * 0.6 + COLOR.g * 0.4));
	puu *= 0.72 + 0.5 * syy;
	puu *= 0.84 + 0.32 * hieno;
	puu = mix(puu, puu * vec3(0.72, 0.6, 0.5), oksan_keha * 0.6);
	puu = mix(puu, vec3(0.13, 0.085, 0.05), oksa * 0.85);
	puu *= 1.0 - 0.82 * halkeama;

	// Pää: vuosirenkaat ytimen ympärillä ja säteittäiset halkeamat.
	float r = length(opos.xz + (vec2(ko(vec2(s, 0.2)), ko(vec2(0.7, s))) - 0.5) * 0.02);
	float kulma = atan(opos.z, opos.x);
	float lusto = 0.5 + 0.5 * sin(r * 1250.0 + 5.0 * ko(vec2(kulma * 0.3, s)));
	float sade = abs(fract(kulma * 0.477 + s) - 0.5) * r * 2.1;
	float paahalki = (1.0 - smoothstep(0.0005, 0.0024, sade)) * smoothstep(0.004, 0.02, r);
	vec3 paa = mix(vec3(0.34, 0.265, 0.18), vec3(0.23, 0.205, 0.175), smoothstep(0.35, 0.65, ko(opos.xz * 4.0 + s)));
	paa *= 0.74 + 0.34 * lusto;
	paa *= 1.0 - 0.8 * paahalki;
	puu = mix(paa, puu, vaippa);

	// Tervakalvo: harjan juovat hirren suuntaan, halkeamat imevät enemmän.
	float juovat = ko(vec2(a * 0.5, UV2.y * 21.0 + 0.3));
	float f = tervattu * (0.82 + 0.42 * (0.55 * juovat + 0.45 * laikku));
	float kohouma = 0.0;
	if (kartalla && UV2.x > 0.0 && UV2.x < 1.0) {
		vec2 k = UV2;
		float p = texture(kartta, k).r * 2.0;
		p = mix(p, clamp(p, 0.92, 1.22), umpeen);
		float ohut = 1.0 - smoothstep(0.55, 1.15, p);
		// Ohuessa kalvossa näkyy harjan jälki: karvojen välit jäävät paljaammiksi.
		f = p * mix(1.0, 0.45 + 1.15 * smoothstep(0.32, 0.62, juovat), ohut);
		kohouma = max(p - 1.15, 0.0);
	}
	f += halkeama * min(f, 1.0) * 0.6;
	vec3 lapi = exp(-vec3(1.55, 2.35, 3.3) * f);
	vec3 c = puu * lapi + vec3(0.020, 0.0095, 0.0045) * smoothstep(0.1, 1.0, f);
	ALBEDO = c;

	// Pinnan muoto: syyt, halkeamat ja oksat; paksu terva täyttää hienon rakenteen ja valuma kohoaa.
	float tasoitus = 1.0 - 0.65 * smoothstep(0.4, 1.3, f);
	float kork = ((syy - 0.5) * 0.0016 + (hieno - 0.5) * 0.0007) * tasoitus * vaippa - halki_koho * 0.0024 * mix(1.0, 0.4, smoothstep(0.4, 1.3, f)) + oksan_keha * 0.0009 * vaippa
		- (1.0 - vaippa) * (paahalki * 0.003 - lusto * 0.0004) + kohouma * 0.0042;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dFdx(kork) * r1 + dFdy(kork) * r2);
	// Kaukana pikseli kattaa monta syytä: kohouma häipyy, ettei seinä välky.
	float lahella = 1.0 - smoothstep(2.5, 9.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * n - g * lahella);

	float marka = smoothstep(0.35, 1.05, f) * tuore;
	ROUGHNESS = mix(mix(0.93, 0.62, smoothstep(0.3, 1.0, f)), 0.17 + 0.12 * hieno, marka);
	SPECULAR = mix(0.25, 0.55, max(marka, 0.5 * smoothstep(0.3, 1.0, f)));
}
