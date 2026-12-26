shader_type spatial;
// Dv12:n maalaus valokuvien mukaan (1986 Kemi, 2008 Oulu): punainen kori, kerma raita konepeltien kyljissä ja V päädyissä,
// ohjaamon yläosa kerma, säleiköt, luukkujen saumat ja ikkunat. osa 0 = konepelti, 1 = ohjaamo.
#include "res://shaders/juna.gdshaderinc"

uniform int osa = 0;
uniform vec3 puna : source_color = vec3(0.77, 0.085, 0.05);
uniform vec3 kerma : source_color = vec3(0.93, 0.87, 0.69);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 p;
varying vec3 no;
varying vec3 vx;
varying vec3 vy;
varying vec3 vz;

// Vaakasäleiköt kyljessä: z0, z1, y0, y1.
const vec4 SALE[5] = vec4[5](vec4(-2.56, -2.04, 1.98, 2.70), vec4(-1.78, -1.25, 1.98, 2.70), vec4(0.13, 0.61, 1.98, 2.70),
	vec4(0.66, 1.14, 1.98, 2.70), vec4(4.86, 5.28, 1.76, 2.42));
// Luukkujen pystysaumat kyljessä.
const float SAUMA[14] = float[14](-3.48, -3.22, -2.64, -1.94, -1.86, -1.17, -0.88, 0.05, 0.63, 1.22, 4.78, 5.34, 5.9, -5.98);

void vertex() {
	p = VERTEX;
	no = NORMAL;
	vx = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	vy = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vz = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}

