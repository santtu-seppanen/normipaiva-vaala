shader_type spatial;
render_mode cull_disabled;
// Maasto yhtenä meshinä (Vaala, Kajaani, retket): maankäytön värit verteksiväreinä (COLOR = väri a, CUSTOM0.rgb = väri b,
// CUSTOM0.a = sorapintaisuus) ja pinnan yksityiskohdat valokuvista (maa.gdshaderinc). Soran ja nurmen raja on rosoinen: se kulkee
// kivien ja mättäiden mukaan eikä näy maaston ruutuina. Kuvahakuja 6 pikseliä kohti (ennen 10 kohinahakua).

#include "res://shaders/maa.gdshaderinc"

uniform float scale = 0.04;
uniform float roughness_v = 0.95;
uniform float bump = 0.7;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;
varying vec3 col_a;
varying vec4 col_b;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	col_a = COLOR.rgb;  // lineaarisina
	col_b = CUSTOM0;
}

// Kuopan kaltevuus enintään noin 20 astetta OpenGL:llä (selain), jossa auringosta poispäin kääntyvä pinta on lähes musta:
// muuten nurmella on matalassa auringossa mustia laikkuja. Työpöydällä arvo on ennallaan.
vec2 loivaksi(vec2 g) {
	return OUTPUT_IS_SRGB ? g / sqrt(1.0 + dot(g, g) / 0.1225) : g;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * scale * 0.15).r;
	float m = texture(noise_tex, p * scale).r;
	vec3 nurmi = maa_nurmi_kerroin(p);
	vec3 sora = maa_sora_kerroin(p);
	// Raja: soran osuus muuttuu ruudun matkalla 0:sta 1:een, ja kohina ja kivet siirtävät rajaa.
	float raja = col_b.a + (m - 0.5) * 0.7 + (sora.g - nurmi.g) * 0.16;
	float s = smoothstep(0.38, 0.62, raja) * step(0.004, col_b.a);
	vec3 k = mix(nurmi, sora, s);
	float t = clamp(n * 0.55 + m * 0.45 + (k.g - 1.0) * 0.12, 0.0, 1.0);
	ALBEDO = maa_ulos(mix(col_a, col_b.rgb, smoothstep(0.2, 0.8, t)) * k);
	ROUGHNESS = roughness_v;
	SPECULAR = 0.25;
	vec2 g = loivaksi(maa_kaltevuus(p, s) * bump * 1.1);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnorm + vec3(g.x, 0.0, g.y)), 0.0)).xyz);
}
