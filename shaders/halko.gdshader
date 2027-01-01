shader_type spatial;
// Halko (halkopino.gd): tuohi ja kaarna valokuvasta (assets/puut), halkaistu puu syineen (pinnat.png, r). COLOR.rgb = sävy (sRGB),
// COLOR.a = pinta: 1 päädyt ja pinon sisus (pelkkä sävy), 0,67 halkaistu puu, 0,33 männyn kaarna, 0 tuohi. UV metreinä: x puun
// ympäri, y pituuteen. Yksi materiaali: pino on yksi piirtokutsu.

#include "res://shaders/pinnat.gdshaderinc"

uniform sampler2D tuohi : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaarna : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying flat float laji;

// sRGB-sävy piirron väriavaruuteen (kuten talo_runko.gdshaderinc).
vec3 savy(vec3 c) {
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

void vertex() {
	laji = COLOR.a;
}

void fragment() {
	vec3 c = savy(COLOR.rgb);
	ROUGHNESS = 0.85;
	if (laji < 0.16) {
		c *= texture(tuohi, UV / 0.34).rgb;
		ROUGHNESS = 0.7;
	} else if (laji < 0.5) {
		c *= texture(kaarna, UV / 0.5).rgb;
		ROUGHNESS = 0.95;
	} else if (laji < 0.84) {
		c *= pinta_kerroin(texture(pinta_tex, UV / 0.3).r, 0.55);
	}
	ALBEDO = c;
	SPECULAR = 0.25;
}
