shader_type spatial;
render_mode cull_back, shadows_disabled, depth_draw_always;
// Avoin juomalasi (scripts/juomalasit.gd): seinämä, umpilasinen pohja, jalka ja kahva, juoma, vaahto kyljessä, kuplat ja vaahdon jäljet.
// Tausta näkyy läpi taittuneena: tyhjä seinämä taittaa vain reunoilta, juoma ja umpilasi kääntävät taustan kuin linssi.
// Juoman pinta pysyy vaakasuorassa, ja kallistettaessa se jää lasin huulen alle. COLOR.r = umpilasi, COLOR.g = paikallinen säde / 0,05 m.
uniform sampler2D ruutu : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 juoma : source_color = vec4(0.97, 0.99, 1.0, 0.0);  // läpi kulkevan valon väri, a = sameus
uniform vec3 vaahto_vari : source_color = vec3(0.92, 0.88, 0.78);
uniform float pinta = -1.0;    // juoman pinta lasin akselilla (m pohjasta); alle 0 = tyhjä
uniform float vaahto = 0.0;    // vaahdon paksuus (m)
uniform float pohja = 0.02;    // sisäpohja: tämän alla on umpilasia
uniform float huuli_y = 0.19;
uniform float huuli_r = 0.037;
uniform float jalki = 0.0;     // vaahdon jälkien yläraja (m), 0 = ei jälkiä
uniform float kuplat = 0.0;
uniform sampler2D paino : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 paino_ala = vec3(0.0);  // painatus kyljessä +Z:lla: yläreuna, korkeus (m) ja puolikas leveys (rad); 0 = ei painatusta
varying float yli;
varying vec3 paikka;
varying float umpi;
varying float oma_r;
varying float vaaka;
varying float poimu;
varying float ulkona;

