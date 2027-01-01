shader_type spatial;
render_mode cull_disabled;
// Järvet, lammet ja oja (vesi.gdshaderinc).

#include "res://shaders/vesi.gdshaderinc"

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 kohti = CAMERA_POSITION_WORLD - wpos;
	float d = length(kohti);
	vec3 vari;
	vec2 kiilto;
	vec3 nw = vesi_pinta(wpos.xz, kohti / d, d, vari, kiilto);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = vari;
	ROUGHNESS = kiilto.x;
	SPECULAR = kiilto.y;
}
