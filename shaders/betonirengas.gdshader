shader_type spatial;
// Vanha betoninen kaivonrengas tulisijana (kaivonrengas.gd): valun kohina, huokoset ja muottisauma, valumajuovat, maasta noussut
// lika ja sammal, halkeamat sekä noki sisällä ja kielinä reunan yli. UV = (kulma 0..1, matka profiilia pitkin m; ulkokyljessä sama
// kuin korkeus), pisteväri: r = noki, g = kuumuudessa lohjennut tuore murtopinta (kiviaines näkyy), b = korkeus maasta.

uniform float ymparys = 2.6;  // renkaan ulkokehä (m)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float n(vec2 p) { return texture(noise_tex, p).r; }

// Halkeama: pystysuora mutkitteleva viiva kohdassa u0 (m kehällä), ylhäältä alas korkeuteen y0.
float halkeama(vec2 p, float u0, float y0, float lev) {
	float x = p.x - u0 - (n(vec2(0.3 + u0, p.y * 1.7)) - 0.5) * 0.16 - (n(vec2(u0, p.y * 6.0)) - 0.5) * 0.03;
	return (1.0 - smoothstep(lev * 0.4, lev, abs(x))) * smoothstep(y0, y0 + 0.05, p.y);
}

void fragment() {
	vec2 p = vec2(UV.x * ymparys, UV.y);
	float iso = n(p * 0.45);
	float keski = n(p * 1.6 + 0.37);
	float hieno = n(p * 7.0 + 0.11);
	vec3 c = mix(vec3(0.4, 0.39, 0.365), vec3(0.58, 0.565, 0.53), smoothstep(0.25, 0.75, iso * 0.6 + keski * 0.4));
	c *= 0.88 + 0.24 * hieno;
	// Huokoset (ilmakuplat valussa).
	float huok = smoothstep(0.69, 0.75, n(p * 13.0 + 0.61));
	c *= 1.0 - 0.4 * huok;
	// Valumajuovat reunalta alas ja maasta noussut lika ja sammal.
	float kor = COLOR.b * 0.6;
	float juova = smoothstep(0.5, 0.72, n(vec2(p.x * 1.5, p.y * 0.22 + 0.2))) * smoothstep(0.0, 0.3, kor);
	c *= 1.0 - 0.3 * juova;
	float lika = 1.0 - smoothstep(0.02, 0.17, kor - 0.09 * (keski - 0.5));
	c = mix(c, vec3(0.27, 0.24, 0.17) * (0.7 + 0.6 * hieno), lika * 0.62);
	float sammal = smoothstep(0.52, 0.66, iso * 0.5 + keski * 0.5) * (1.0 - smoothstep(0.05, 0.2, kor));
	c = mix(c, vec3(0.2, 0.27, 0.09) * (0.7 + 0.7 * hieno), sammal * 0.7);
	// Lohkeama: karkea murtopinta, vaalea sementti ja tummat ja punertavat kivet.
	float kivet = smoothstep(0.5, 0.56, n(p * 9.0 + 0.8));
	vec3 murto = mix(vec3(0.72, 0.7, 0.65), mix(vec3(0.36, 0.34, 0.33), vec3(0.55, 0.42, 0.36), step(0.5, n(p * 3.0))), kivet);
	c = mix(c, murto * (0.8 + 0.4 * hieno), COLOR.g);
	float hal = max(halkeama(p, 0.43, 0.02, 0.006), max(halkeama(p, 1.62, 0.17, 0.005), halkeama(p, 2.2, 0.1, 0.004)));
	c *= 1.0 - 0.82 * hal;
	// Noki: sisäpinta musta, reunalla epätasaiset kielet.
	float noki = smoothstep(0.3, 0.7, COLOR.r + ((n(vec2(p.x * 1.3, p.y * 0.35 + 0.5)) - 0.5) * 0.9 + (hieno - 0.5) * 0.35) * smoothstep(0.0, 0.15, COLOR.r));
	c = mix(c, vec3(0.035, 0.032, 0.03) * (0.8 + 0.6 * hieno), noki * 0.95);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	SPECULAR = 0.2;
}
