// VR:n sininen matkustajavaunu valokuvien mukaan: tummansininen alaosa, ohut kerma viiva, kerma ikkunavyö, tummansininen
// yläreuna (ravintolavaunussa punainen) ja vaalea katto. Ikkunat, ovet ja saumat piirretään tässä, ja ikkunoista näkyy
// verhot, istuimet ja vastapuolen ikkunat oikeassa perspektiivissä.
#include "res://shaders/juna.gdshaderinc"

uniform float pituus = 26.4;
uniform bool ravintola = false;
uniform float valo = 0.10;  // sisävalaistus
uniform vec3 sini : source_color = vec3(0.115, 0.185, 0.27);
uniform vec3 kerma : source_color = vec3(0.80, 0.785, 0.69);
uniform vec3 katto_vari : source_color = vec3(0.70, 0.70, 0.67);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

const float JAKO = 1.9;       // ikkunaväli (junamalli.gd IKKUNAVALI)
const vec2 IKKUNA = vec2(0.6, 0.475);  // puolikkaat
const float IKKUNA_Y = 2.635;
const vec2 OVI = vec2(0.42, 1.16);  // oven puolikkaat (vaunun_ovi.gd OVI_L, OVI_K)
const float OVI_Y = 2.24;
#ifdef AUKKO
uniform vec3 aukko = vec3(1.0, 0.0, 0.0);  // x = puoli (+1 tai -1), y = oven keskikohta z, z = 1: tämä on oven oma levy
#endif

varying vec3 p;
varying vec3 no;
varying vec3 vx;
varying vec3 vy;
varying vec3 vz;

void vertex() {
	p = VERTEX;
	no = NORMAL;
	vx = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	vy = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vz = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}

float ikkunat(vec2 q, float raja) {
	float k = clamp(round(q.x / JAKO), -raja, raja);
	return ruutu(vec2(q.x - k * JAKO, q.y - IKKUNA_Y), IKKUNA, 0.09);
}

