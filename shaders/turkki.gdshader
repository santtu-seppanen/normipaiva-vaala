shader_type spatial;
// Eläimen turkki kerroksina (scripts/karhu.gd): sama verkko piirretään monta kertaa (next_pass), joka kerros kauempana ihosta, ja kerroksesta
// jäävät jäljelle vain ne kohdat, joissa karva yltää kerrokseen asti. kuori 0 = iho, 1 = karvan kärki.
// COLOR.rgb = väri (sRGB), COLOR.a = karvan pituus (0 = paljas: kirsu, anturat). CUSTOM0.xyz = paikka lepoasennossa: karvat pysyvät paikoillaan,
// kun eläin liikkuu. TANGENT = karvan suunta ihoa pitkin.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float kuori = 0.0;
uniform float pituus = 0.055;  // m, pisin karva
uniform float tiheys = 13.0;  // karvakuvion toistoja metrillä
uniform vec3 savy : source_color = vec3(1.0);  // yksilön väri
uniform float hengitys = 0.0;  // m, rintakehän laajeneminen
uniform float marka = 0.0;  // 0 kuiva, 1 märkä: karvat tuppoina
uniform sampler3D karvat : repeat_enable, filter_linear_mipmap;  // r = karvan pituus kohdassa, g = karvan oma sävy, b = tupot (harva kohina)

varying vec3 lepo;
varying float pit;

void vertex() {
	lepo = CUSTOM0.xyz;
	pit = COLOR.a;
	float kylki = smoothstep(0.62, 0.0, abs(lepo.z + 0.15)) * smoothstep(0.35, 0.6, lepo.y);
	VERTEX += NORMAL * hengitys * kylki;
	// Karva nousee iholta ja taipuu suuntaansa; alaspäin osoittava karva roikkuu.
	float h = kuori * pituus * pit;
	vec3 suunta = normalize(NORMAL * (1.0 - 0.55 * kuori) + TANGENT.xyz * (0.35 + 0.95 * kuori));
	VERTEX += suunta * h;
	NORMAL = normalize(NORMAL + TANGENT.xyz * 0.25 * kuori);
}

vec3 lineaari(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return OUTPUT_IS_SRGB ? c : mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void fragment() {
	vec3 k = texture(karvat, lepo * tiheys).rgb;
	float tuppo = texture(karvat, lepo * tiheys * 0.13).b;
	float tuppo2 = texture(karvat, lepo * tiheys * 0.41 + 0.37).b;
	if (kuori > 0.0) {
		// Tupot: naapurikarvat ovat yhtä pitkiä, joten pinta on epätasainen eikä harjattu.
		float ylta = k.r * (0.62 + 0.55 * tuppo + 0.25 * tuppo2) * smoothstep(0.02, 0.14, pit);
		if (ylta < kuori * 0.86 + 0.06) {
			discard;
		}
	}
	vec3 c = COLOR.rgb * savy;
	// Karvan tyvi tumma ja varjossa, kärki vaaleampi; yksittäiset karvat eri sävyisiä.
	float valo = mix(1.0, mix(0.42, 1.22, pow(kuori, 0.8)), smoothstep(0.02, 0.2, pit));
	c *= valo * (0.80 + 0.36 * k.g) * (0.84 + 0.30 * tuppo);
	c = mix(c, c * vec3(1.16, 1.06, 0.92), kuori * tuppo2 * 0.6);
	float paljas = 1.0 - smoothstep(0.0, 0.05, pit);
	ALBEDO = lineaari(c);
	ROUGHNESS = mix(0.72 - 0.12 * kuori, 0.58, paljas);
	SPECULAR = mix(0.16 + 0.12 * kuori, 0.35, paljas);
	BACKLIGHT = lineaari(c) * 0.55 * kuori;  // matala aurinko kuultaa karvan kärjistä
	AO = mix(1.0, 0.45 + 0.55 * kuori, smoothstep(0.02, 0.2, pit));
	AO_LIGHT_AFFECT = 0.5;
}
