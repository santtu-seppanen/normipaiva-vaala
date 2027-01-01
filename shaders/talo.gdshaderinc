// Talojen seinä- ja kattopinnat funktioina: facade.gdshader (Vaalan ja Kajaanin seinät), roof.gdshader (katot) ja talo.gdshader
// (yhdistetyt talot, ikkunat ja räystäät) piirtävät saman pinnan samalla tavalla.

#include "res://shaders/pinnat.gdshaderinc"

// kind: 1.0 vaakapaneeli, 0.75 pystylaudoitus peiterimoin, 0.5 tiili (0.42 tumma sauma), 0.25 rappaus, 0.0 betonielementit.
// u, v = metrejä seinän suunnassa ja korkeus, fuv = niiden fwidth. kalt_u, kalt_v = pinnan kallistus: laudan reunat ja saumat ottavat valon.
void seinapinta(float kind, vec3 base, float u, float v, vec2 fuv, out vec3 col, out float rough, out float kalt_u, out float kalt_v, out vec2 lika_uv) {
	kalt_u = 0.0;
	kalt_v = 0.0;
	lika_uv = vec2(u, v) * 0.05;
	if (kind > 0.87) {
		// Vaakapaneeli: 15 cm laudat, limityksen kapea varjo ja valoa ottava alareuna. Kaukana varjo sulaa sävyyn (ei moiréa).
		float q = v / 0.15;
		float w = fuv.y / 0.15;
		float rivi = floor(q);
		float f = fract(q);
		float jatko = floor(u / 4.3 + pinta_haja(vec2(rivi, 5.0)));  // laudan jatkokohta
		float tone = pinta_haja(vec2(rivi, jatko)) * 0.12 - 0.06;
		float detail = 1.0 - smoothstep(0.3, 0.9, w);
		float syy = texture(pinta_tex, vec2(v * 1.4 + pinta_haja(vec2(rivi, jatko + 9.0)), u * 0.6)).a;
		col = base * (1.0 + tone * detail) * pinta_kerroin(syy, 0.35) * mix(1.0, 0.42, pinta_rako(q, 0.075, w));
		kalt_v = -(1.0 - smoothstep(0.08, 0.2, f)) * smoothstep(0.06, 0.09, f) * (1.0 - smoothstep(0.1, 0.3, w)) * 0.5;
		rough = 0.7;
	} else if (kind > 0.62) {
		// Pystylaudoitus: leveät laudat ja kapeat peiterimat, joiden reunat ottavat valon ja jättävät varjon.
		float q = u / 0.22;
		float w = fuv.x / 0.22;
		float lauta = floor(q);
		float f = fract(q);
		float rima = step(f, 0.25);
		float tone = pinta_haja(vec2(lauta + rima * 0.5, 3.0)) * 0.14 - 0.07;
		float detail = 1.0 - smoothstep(0.3, 0.9, w);
		vec4 puu = texture(pinta_tex, vec2(u * 1.1 + pinta_haja(vec2(lauta, 1.0)), v * 0.5 + pinta_haja(vec2(lauta + rima * 0.5, 2.0))));
		col = base * (1.0 + tone * detail) * pinta_kerroin(puu.r, 0.34) * mix(1.0, mix(0.90, 1.12, rima), 1.0 - smoothstep(0.3, 0.9, w));
		col *= 1.0 - 0.62 * max(pinta_rako(q - 0.25, 0.06, w), pinta_rako(q - 0.955, 0.045, w));
		kalt_u = (smoothstep(0.21, 0.25, f) * rima - (1.0 - smoothstep(0.0, 0.04, f))) * (1.0 - smoothstep(0.08, 0.25, w)) * 0.9;
		rough = 0.92;
	} else if (kind > 0.37) {
		// Tiili: limitetyt rivit, laastisaumat, tiilikohtainen sävy ja karhea pinta.
		vec2 q = vec2(u / 0.26, v / 0.075);
		vec2 w = fuv / vec2(0.26, 0.075);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		float joint = clamp(pinta_rako(q.x, 0.05, w.x) + pinta_rako(q.y, 0.15, w.y), 0.0, 1.0);
		float detail = 1.0 - smoothstep(0.2, 0.5, max(w.x, w.y));  // 0,5 = rivi kahden pikselin korkuinen: sitä pienempi kuvio väreilee
		bool maalattu = kind > 0.53;  // 0,56 = maalattu tiili (Vaalan kirkko): saumat samaa maalia, tiilet tasavärisiä
		// Kaukaa saumat eivät erotu, mutta tiilien sävyerot näkyvät: neljän rivin laikut, kunnes nekin ovat alle kaksi pikseliä.
		float kauko = (1.0 - detail) * (1.0 - smoothstep(0.2, 0.5, max(w.x, w.y * 0.25)));
		float tone = ((pinta_haja(floor(q)) * 0.34 - 0.15) * detail + (pinta_haja(floor(vec2(q.x, q.y * 0.25))) * 0.24 - 0.1) * kauko) * (maalattu ? 0.25 : 1.0);
		vec3 mortar = kind < 0.46 ? vec3(0.13, 0.125, 0.12) : vec3(0.72, 0.7, 0.66);  // 0,42 = tumma sauma (terveyskeskus)
		if (!OUTPUT_IS_SRGB) {
			mortar = pow(mortar, vec3(1.6));
		}
		if (maalattu) {
			mortar = base * 0.80;
		}
		float rae = texture(pinta_tex, vec2(u, v) * 1.1).g;
		col = mix(base * (1.0 + tone), mortar, mix(0.18, joint, detail)) * pinta_kerroin(rae, 0.9);
		vec2 f = fract(q);
		kalt_v = (smoothstep(0.88, 1.0, f.y) - (1.0 - smoothstep(0.15, 0.27, f.y)) * step(0.15, f.y)) * (1.0 - smoothstep(0.1, 0.3, w.y)) * 0.35;
		rough = 0.92;
	} else if (kind > 0.12) {
		// Rappaus: raekuva ja sateen valumat, jotka kulkevat pystyyn.
		float g = texture(pinta_tex, vec2(u, v) * 0.7).g;
		col = base * pinta_kerroin(g, 0.85);
		lika_uv = vec2(u * 0.16, v * 0.035);
		rough = 0.93;
	} else {
		// Betonielementit: 3,6 x 2,8 m, saumat ja pesubetonin rakeisuus.
		vec2 q = vec2(u / 3.6, (v + 0.3) / 2.8);
		vec2 w = fuv / vec2(3.6, 2.8);
		float seam = clamp(pinta_rako(q.x, 0.008, w.x) + pinta_rako(q.y, 0.010, w.y), 0.0, 1.0);
		float g = texture(pinta_tex, vec2(u, v) * 0.9).g;
		float tone = pinta_haja(floor(q)) * 0.08 - 0.04;
		col = base * (0.96 + tone) * pinta_kerroin(g, 1.3) * (1.0 - 0.62 * seam);
		lika_uv = vec2(u * 0.13, v * 0.04);
		rough = 0.95;
	}
}

