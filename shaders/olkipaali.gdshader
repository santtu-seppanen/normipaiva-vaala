shader_type spatial;
// Pyöröpaali (ralli_game.gd _paali_mesh): olkien suunta kyljessä kehää pitkin ja päädyssä kierteenä. Pistevärin rgb = sävy,
// alfa 1 = olkea, 0 = narua tai nauhaa (ei olkikuviota).

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;
varying float paassa;

vec3 lineaarinen(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	opos = VERTEX;
	paassa = smoothstep(0.75, 0.95, NORMAL.y);
}

void fragment() {
	float kulma = atan(opos.x, opos.z);
	float r = length(opos.xz);
	float kierre = r * 9.0 + kulma * 0.55;
	vec2 kylki = vec2(kulma * 0.32, opos.y * 5.5);
	vec2 paaty = vec2(kulma * 0.5, kierre * 0.6);
	float a = mix(texture(noise_tex, kylki).r, texture(noise_tex, paaty).r, paassa);
	float b = mix(texture(noise_tex, kylki * vec2(2.0, 2.6) + 0.31).r, texture(noise_tex, paaty * vec2(2.0, 2.7) + 0.31).r, paassa);
	float korsi = 0.62 * a + 0.38 * b;
	vec3 c = lineaarinen(COLOR.rgb);
	vec3 olki = c * (0.45 + 1.05 * smoothstep(0.28, 0.72, korsi));
	olki *= mix(1.0, 0.72 + 0.28 * smoothstep(0.1, 0.5, abs(fract(kierre * 0.8) - 0.5) * 2.0), paassa);
	ALBEDO = mix(c, olki, COLOR.a);
	ROUGHNESS = mix(0.6, 0.95, COLOR.a);
	SPECULAR = 0.25;
}
