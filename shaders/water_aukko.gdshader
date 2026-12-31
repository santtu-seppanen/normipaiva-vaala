shader_type spatial;
render_mode cull_disabled;
// Sama pinta kuin water.gdshader, mutta suorakaiteen kohdalla on aukko: uintikilpailun lähivesi (uinti_vesi.gdshader)
// täyttää sen. Käytössä vain pelin ajan (uinti_game.gd), muuten vaala.gd:n vesi on water.gdshader.

#include "res://shaders/vesi.gdshaderinc"

uniform mat4 kehys;  // maailmasta aukon kehykseen
uniform vec4 aukko;  // keskikohta xz ja puolikkaat

varying vec3 wpos;
varying vec2 lp;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = (kehys * vec4(wpos, 1.0)).xz;
}

void fragment() {
	vec2 q = abs(lp - aukko.xy) - aukko.zw;
	if (max(q.x, q.y) < 0.0) {
		discard;
	}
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
