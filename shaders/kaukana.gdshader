shader_type spatial;
render_mode cull_disabled, fog_disabled, shadows_disabled;
// Horisontin kohde kameran kaukorajan ja usvan takana (Kajaanin paperitehdas, kajaani.gd _build_mill): piirretään aina kaiken
// muun taakse mutta taivaan eteen. Syvyys puristetaan aivan kaukorajan viereen (kaukosyvyys.gdshaderinc), joten kohde ei
// leikkaudu pois eikä tule lähempien talojen eteen; osien järjestys säilyy. Utu ja sen väri tulevat ympäristöstä (_mill_utu).
#include "res://shaders/kaukosyvyys.gdshaderinc"
uniform vec3 utu_vari : source_color = vec3(0.74, 0.8, 0.88);
uniform float utu = 0.25;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	POSITION.z = POSITION.w * kaukosyvyys(length(v.xyz), length(MODELVIEW_MATRIX[3].xyz));
}

vec3 lineaariseksi(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 srgbksi(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

void fragment() {
	// Pisteväri on sRGB; alfa < 1 lisää utua (metsänreunan alareuna häipyy usvaan, alfa 0 = pelkkä usva).
	float u = 1.0 - (1.0 - utu) * COLOR.a;
	// Usva sekoitetaan lineaarisena. OpenGL (selain) antaa utu_vari-arvon sRGB:nä ja ottaa tuloksen sRGB:nä.
	vec3 c = lineaariseksi(COLOR.rgb) * (1.0 - u);
	vec3 e = (OUTPUT_IS_SRGB ? lineaariseksi(utu_vari) : utu_vari) * u;
	ALBEDO = OUTPUT_IS_SRGB ? srgbksi(c) : c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = OUTPUT_IS_SRGB ? srgbksi(e) : e;
}
