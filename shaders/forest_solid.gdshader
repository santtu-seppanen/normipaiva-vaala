shader_type spatial;
// Metsän lähipuun runko (forest.gd, foliage.gd runko): kaarna valokuvasta. Männyllä alaosa on harmaanruskeaa kilpikaarnaa ja yläosa
// oranssia (ala, yla, raja), koivulla tyvi on tumma ja rosoinen (tyvi: korkeus viitepuussa ja kirkkaus).

#include "res://shaders/forest_tree.gdshaderinc"

uniform sampler2D kaarna : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 ala = vec3(1.0);
uniform vec3 yla = vec3(1.0);
uniform vec2 raja = vec2(0.4, 0.6);
uniform vec2 tyvi = vec2(0.5, 0.6);

varying float korkeus;

void vertex() {
	korkeus = VERTEX.y;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float tn;
	place_tree(v, n, INSTANCE_ID, INSTANCE_CUSTOM.xy, MODEL_MATRIX, tn);
	VERTEX = v;
	NORMAL = n;
	tint = tn;
	UV.y += tn * 3.0;  // eri puilla eri kohta kaarnasta
	wpos = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	float d = length(VERTEX);
	// Aivan kameran edessä oleva runko häivytetään, ettei se peitä koko kuvaa.
	if (d < 1.1 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > (d - 0.45) / 0.65) {
		discard;
	}
	float nz = texture(noise_tex, vec2(UV.x * 0.7 + tint, korkeus * 0.35)).r;
	vec3 t = lineaariseksi(texture(kaarna, UV).rgb);
	vec3 c = t * mix(ala, yla, smoothstep(raja.x, raja.y, korkeus / ref_h + (nz - 0.5) * 0.2));
	float ty = 1.0 - smoothstep(0.15, 1.0, korkeus / tyvi.x + (nz - 0.5) * 1.3);
	c *= mix(1.0, tyvi.y, ty) * (0.85 + nz * 0.3) * (1.0 + tint * 0.25);
	ALBEDO = ulos(c);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
