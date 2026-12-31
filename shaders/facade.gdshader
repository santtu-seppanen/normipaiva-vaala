shader_type spatial;
render_mode cull_disabled;
// Vaalan talojen seinät yhdistettynä meshinä: väri verteksiväristä, materiaali verteksivärin alfasta.
// 1.0 vaakapaneeli (omakotitalot), 0.75 pystylaudoitus peiterimoin (vajat), 0.5 tiili, 0.25 rappaus,
// 0.0 betonielementit saumoineen. Koordinaatit maailmasta seinän suunnan mukaan: kuvio ei veny.

// Kuvahakuja 2: likaisuus kohinasta ja pinnan yksityiskohdat valokuvista (talo.gdshaderinc).

#include "res://shaders/talo.gdshaderinc"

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
	vec3 col;
	float rough;
	float kalt_u;
	float kalt_v;
	vec2 lika_uv;
	seinapinta(kind, base, u, v, fuv, col, rough, kalt_u, kalt_v, lika_uv);
	float grime = texture(noise_tex, lika_uv).r;
	// Julkisivun jäsennys (rakennukset, joilla kerroskorkeus): tumma sokkeli, kerrosvälien vaaleat listat ja
	// 5-6 m:n osiin vaihteleva sävy, jotta laajat seinät eivät ole yhtä tasaista pintaa.
	if (zone.y > 0.5) {
		float lh = v - zone.x;
		float socle = 1.0 - smoothstep(0.62, 0.68, lh);
		float fl = fract(lh / zone.y);
		float band = kind > 0.12 && lh > zone.y * 0.9 ? 1.0 - smoothstep(0.04, 0.055, fl) : 0.0;
		float bay = pinta_haja(vec2(floor(u / 5.6), 7.0)) * 0.1 - 0.05;
		float detail = 1.0 - smoothstep(0.08, 0.3, fw);
		col *= 1.0 + bay;
		col = mix(col, vec3(0.86, 0.85, 0.8), band * 0.55 * detail);
		col = mix(col, vec3(0.3, 0.29, 0.28), socle * 0.85);
	}
	// Likaa ja sävyvaihtelua koko seinälle.
	col *= likakerroin(grime, 0.90, 1.03);
	ALBEDO = col;
	ROUGHNESS = rough;
	if (kalt_u != 0.0 || kalt_v != 0.0) {
		vec3 k = (VIEW_MATRIX * vec4(t.x * kalt_u, kalt_v, t.y * kalt_u, 0.0)).xyz;
		NORMAL = normalize(NORMAL + k);
	}
}
