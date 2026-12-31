shader_type spatial;
render_mode cull_disabled;
// Vaalan talojen katot yhdistettynä meshinä: väri verteksiväristä, tyyppi alfasta.
// 1.0 saumapelti (saumat lappeen suuntaan), 0.5 betonitiili (aaltoilevat rivit), 0.0 huopa tasakatolle.

#include "res://shaders/talo.gdshaderinc"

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
	vec3 col;
	float metal;
	float rough;
	float kalt_u;
	float kalt_w;
	kattopinta(kind, base, u, w, fwidth(vec2(u, w)), g, col, rough, metal, kalt_u, kalt_w);
	col *= likakerroin(g, 0.88, 1.04);
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	if (kalt_u != 0.0 || kalt_w != 0.0) {
		vec3 k = (VIEW_MATRIX * vec4(across.x * kalt_u + down.x * kalt_w, 0.0, across.y * kalt_u + down.y * kalt_w, 0.0)).xyz;
		NORMAL = normalize(NORMAL + k);
	}
}