void fragment() {
	float kylki = step(0.6, abs(no.x));
	float paaty = step(0.6, abs(no.z));
	float ax = abs(p.x);
	float kohina = texture(noise_tex, vec2(p.z * 0.11 + p.x * 0.17, p.y * 0.16)).r;
	float hieno = texture(noise_tex, vec2(p.z * 0.9 + p.x * 0.7, p.y * 0.55)).r;
	vec3 vari = puna;
	float karheus = 0.34;
	float himmea = 0.0;  // 1 = ei maalipintaa (aukko, tiiviste)
	vec3 kallistus = vec3(0.0);
	float lasi = 0.0;

	if (osa == 0) {
		// Kerma raita kyljissä ja V päädyissä: kaaret laskevat reunoilta keskelle.
		float u = clamp(1.0 - ax / 1.0, 0.0, 1.0);
		float yla = 2.50 + 0.46 * (1.0 - u * u);
		float ala = 1.96 + 0.76 * (1.0 - pow(u, 2.1));
		float vee = smoothstep(-0.6, 0.6, (p.y - ala) / max(fwidth(p.y - ala), 0.0005)) * smoothstep(-0.6, 0.6, (yla - p.y) / max(fwidth(yla - p.y), 0.0005));
		float raita = max(kylki * vali(p.y, 2.72, 2.96), paaty * vee);
		vari = mix(vari, kerma, raita);

		float sauma = 0.0;
		float tumma = 0.0;
		if (kylki > 0.5) {
			for (int i = 0; i < 14; i++) {
				sauma = max(sauma, viiva(p.z - SAUMA[i], 0.008) * vali(p.y, 1.55, 2.97));
			}
			sauma = max(sauma, max(viiva(p.y - 1.55, 0.008), viiva(p.y - 2.97, 0.007)));
			for (int i = 0; i < 5; i++) {
				vec4 s = SALE[i];
				float on = vali(p.z, s.x, s.y) * vali(p.y, s.z, s.w);
				float v = p.y / 0.062;
				float hav = clamp(1.4 - fwidth(v) * 2.0, 0.0, 1.0);  // kaukana säleet sulautuvat keskiarvoon
				float f = fract(v);
				tumma = max(tumma, on * mix(0.32, smoothstep(0.62, 0.8, f) * (1.0 - smoothstep(0.94, 1.0, f)) * 0.85, hav));
				kallistus.y -= on * hav * (1.0 - smoothstep(0.6, 0.7, f)) * 0.55;
			}
			// Jäähdyttimen pystysäleikkö keulassa ja lyhyen pään säleikkö.
			float jaah = vali(p.z, -5.86, -4.34) * vali(p.y, 1.62, 2.62);
			float lyh = vali(p.z, 5.40, 5.84) * vali(p.y, 1.76, 2.42);
			float w = p.z / 0.085;
			float hav2 = clamp(1.4 - fwidth(w) * 2.0, 0.0, 1.0);
			float g = abs(fract(w) - 0.5);
			tumma = max(tumma, max(jaah, lyh) * mix(0.42, smoothstep(0.26, 0.34, g) * 0.9, hav2));
			kallistus.z += max(jaah, lyh) * hav2 * (fract(w) - 0.5) * 1.1 * (1.0 - smoothstep(0.26, 0.34, g));
			sauma = max(sauma, viiva(ruutu(vec2(p.z + 5.10, p.y - 2.12), vec2(0.82, 0.55), 0.02), 0.009));
		}
		if (paaty > 0.5) {
			// Pariovet: vasen puoli uritettu.
			sauma = max(sauma, viiva(ruutu(vec2(p.x, p.y - 2.12), vec2(0.60, 0.62), 0.02), 0.009));
			sauma = max(sauma, viiva(p.x, 0.008) * vali(p.y, 1.5, 2.74));
			float sx = p.x * sign(no.z);
			float ura = vali(sx, 0.10, 0.52) * vali(p.y, 1.62, 2.50);
			float w = p.x / 0.07;
			float hav = clamp(1.4 - fwidth(w) * 2.0, 0.0, 1.0);
			tumma = max(tumma, ura * hav * smoothstep(0.38, 0.46, abs(fract(w) - 0.5)) * 0.6);
			sauma = max(sauma, viiva(ruutu(vec2(sx - 0.31, p.y - 2.06), vec2(0.21, 0.44), 0.01), 0.006));
		}
		// Kumitiivisteet konepellin osien välissä kiertävät koko pellin.
		float kumi = max(viiva(p.z + 4.16, 0.028), viiva(p.z + 0.43, 0.028)) * (1.0 - paaty);
		vari = mix(vari, vari * 0.35, sauma * 0.75);
		vari = mix(vari, vec3(0.018, 0.017, 0.017), max(tumma, kumi));
		himmea = max(tumma, kumi);
		// Noki pakoputken ympärillä ja pöly katolla.
		float noki = (1.0 - kylki) * (1.0 - paaty) * (0.25 + 0.6 * exp(-abs(p.z - 0.6) * 0.8)) * (0.5 + 0.7 * kohina);
		vari = mix(vari, vec3(0.07, 0.055, 0.05), clamp(noki, 0.0, 0.75));
		karheus += noki * 0.4;
	} else {
		// Ohjaamo: yläosa kerma, päätyseinissä raja ylempänä oven päällä.
		float raja = mix(2.78, 3.2, paaty);
		vari = mix(vari, kerma, smoothstep(-0.6, 0.6, (p.y - raja) / max(fwidth(p.y), 0.0005)));
		float d = 10.0;
		if (kylki > 0.5) {
			d = ruutu(vec2(p.z - 2.05, p.y - 3.62), vec2(0.23, 0.36), 0.07);
			d = min(d, ruutu(vec2(p.z - 3.10, p.y - 3.62), vec2(0.66, 0.36), 0.07));
			d = min(d, ruutu(vec2(p.z - 4.17, p.y - 3.62), vec2(0.24, 0.36), 0.07));
		} else if (paaty > 0.5) {
			d = ruutu(vec2(ax - 0.90, p.y - 3.66), vec2(0.42, 0.29), 0.09);
			d = min(d, ruutu(vec2(ax - 1.27, p.y - 2.84), vec2(0.15, 0.27), 0.07));  // oven ikkuna kävelytason puolella
		}
		float jako = kylki * viiva(p.z - 3.10, 0.014) * vali(p.y, 3.27, 3.97);
		lasi = sisalla(d) * (1.0 - jako);
		float kehys = sisalla(d - 0.035);  // myös lasin alla: muuten maali kuultaa lasin reunasta
		vari = mix(vari, vec3(0.05, 0.05, 0.05), kehys);
		himmea = kehys;
		// Luukut kyljen alaosassa ja ovi päädyssä.
		float s = kylki * max(viiva(ruutu(vec2(p.z - 3.18, p.y - 1.86), vec2(0.40, 0.36), 0.02), 0.007), viiva(ruutu(vec2(p.z - 4.18, p.y - 1.68), vec2(0.22, 0.18), 0.02), 0.007));
		s = max(s, paaty * viiva(ruutu(vec2(ax - 1.27, p.y - 2.32), vec2(0.21, 0.86), 0.03), 0.008));
		vari = mix(vari, vari * 0.4, s * 0.8 * (1.0 - lasi));
		// Katolla nokea.
		float katto = smoothstep(4.08, 4.25, p.y);
		vari = mix(vari, vari * vec3(0.55, 0.53, 0.5), katto * (0.5 + 0.5 * kohina));
	}

	// Kulunut maali: haalistumat, valumat ja lika alareunassa.
	vari *= 0.9 + 0.2 * kohina;
	float lika = smoothstep(2.1, 1.42, p.y) * (0.25 + 0.75 * hieno) * 0.45;
	vari = mix(vari, vec3(0.13, 0.10, 0.08), lika * (1.0 - himmea));
	karheus = mix(karheus + 0.25 * lika + 0.1 * hieno, 0.9, himmea);

	// Lasi: tumma ohjaamo, jonka läpi vastapuolen ikkunat näkyvät vaaleina.
	vec3 suunta = normalize(vec3(dot(VIEW, normalize(vx)), dot(VIEW, normalize(vy)), dot(VIEW, normalize(vz))));
	vec3 sisa = vec3(0.045, 0.05, 0.05);
	if (osa == 1) {
		if (kylki > 0.5) {
			vec2 q = p.zy - suunta.zy / max(abs(suunta.x), 0.15) * 2.8;
			float t = min(ruutu(q - vec2(3.10, 3.62), vec2(0.66, 0.36), 0.07), min(ruutu(q - vec2(2.05, 3.62), vec2(0.23, 0.36), 0.07), ruutu(q - vec2(4.17, 3.62), vec2(0.24, 0.36), 0.07)));
			sisa = mix(sisa, vec3(0.42, 0.50, 0.54), step(t, 0.0) * 0.8);
		} else {
			vec2 q = p.xy - suunta.xy / max(abs(suunta.z), 0.15) * 2.7;
			float t = ruutu(vec2(abs(q.x) - 0.90, q.y - 3.66), vec2(0.42, 0.29), 0.09);
			sisa = mix(sisa, vec3(0.42, 0.50, 0.54), step(t, 0.0) * 0.8);
		}
	}
	ALBEDO = mix(vari, sisa, lasi);
	ROUGHNESS = mix(clamp(karheus, 0.0, 1.0), 0.05, lasi);
	SPECULAR = mix(mix(0.5, 0.2, himmea), 0.7, lasi);
	NORMAL = normalize(NORMAL + (kallistus.x * normalize(vx) + kallistus.y * normalize(vy) + kallistus.z * normalize(vz)) * (1.0 - lasi));
}
