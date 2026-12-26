shader_type spatial;
render_mode cull_disabled;
// Rasvanapin kermavaahto tai margariini, jossa on ruskeita raitoja ja pisteitä (scripts/rasva_aine.gd). Kuvio lasketaan kappaleen
// omista koordinaateista millimetreinä, joten se pysyy kiinni rasvassa, kun kädet liikkuvat, eikä verkko tarvitse UV:tä.

uniform vec3 pohja : source_color = vec3(0.99, 0.96, 0.88);
uniform float karheus = 0.62;
uniform vec3 ruskea : source_color = vec3(0.38, 0.19, 0.06);
uniform vec3 siirto = vec3(0.0); // eri kuvio eri nokareisiin

varying vec3 paikka;

void vertex() {
	paikka = VERTEX * 1000.0 + siirto;
}

float arpa(vec3 c) {
	c = fract(c * vec3(0.1031, 0.1030, 0.0973));
	c += dot(c, c.yxz + 33.33);
	return fract((c.x + c.y) * c.z);
}

float kohina(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(arpa(i), arpa(i + vec3(1, 0, 0)), f.x), mix(arpa(i + vec3(0, 1, 0)), arpa(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(arpa(i + vec3(0, 0, 1)), arpa(i + vec3(1, 0, 1)), f.x), mix(arpa(i + vec3(0, 1, 1)), arpa(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void fragment() {
	float reuna = 0.12 + length(fwidth(paikka)) * 0.5;
	// Raidat: kohinan tasa-arvokäyrä on ohut mutkitteleva viiva. Toinen kohina katkoo sen pätkiksi.
	vec3 q = paikka + 1.2 * vec3(kohina(paikka * 0.5), kohina(paikka * 0.5 + 40.0), kohina(paikka * 0.5 + 80.0));
	float v = abs(kohina(q / 6.5) - 0.5) / 0.13;
	float pala = smoothstep(0.34, 0.46, kohina(paikka / 7.0 + 17.0));
	float raita = (1.0 - smoothstep(0.85 - reuna, 0.85 + reuna, v)) * pala;
	float huntu = (1.0 - smoothstep(0.6, 2.2, v)) * pala;
	// Pisteet: yksi arvottu paikka joka 4,5 mm:n ruudussa, osa ruuduista tyhjiä.
	float piste = 0.0;
	vec3 r = paikka / 4.5;
	vec3 ruutu = floor(r);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 c = ruutu + vec3(float(x), float(y), float(z));
				if (arpa(c + 5.0) < 0.42) {
					continue;
				}
				vec3 kohta = c + 0.15 + 0.7 * vec3(arpa(c + 11.0), arpa(c + 23.0), arpa(c + 37.0));
				float koko = mix(0.75, 1.5, arpa(c + 51.0));
				float d = length(r - kohta) * 4.5;
				piste = max(piste, 1.0 - smoothstep(koko - reuna, koko + reuna, d));
			}
		}
	}
	float savy = 0.8 + 0.45 * kohina(paikka * 0.9 + 60.0);
	ALBEDO = mix(pohja, mix(pohja, ruskea, 0.55), huntu * 0.35);
	ALBEDO = mix(ALBEDO, ruskea * savy, max(raita, piste));
	ROUGHNESS = mix(karheus, 0.45, max(raita, piste));
}
