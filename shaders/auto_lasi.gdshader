shader_type spatial;
// Auton ikkunalasi (scripts/auto_osat.gd lasi): kohtisuoraan katsottuna sisusta näkyy, viistosta lasi heijastaa taivasta.
// Lasi on kaksi pintaa (ulko- ja sisäpinta): sisäpinta on ohut, jotta tummuus ei kertaannu.
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec3 savy : source_color = vec3(0.09, 0.12, 0.12);
uniform float peitto = 0.36;

void fragment() {
	float nv = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float f = pow(1.0 - nv, 3.0);
	ALBEDO = savy;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ROUGHNESS = 0.03;
	ALPHA = FRONT_FACING ? mix(peitto, 0.93, f) : 0.1;
}
