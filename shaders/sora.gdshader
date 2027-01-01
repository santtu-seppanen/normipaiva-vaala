shader_type spatial;
render_mode cull_disabled;
// Hiekka- ja sorapinnat maaston päällä (mökin hiekkapiha, pihatie): valokuvasora (maa.gdshaderinc), rosoinen reuna ja männyn karikkeen
// laikut. COLOR.g = 0: COLOR.r = etäisyys pinnan reunasta metreinä. COLOR.g välillä 0..1: tienauha (vaala.gd _soranauha): r = paikka
// poikkisuunnassa, g = puolileveys / 8 m, b = matka tien päästä / 8 m. Verkko ilman pistevärejä (valkoinen): ei rosoista reunaa.

#include "res://shaders/maa.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.56, 0.51, 0.41);
uniform vec3 color_b : source_color = vec3(0.67, 0.62, 0.51);
uniform vec3 karike_vari : source_color = vec3(0.42, 0.35, 0.25);
uniform float karike = 0.0;  // neulaskarikkeen määrä: 0 = puhdas sora, 1 = karike vie noin puolet pinnasta
uniform float bump = 0.7;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Kuten ground_blend.gdshader: OpenGL:llä (selain) auringosta poispäin kääntyvä pinta on lähes musta.
vec2 loivaksi(vec2 g) {
	return OUTPUT_IS_SRGB ? g / sqrt(1.0 + dot(g, g) / 0.1225) : g;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * 0.011).r;
	float m = texture(noise_tex, p * 0.13).r;
	vec3 sora = maa_sora_kerroin(p);
	float reuna = COLOR.r;
	if (COLOR.g > 0.002 && COLOR.g < 0.998) {
		reuna = min(COLOR.g * 8.0 * (1.0 - abs(COLOR.r * 2.0 - 1.0)), COLOR.b * 8.0);
	}
	if (reuna + (m - 0.5) * 1.1 + (sora.g - 1.0) * 0.12 < 0.24) {
		discard;
	}
	vec3 c = mix(maa_lineaariseksi(color_a), maa_lineaariseksi(color_b), smoothstep(0.3, 0.7, n * 0.6 + m * 0.4)) * sora;
	float l = 0.0;
	if (karike > 0.0) {  // karike kertyy laikuiksi ja reunoille; keskellä kulku pitää soran puhtaana
		vec3 nurmi = maa_nurmi_kerroin(p);
		l = karike * smoothstep(0.50, 0.66, n * 0.45 + m * 0.55 + (nurmi.g - 1.0) * 0.10 + (1.0 - min(reuna, 1.0)) * 0.22);
		c = mix(c, maa_lineaariseksi(karike_vari) * nurmi, l * 0.8);
	}
	if (OUTPUT_IS_SRGB) {
		c *= vec3(0.80, 0.76, 0.68);  // selaimen valo on kirkkaampi ja viileämpi: ilman tätä hiekka on siellä valkoista
	}
	ALBEDO = maa_ulos(c);
	ROUGHNESS = 0.96;
	SPECULAR = 0.2;
	vec2 g = loivaksi(maa_kaltevuus(p, 1.0 - l) * bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnorm + vec3(g.x, 0.0, g.y)), 0.0)).xyz);
}
