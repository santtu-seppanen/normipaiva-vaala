shader_type spatial;
render_mode cull_disabled;
// Vaalan talojen seinät yhdistettynä meshinä: väri verteksiväristä, materiaali verteksivärin alfasta.
// 1.0 vaakapaneeli (omakotitalot), 0.75 pystylaudoitus peiterimoin (vajat), 0.5 tiili, 0.25 rappaus,
// 0.0 betonielementit saumoineen. Koordinaatit maailmasta seinän suunnan mukaan: kuvio ei veny.

// Kuvahakuja 2: likaisuus kohinasta ja pinnan yksityiskohdat valokuvista (pinnat.gdshaderinc).

#include "res://shaders/pinnat.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying flat vec3 wnrm;
varying flat vec2 zone;  // UV: x = seinän alareunan korkeus, y = kerroskorkeus (0 = ei vyöhykkeitä)  // tahkon normaali vakiona: suunta ei saa vaihdella pikseleittäin (isot koordinaatit)

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	zone = UV;
}

void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));  // verteksivärit sRGB:nä, kuten OpenGL ne ottaa
	float kind = COLOR.a;
	vec2 t = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-4, 0.0));
	float u = dot(wpos.xz, t);
	float v = wpos.y;
	vec2 fuv = fwidth(vec2(u, v));
	float fw = max(fuv.x, fuv.y);
	vec3 col = base;
	float rough = 0.85;
	float kalt_u = 0.0;  // pinnan kallistus seinän suunnassa ja pystyyn: laudan reunat ja saumat ottavat valon
	float kalt_v = 0.0;
	vec2 lika_uv = vec2(u, v) * 0.05;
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
		float tone = pinta_haja(vec2(lauta + rima * 0.5, 3.0)) * 0.2 - 0.1;
		float detail = 1.0 - smoothstep(0.3, 0.9, w);
		vec4 puu = texture(pinta_tex, vec2(u * 1.1 + pinta_haja(vec2(lauta, 1.0)), v * 0.5 + pinta_haja(vec2(lauta + rima * 0.5, 2.0))));
		col = base * (1.0 + tone * detail) * pinta_kerroin(puu.r, 0.5) * mix(1.0, mix(0.90, 1.12, rima), 1.0 - smoothstep(0.3, 0.9, w));
		col *= 1.0 - 0.62 * max(pinta_rako(q - 0.25, 0.06, w), pinta_rako(q - 0.955, 0.045, w));
		kalt_u = (smoothstep(0.21, 0.25, f) * rima - (1.0 - smoothstep(0.0, 0.04, f))) * (1.0 - smoothstep(0.08, 0.25, w)) * 0.9;
		rough = 0.92;
	} else if (kind > 0.37) {
		// Tiili: limitetyt rivit, laastisaumat, tiilikohtainen sävy ja karhea pinta.
		vec2 q = vec2(u / 0.26, v / 0.075);
		vec2 w = fuv / vec2(0.26, 0.075);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		float joint = clamp(pinta_rako(q.x, 0.05, w.x) + pinta_rako(q.y, 0.15, w.y), 0.0, 1.0);
		float detail = 1.0 - smoothstep(0.25, 0.8, max(w.x, w.y));
		float tone = (pinta_haja(floor(q)) * 0.34 - 0.15) * detail;
		vec3 mortar = kind < 0.46 ? vec3(0.13, 0.125, 0.12) : vec3(0.72, 0.7, 0.66);  // 0,42 = tumma sauma (terveyskeskus)
		if (!OUTPUT_IS_SRGB) {
			mortar = pow(mortar, vec3(1.6));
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
	float grime = texture(noise_tex, lika_uv).r;
	// Julkisivun jäsennys (rakennukset, joilla kerroskorkeus): tumma sokkeli, kerrosvälien vaaleat listat ja
	// 5-6 m:n osiin vaihteleva sävy, jotta laajat seinät eivät ole yhtä tasaista pintaa.
	if (zone.y > 0.5) {
		float lh = v - zone.x;
		float socle = 1.0 - smoothstep(0.62, 0.68, lh);
		float fl = fract(lh / zone.y);
		float band = lh > zone.y * 0.9 ? 1.0 - smoothstep(0.04, 0.055, fl) : 0.0;
		float bay = pinta_haja(vec2(floor(u / 5.6), 7.0)) * 0.1 - 0.05;
		float detail = 1.0 - smoothstep(0.08, 0.3, fw);
		col *= 1.0 + bay;
		col = mix(col, vec3(0.86, 0.85, 0.8), band * 0.55 * detail);
		col = mix(col, vec3(0.3, 0.29, 0.28), socle * 0.85);
	}
	// Likaa ja sävyvaihtelua koko seinälle.
	float lika = mix(0.90, 1.03, smoothstep(0.25, 0.7, grime));
	col *= OUTPUT_IS_SRGB ? pow(lika, 0.6) * 0.99 : lika;
	ALBEDO = col;
	ROUGHNESS = rough;
	if (kalt_u != 0.0 || kalt_v != 0.0) {
		vec3 k = (VIEW_MATRIX * vec4(t.x * kalt_u, kalt_v, t.y * kalt_u, 0.0)).xyz;
		NORMAL = normalize(NORMAL + k);
	}
}