// kind: 1.0 saumapelti, 0.5 betonitiili, 0.0 huopa. u = poikki lapetta, w = alas lapetta, g = laaja likaisuus (0..1).
void kattopinta(float kind, vec3 base, float u, float w, vec2 fuw, float g, out vec3 col, out float rough, out float metal, out float kalt_u, out float kalt_w) {
	metal = 0.0;
	kalt_u = 0.0;
	kalt_w = 0.0;
	if (kind > 0.75) {
		// Saumapelti: 0,5 m välein korotettu pystysauma, peltikohtainen sävy ja haalistunut maali.
		float q = u / 0.5;
		float pw = fuw.x / 0.5;
		float f = fract(q);
		float detail = 1.0 - smoothstep(0.25, 0.8, pw);
		float tone = (pinta_haja(vec2(floor(q), floor(w / 2.4 + pinta_haja(vec2(floor(q), 4.0))))) - 0.5) * 0.10 * detail;
		float k = texture(pinta_tex, vec2(u, w) * 0.35).a;
		col = base * (0.96 + tone) * pinta_kerroin(k, 0.35) * (1.0 - 0.5 * pinta_rako(q - 0.055, 0.03, pw));
		kalt_u = (smoothstep(0.025, 0.05, f) * (1.0 - step(0.055, f)) - (1.0 - smoothstep(0.0, 0.025, f))) * (1.0 - smoothstep(0.012, 0.045, pw)) * 0.55;  // vain läheltä: kaukaa kapea kiilto välkkyisi pisteinä
		metal = 0.05;
		rough = mix(0.62, 0.74, g);  // maalattu pelti: tasainen kiilto (sileämpi loisti vastavalossa valkoisina läikkinä)
	} else if (kind > 0.25) {
		// Betonitiili: rivit 0,34 m ja aaltoprofiili 0,3 m, tiilikohtainen sävy ja karhea, hieman sammaloitunut pinta.
		vec2 q = vec2(u / 0.3, w / 0.34);
		vec2 pw = fuw / vec2(0.3, 0.34);
		float lahi = 1.0 - smoothstep(0.12, 0.4, max(pw.x, pw.y));
		float detail = 1.0 - smoothstep(0.3, 0.9, max(pw.x, pw.y));
		float tone = (pinta_haja(floor(q)) - 0.5) * 0.18 * detail;
		float k = texture(pinta_tex, vec2(u, w) * 0.8).g;
		float aalto = q.x * 6.2831;
		col = base * (0.95 + tone) * pinta_kerroin(k, 1.0) * mix(1.0, 0.86 + 0.14 * sin(aalto), lahi);
		col *= 1.0 - 0.6 * pinta_rako(q.y, 0.07, pw.y);
		kalt_u = -cos(aalto) * 0.28 * lahi;
		kalt_w = -0.12 * lahi;
		rough = 0.88;
	} else {
		// Huopakatto: mineraalirouhe kuvasta, saumat metrin välein.
		float k = texture(pinta_tex, vec2(u, w) * 0.8).b;
		col = base * pinta_kerroin(k, 0.8) * (1.0 - 0.3 * pinta_rako(u, 0.015, fuw.x));
		rough = 0.95;
	}
}

// Likaisuuden kerroin kohinasta g: tummin..vaalein.
float likakerroin(float g, float tummin, float vaalein) {
	float x = mix(tummin, vaalein, smoothstep(0.25, 0.7, g));
	return OUTPUT_IS_SRGB ? pow(x, 0.6) * 0.99 : x;
}
