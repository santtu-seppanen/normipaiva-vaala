shader_type spatial;
render_mode cull_disabled;
// Vaalan talojen katot yhdistettynä meshinä: väri verteksiväristä, tyyppi alfasta.
// 1.0 saumapelti (saumat lappeen suuntaan), 0.5 betonitiili (aaltoilevat rivit), 0.0 huopa tasakatolle.

#include "res://shaders/pinnat.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying flat vec3 wnrm;  // tahkon normaali vakiona: suunta ei saa vaihdella pikseleittäin (isot koordinaatit)

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));  // verteksivärit sRGB:nä, kuten OpenGL ne ottaa
	float kind = COLOR.a;
	vec2 slope = wnrm.xz;
	float sl = length(slope);
	vec2 down = sl > 0.05 ? slope / sl : vec2(1.0, 0.0);
	vec2 across = vec2(-down.y, down.x);
	float u = dot(wpos.xz, across);
	float w = dot(wpos.xz, down) + wpos.y * 0.0;
	// Laaja likaisuus: valumat lappeen suuntaan. Kuvahakuja 2 (kohina ja pinnan kuva).
	float g = texture(noise_tex, vec2(u * 0.22, w * 0.05)).r;
	vec3 col = base;
	float metal = 0.0;
	float rough = 0.9;
	float kalt_u = 0.0;  // kallistus poikki ja alas lapetta pitkin: saumat, aallot ja rivien reunat ottavat valon
	float kalt_w = 0.0;
	vec2 fuw = fwidth(vec2(u, w));
	if (kind > 0.75) {
		// Saumapelti: 0,5 m välein korotettu pystysauma, peltikohtainen sävy ja haalistunut maali.
		float q = u / 0.5;
		float pw = fuw.x / 0.5;
		float f = fract(q);
		float detail = 1.0 - smoothstep(0.25, 0.8, pw);
		float tone = (pinta_haja(vec2(floor(q), floor(w / 2.4 + pinta_haja(vec2(floor(q), 4.0))))) - 0.5) * 0.10 * detail;
		float k = texture(pinta_tex, vec2(u, w) * 0.35).a;
		col = base * (0.96 + tone) * pinta_kerroin(k, 0.35) * (1.0 - 0.5 * pinta_rako(q - 0.055, 0.03, pw));
		kalt_u = (smoothstep(0.025, 0.05, f) * (1.0 - step(0.055, f)) - (1.0 - smoothstep(0.0, 0.025, f))) * (1.0 - smoothstep(0.03, 0.12, pw)) * 0.9;
		metal = 0.2;
		rough = mix(0.45, 0.68, smoothstep(0.3, 0.7, g));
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
	float lika = mix(0.88, 1.04, smoothstep(0.25, 0.7, g));
	col *= OUTPUT_IS_SRGB ? pow(lika, 0.6) * 0.99 : lika;
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	if (kalt_u != 0.0 || kalt_w != 0.0) {
		vec3 k = (VIEW_MATRIX * vec4(across.x * kalt_u + down.x * kalt_w, 0.0, across.y * kalt_u + down.y * kalt_w, 0.0)).xyz;
		NORMAL = normalize(NORMAL + k);
	}
}