void fragment() {
	float kylki = step(0.6, abs(no.x)) * step(p.y, 3.62);
	float raja = floor((pituus * 0.5 - 3.1) / JAKO);
	float ovi_z = pituus * 0.5 - 1.45;
	float az = abs(p.z);
#ifdef AUKKO
	// Avoin ovi: korin kyljestä puuttuu oven kohta, ja oven levy on samaa pintaa ilman muuta kylkeä ja ikkunaa.
	float aukossa = ruutu(vec2(p.z - aukko.y, p.y - OVI_Y), OVI, 0.10);
	if (aukko.z > 0.5) {
		if (aukossa > 0.0 || ruutu(vec2(p.z - aukko.y, p.y - 2.74), vec2(0.27, 0.48), 0.11) < 0.0) {
			discard;
		}
	} else if (p.x * aukko.x > 1.2 && aukossa < 0.0) {
		discard;
	}
#endif
	float kohina = texture(noise_tex, vec2(p.z * 0.07, p.y * 0.12 + p.x * 0.1)).r;
	float hieno = texture(noise_tex, vec2(p.z * 0.6, p.y * 0.35 + p.x * 0.4)).r;

	// Maalaus korkeuden mukaan.
	vec3 vari = sini;
	vari = mix(vari, kerma, vali(p.y, 1.84, 1.92));
	vari = mix(vari, kerma, vali(p.y, 2.04, 3.34));
	if (ravintola) {
		vari = mix(vari, vec3(0.60, 0.05, 0.035), vali(p.y, 3.34, 3.6));
	}
	float katto = smoothstep(-0.6, 0.6, (p.y - 3.6) / max(fwidth(p.y), 0.0005));
	vari = mix(vari, katto_vari, katto);
	float karheus = mix(0.30, 0.62, katto);
	float lasi = 0.0;
	float huurre = 0.0;
	vec3 kallistus = vec3(0.0);

	// Katon levysaumat, valumat ja harmaantuminen keskeltä.
	float ks = viiva(mod(p.z + 0.95, JAKO) - 0.95, 0.010);
	vari *= 1.0 - katto * (0.22 * ks + 0.26 * kohina * smoothstep(3.6, 4.3, p.y) + 0.10 * hieno);

	if (kylki > 0.5) {
		vec2 q = p.zy;
		float d = ikkunat(q, raja);
		// WC:n kapea huurreikkuna oven vieressä.
		float dw = ruutu(vec2(az - (ovi_z - 1.02), p.y - 2.66), vec2(0.21, 0.45), 0.09);
		// Ovi: kapea ja korkea ikkuna, sauma ympärillä.
		float od = ruutu(vec2(az - ovi_z, p.y - OVI_Y), OVI, 0.10);
		float oi = ruutu(vec2(az - ovi_z, p.y - 2.74), vec2(0.27, 0.48), 0.11);
		float du = min(min(d, dw), oi);
		lasi = sisalla(du);
		huurre = sisalla(dw);
		float kehys = sisalla(du - 0.032);  // myös lasin alla: muuten maali kuultaa lasin reunasta
		vari = mix(vari, vec3(0.03, 0.035, 0.035), kehys);
		karheus = mix(karheus, 0.7, kehys);
		// Joka toisen ikkunan yläosassa avattava ruutu: alumiinilista.
		float k = round(p.z / JAKO);
		float avattava = step(abs(mod(k, 2.0)), 0.5) * step(abs(k), raja);
		float lista = avattava * sisalla(d) * viiva(p.y - 2.90, 0.016);
		float reuna = avattava * sisalla(d - 0.012) * (1.0 - sisalla(d + 0.018)) * step(2.90, p.y);
		float alu = max(lista, reuna);
		vari = mix(vari, vec3(0.62, 0.63, 0.62), alu);
		lasi *= 1.0 - alu;
		karheus = mix(karheus, 0.35, alu);
		// Ovet: sauma ja hieman syvempi pinta.
		float os = viiva(od, 0.010);
		vari = mix(vari, vari * 0.3, os);
		kallistus.z += sign(p.z) * sign(az - ovi_z) * viiva(od, 0.03) * 0.5 * step(0.32, abs(az - ovi_z));
		// Kyljen levysaumat ikkunavyön alla ja tuuletussäleikkö.
		vari *= 1.0 - 0.25 * viiva(p.y - 1.25, 0.006);
		float sal = vali(p.z, 4.0, 4.5) * vali(p.y, 1.34, 1.6);
		vari = mix(vari, vari * (0.35 + 0.4 * step(0.5, fract(p.y / 0.045))), sal);
	}

	// Oven kahva on samaa verkon pintaa kuin kori (junamalli.gd _vaunu), jotta se katoaa avoimen oven mukana.
	float kahva = step(1.5535, abs(p.x));
	vari = mix(vari, vec3(0.72, 0.72, 0.70), kahva);
	karheus = mix(karheus, 0.35, kahva);
	lasi *= 1.0 - kahva;

	// Lika: jarrupöly alareunassa, valumat ikkunoiden alla.
	float lika = smoothstep(1.95, 1.05, p.y) * (0.3 + 0.7 * hieno) * 0.5;
	vari *= 0.92 + 0.16 * kohina;
	vari = mix(vari, vec3(0.15, 0.125, 0.10), lika);
	karheus += 0.3 * lika;

	// Näkymä ikkunasta sisään.
	vec3 suunta = normalize(vec3(dot(VIEW, normalize(vx)), dot(VIEW, normalize(vy)), dot(VIEW, normalize(vz))));
	vec2 as = -suunta.zy / max(abs(suunta.x), 0.12);
	vec3 sisa = vec3(0.0);
	if (lasi > 0.0) {
		vec2 q = p.zy + as * 2.9;
		float kauko = step(ikkunat(q, raja), 0.0);
		vec3 seina = mix(vec3(0.20, 0.17, 0.12), vec3(0.34, 0.33, 0.29), smoothstep(3.0, 3.6, q.y));
		sisa = mix(seina * (0.35 + valo), vec3(0.40, 0.48, 0.50), kauko * (0.75 - 0.35 * smoothstep(0.3, 1.0, abs(q.x - round(q.x / JAKO) * JAKO) / 0.62)));
		// Istuinten selkänojat, niskaliinat edessä (ravintolassa pöydät ja lamput).
		q = p.zy + as * 0.5;
		float w = q.x - (floor(q.x / JAKO) + 0.5) * JAKO;  // 0 = ikkunoiden välissä
		float tuoli = step(abs(w), 0.36) * step(q.y, 2.60);
		vec3 kangas = ravintola ? vec3(0.30, 0.05, 0.05) : vec3(0.045, 0.085, 0.20);
		sisa = mix(sisa, kangas, tuoli);
		sisa = mix(sisa, vec3(0.55, 0.54, 0.50), tuoli * step(2.36, q.y) * step(abs(w), 0.33));
		if (ravintola) {
			float r = q.x - round(q.x / JAKO) * JAKO;
			sisa = mix(sisa, vec3(0.62, 0.60, 0.54), step(q.y, 2.24) * step(abs(r), 0.42));
			sisa = mix(sisa, vec3(0.95, 0.62, 0.28), step(2.32, q.y) * step(q.y, 2.46) * step(abs(r), 0.10 - (q.y - 2.32) * 0.4));
		}
		// Verhot ikkunan reunoissa.
		q = p.zy + as * 0.08;
		float e = abs(q.x - round(q.x / JAKO) * JAKO);
		float verho = smoothstep(0.40, 0.42, e);
		vec3 vk = (ravintola ? vec3(0.42, 0.10, 0.07) : vec3(0.50, 0.33, 0.23)) * (0.75 + 0.3 * sin(q.x * 75.0));
		sisa = mix(sisa, vk, verho * step(az, raja * JAKO + 0.7));
		// Oven ikkunasta näkyy tumma eteinen, WC:n lasi on maitomainen.
		sisa = mix(sisa, vec3(0.10, 0.11, 0.11), step(ovi_z - 0.4, az));
		sisa = mix(sisa, vec3(0.42, 0.47, 0.46), huurre);
	}
	ALBEDO = mix(vari, sisa, lasi);
	EMISSION = sisa * lasi * valo * vec3(1.0, 0.86, 0.62) * (1.0 - huurre * 0.5);
	ROUGHNESS = mix(clamp(karheus, 0.0, 1.0), 0.06, lasi);
	SPECULAR = mix(0.5, 0.7, lasi);
	NORMAL = normalize(NORMAL + kallistus.y * normalize(vy) + kallistus.z * normalize(vz));
}
