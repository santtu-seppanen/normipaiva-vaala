shader_type spatial;
render_mode cull_disabled;
// Sama pinta kuin water.gdshader, mutta suorakaiteen kohdalla on aukko: uintikilpailun lähivesi (uinti_vesi.gdshader)
// täyttää sen. Käytössä vain pelin ajan (uinti_game.gd), muuten vaala.gd:n vesi on water.gdshader.

uniform vec3 deep : source_color = vec3(0.06, 0.16, 0.24);
uniform vec3 shallow : source_color = vec3(0.3, 0.46, 0.55);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform mat4 kehys;  // maailmasta aukon kehykseen
uniform vec4 aukko;  // keskikohta xz ja puolikkaat

varying vec3 wpos;
varying vec2 lp;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = (kehys * vec4(wpos, 1.0)).xz;
}

float waves(vec2 p) {
	return texture(noise_tex, p * 0.06 + vec2(TIME * 0.012, TIME * 0.007)).r
		+ texture(noise_tex, p * 0.11 - vec2(TIME * 0.009, -TIME * 0.013)).r;
}

void fragment() {
	vec2 q = abs(lp - aukko.xy) - aukko.zw;
	if (max(q.x, q.y) < 0.0) {
		discard;
	}
	vec2 p = wpos.xz;
	float e = 0.15;
	float a = waves(p);
	float bx = waves(p + vec2(e, 0.0)) - a;
	float bz = waves(p + vec2(0.0, e)) - a;
	vec3 nw = normalize(vec3(-bx * 5.0, 1.0, -bz * 5.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep, shallow, fres);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
}
