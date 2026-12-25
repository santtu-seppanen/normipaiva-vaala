shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;
// Kaukaisen piipun savu: syvyys kuten kaukana.gdshader. Kirkkaus seuraa päivää (valo, kajaani.gd _mill_utu).
#include "res://shaders/kaukosyvyys.gdshaderinc"
uniform float valo = 1.0;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	POSITION.z = POSITION.w * kaukosyvyys(length(v.xyz), length(MODELVIEW_MATRIX[3].xyz));
}

void fragment() {
	float reuna = clamp(dot(NORMAL, VIEW), 0.0, 1.0);  // pallon reuna haihtuu: ei kovaa ääriviivaa
	ALBEDO = COLOR.rgb * valo;
	ALPHA = COLOR.a * reuna * reuna;
}
