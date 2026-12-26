shader_type spatial;
render_mode diffuse_burley;
// Elokuvan valkokangas (veturitalli_sali.gd): kangas, jolle projektorin kuva lankeaa. kuva = mykkäelokuvan kohtaus (mykkafilmi.gd), josta
// tehdään mustavalkoinen hopeafilmi: jyrkkä sävykäyrä, lämmin sävy, rakeet, naarmut, pöly, välkyntä ja kuvaikkunan pyöristetty reuna.
// ruutu = filmin ruudun numero (18/s), joten rae ja pöly vaihtuvat filmin tahdissa eivätkä näytön.
uniform sampler2D kuva : source_color, filter_linear_mipmap, repeat_disable;
uniform float paalla = 0.0;     // projektorin lamppu 0..1
uniform float filmi = 1.0;      // 0 = pelkkä valkoinen valo (kela lopussa), 1 = kuva
uniform float ruutu = 0.0;
uniform float kirkkaus = 1.25;
uniform float kulu = 1.0;       // naarmujen ja pölyn määrä
uniform vec3 savy : source_color = vec3(1.0, 0.955, 0.86);

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}
float koh(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float r = ruutu;
	// Kuva elää portissa: pieni huojunta ja joskus hyppäys
	vec2 huojunta = vec2(h21(vec2(r, 1.0)) - 0.5, h21(vec2(r, 2.0)) - 0.5) * vec2(0.0012, 0.0030);
	huojunta.y += 0.012 * step(0.985, h21(vec2(r, 9.0))) * kulu;
	vec2 uv = UV + huojunta;
	vec3 k = texture(kuva, uv).rgb;
	float l = dot(k, vec3(0.34, 0.52, 0.14));  // ortokromaattinen filmi: punainen tummana, taivas vaaleana
	l = pow(clamp(l, 0.0, 1.0), 0.80);
	l = clamp((l - 0.045) * 1.22, 0.0, 1.0);
	l = l * l * (3.0 - 2.0 * l) * 0.55 + l * 0.45;
	// Rae: karkeampi keskisävyissä
	vec2 g = UV * vec2(420.0, 315.0);
	float rae = koh(g + vec2(r * 37.0, r * 91.0)) + 0.6 * koh(g * 1.9 + vec2(r * 13.0, r * 53.0)) - 0.8;
	l += rae * 0.13 * (0.35 + 1.3 * l * (1.0 - l) * 2.0);
	// Naarmut: pystyviivat, jotka vaeltavat hitaasti, ja pölyhiukset
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float jakso = floor(r / (23.0 + fi * 11.0));
		float x = h21(vec2(jakso, fi + 4.0)) + 0.004 * sin(r * 0.3 + fi);
		float on = step(0.42, h21(vec2(jakso, fi + 14.0)));
		float d = smoothstep(0.0016, 0.0004, abs(UV.x - x)) * on * (0.4 + 0.6 * koh(vec2(UV.y * 22.0, r + fi)));
		l += d * (i == 1 ? -0.35 : 0.34) * kulu;
	}
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 c = vec2(h21(vec2(r, fi + 20.0)), h21(vec2(r, fi + 30.0)));
		vec2 d = (UV - c) * vec2(1.333, 1.0);
		float koko = 0.002 + 0.010 * pow(h21(vec2(r, fi + 40.0)), 4.0);
		float s = smoothstep(koko, koko * 0.6, length(d) + 0.003 * koh(d * 400.0)) * step(0.55, h21(vec2(r, fi + 50.0)));
		l = mix(l, h21(vec2(r, fi + 60.0)) > 0.45 ? 0.06 : 0.98, s * kulu);
	}
	l = mix(0.97, l, filmi);
	float valke = 0.93 + 0.07 * h21(vec2(r, 3.0)) - 0.05 * step(0.94, h21(vec2(r, 5.0)));
	// Kuvaikkunan reuna: pyöristetyt kulmat, hieman epäterävä, nukkaa alareunassa
	vec2 q = abs(UV - 0.5) * vec2(1.3333, 1.0) - vec2(0.6666, 0.5) + 0.020 + 0.006;
	float reuna = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.020;
	float karva = 0.004 * koh(vec2(UV.x * 160.0, 2.0)) * step(0.7, koh(vec2(UV.x * 11.0, 8.0)));
	float ala = smoothstep(0.004, -0.004, reuna + karva * step(0.5, UV.y));
	float v = 1.0 - 0.42 * dot(UV - 0.5, UV - 0.5) * 2.0;
	vec3 c = savy * clamp(l, 0.0, 1.05) * valke * v * ala;
	vec2 kude = UV * vec2(3000.0, 2250.0);
	float kangas = 0.985 + 0.03 * h21(floor(kude * 0.12));
	ALBEDO = vec3(0.86, 0.85, 0.80) * kangas * mix(1.0, 0.42, paalla);  // silmä tottuu kuvan valoon: filmin musta näyttää mustalta
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = c * kirkkaus * paalla * kangas;
}