float arpa(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(arpa(i), arpa(i + vec2(1.0, 0.0)), f.x), mix(arpa(i + vec2(0.0, 1.0)), arpa(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 ylos = normalize(vec3(0.0, 1.0, 0.0) * mat3(MODEL_MATRIX));
	float kallistus = length(ylos.xz) / max(ylos.y, 0.02);
	float taso = min(pinta, huuli_y - vaahto / max(ylos.y, 0.3) - huuli_r * kallistus);
	yli = pinta < 0.0 || taso < pohja ? 1.0 : dot(VERTEX - vec3(0.0, taso, 0.0), ylos);
	paikka = VERTEX;
	umpi = COLOR.r;
	oma_r = mix(length(VERTEX.xz), COLOR.g * 0.05, COLOR.r);
	vaaka = length(NORMAL.xz);
	// Särmät ja uurteet: pinnan suunta poikkeaa sileästä sorvista.
	vec2 ulos = VERTEX.xz / max(length(VERTEX.xz), 0.0001);
	ulkona = dot(ulos, NORMAL.xz) * (1.0 - COLOR.r);
	poimu = (ulos.x * NORMAL.z - ulos.y * NORMAL.x) * (1.0 - COLOR.r) * step(0.004, length(VERTEX.xz));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float nv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float reuna = pow(1.0 - nv, 2.4);
	float kiintea = max(smoothstep(0.4, 0.6, umpi), 1.0 - smoothstep(pohja - 0.0012, pohja + 0.0004, paikka.y));
	float a = atan(paikka.x, paikka.z);
	vec2 q = vec2(a * oma_r, paikka.y);  // metreinä lasin kyljellä
	float neste = (1.0 - kiintea) * (1.0 - smoothstep(-0.0004, 0.0004, yli));
	// Vaahto: kerman ja oluen raja elää kuplien mukaan, yläreuna tarttuu lasiin.
	float ala = yli + 0.0016 * (kohina(q * 420.0) - 0.4) + 0.0012 * (kohina(q * 160.0 + 7.0) - 0.5);
	float vk = vaahto > 0.0001 ? (1.0 - kiintea) * smoothstep(-0.0005, 0.0005, ala) * (1.0 - smoothstep(vaahto - 0.0010, vaahto + 0.0006, yli + 0.0010 * kohina(q * 300.0))) : 0.0;
	neste *= 1.0 - vk;
	// Taitto metreinä kuvatasossa -> ruudun osuutena.
	float m = mix(0.35 * oma_r * reuna, -1.35 * oma_r, max(neste, 0.55 * kiintea)) * vaaka;
	vec2 siirto = n.xy * vec2(1.0, -1.0) * m * vec2(PROJECTION_MATRIX[0][0], abs(PROJECTION_MATRIX[1][1])) * 0.5 / max(-VERTEX.z, 0.05);
	siirto.y *= 1.0 - neste;  // kartiolasissa pystysiirto poimisi juoman pinnan raidaksi
	vec3 tausta = textureLod(ruutu, clamp(SCREEN_UV + siirto, vec2(0.002), vec2(0.998)), neste * 1.2 + kiintea * 0.6).rgb;
	float valoisuus = dot(textureLod(ruutu, SCREEN_UV, 6.0).rgb, vec3(0.3, 0.5, 0.2));
	// Lasi: reunoilla katse kulkee seinämää pitkin, ja lasi näkyy tummana viivana ja sen vieressä kirkkaana.
	vec3 lasi = mix(vec3(0.94, 0.97, 0.96), vec3(0.34, 0.44, 0.41), smoothstep(0.05, 0.80, reuna));
	vec3 lapi = pow(max(juoma.rgb, vec3(0.002)), vec3(0.35 + 1.5 * nv * step(0.001, 1.0 - juoma.b)));
	vec3 valo = tausta * lasi * mix(vec3(1.0), lapi, neste);
	// Umpilasi: pohja kokoaa valoa vaaleiksi ja tummiksi raidoiksi ja värjäytyy juomasta.
	float kerros = (paikka.y - pohja) / 0.0011;
	float tumma = exp(-kerros * kerros) * step(umpi, 0.5) * vaaka;  // sisäpohjan reuna
	float kirkas = exp(-pow((paikka.y - pohja * 0.62) / (pohja * 0.16 + 0.0006), 2.0)) * step(umpi, 0.5) * step(paikka.y, 0.03) * vaaka;
	float juomaa = pinta > 0.0 && yli < 0.0 ? 1.0 : 0.0;
	valo *= 1.0 + kiintea * mix(-0.42, 0.14, smoothstep(0.10, 0.75, nv));
	valo *= 1.0 - 0.45 * tumma;
	valo *= 1.0 + poimu * 1.5;
	valo *= 1.0 - 0.16 * exp(-pow((nv - 0.33) / 0.05, 2.0)) * (1.0 - kiintea) * (1.0 - neste);  // seinämän sisäreuna
	valo = mix(valo, (valo + valoisuus * 0.35) * mix(vec3(1.0), juoma.rgb, 0.8), kiintea * juomaa * step(umpi, 0.5) * 0.65 * smoothstep(pohja * 0.15, pohja, paikka.y));
	valo += vec3(0.90, 1.0, 0.97) * valoisuus * (0.42 * smoothstep(0.35, 0.75, reuna) * (1.0 - smoothstep(0.80, 1.0, reuna)) + 0.30 * kiintea * kirkas);
	// Ikkunan ja lampun heijastus: kapea pystyjuova kyljessä.
	float juova = smoothstep(0.52, 0.56, -n.x) * (1.0 - smoothstep(0.63, 0.67, -n.x)) + 0.45 * smoothstep(0.74, 0.77, n.x) * (1.0 - smoothstep(0.80, 0.83, n.x));
	valo += vec3(1.0) * (valoisuus * 0.55 + 0.02) * juova * (1.0 - smoothstep(0.25, 0.6, abs(n.y))) * (1.0 - vk);
	// Kuplat nousevat jonoina.
	if (kuplat > 0.0 && neste > 0.5) {
		vec2 g = vec2(q.x / 0.0042, q.y / 0.0100);
		float jono = floor(g.x);
		g.y -= TIME * (1.6 + 1.7 * arpa(vec2(jono, 3.0)));
		float h = arpa(vec2(jono, floor(g.y)));
		vec2 d = (fract(g) - vec2(0.30 + 0.40 * h, 0.5)) * vec2(0.0042, 0.0100);
		float koko = 0.00030 + 0.00030 * h;
		valo += (juoma.rgb + 0.25) * (0.05 + valoisuus * 0.8) * kuplat * step(0.45, h) * smoothstep(koko, koko * 0.4, length(d)) * nv;
	}
	float viiva = pinta < 0.0 || vaahto > 0.0001 ? 0.0 : exp(-pow(yli / 0.0008, 2.0)) * (1.0 - kiintea);
	float s = juoma.a * neste;
	vec3 oma = juoma.rgb * mix(1.0, 0.45, reuna) * (0.80 + 0.35 * smoothstep(0.25, 0.45, nv) * (1.0 - smoothstep(0.45, 0.75, nv))) * (1.0 + poimu * 1.3);
	// Vaahdon jäljet: renkaita ja pitsiä siinä, mistä pinta on laskenut.
	float pitsi = 0.0;
	if (jalki > 0.0 && kiintea < 0.5 && yli > vaahto) {
		float w = kohina(vec2(a * 5.0, paikka.y * 260.0)) * 0.55 + kohina(q * 520.0) * 0.45;
		float rengas = 0.5 + 0.5 * sin(paikka.y * 330.0 + 1.6 * kohina(vec2(a * 3.0, 2.0)));
		pitsi = smoothstep(0.62, 0.80, w * 0.75 + rengas * 0.32) * (1.0 - smoothstep(jalki - 0.004, jalki, paikka.y)) * 0.75;
	}
	float rakeet = (0.80 + 0.16 * kohina(q * 1100.0) + 0.14 * kohina(q * 420.0)) * (1.0 + poimu * 0.4);
	vec3 vaahtoa = vaahto_vari * rakeet * mix(0.80, 1.0, smoothstep(0.0, 0.004, yli));
	float peitto = max(vk, pitsi);
	ALBEDO = mix(oma * s + vec3(0.25) * viiva, vaahtoa, peitto);
	EMISSION = valo * (1.0 - s) * (1.0 - 0.35 * viiva) * (1.0 - peitto);
	ROUGHNESS = mix(0.05, 0.35, peitto);
	SPECULAR = 0.6;
	if (paino_ala.z > 0.0) {
		vec2 pu = vec2(0.5 + 0.5 * a / paino_ala.z, (paino_ala.x - paikka.y) / paino_ala.y);
		vec4 pt = texture(paino, pu);
		float pa = pt.a * step(0.3, ulkona) * step(abs(pu.x - 0.5), 0.5) * step(abs(pu.y - 0.5), 0.5);
		ALBEDO = mix(ALBEDO, pt.rgb, pa);
		EMISSION = mix(EMISSION, vec3(valoisuus * 0.30) * juova * (1.0 - smoothstep(0.25, 0.6, abs(n.y))), pa);
		ROUGHNESS = mix(ROUGHNESS, 0.35, pa);
		SPECULAR = mix(SPECULAR, 0.4, pa);
	}
}
