shader_type spatial;
render_mode cull_disabled;
// Ampumaradan taustavalli (ampumarata.gd _valli): pistevärin hiekka tai varvikko, johon tulee loivaa vaihtelua ja hienoa rakeisuutta.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;

vec3 lineaarinen(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	opos = VERTEX;
}

void fragment() {
	vec2 p = vec2(opos.x, opos.z * 1.25 + opos.y * 0.4);
	float iso = texture(noise_tex, p * 0.035).r;
	float keski = texture(noise_tex, p * 0.13 + 0.4).r;
	float hieno = texture(noise_tex, p * 0.9).r;
	ALBEDO = lineaarinen(COLOR.rgb) * (0.42 + 0.42 * iso + 0.3 * keski + 0.22 * hieno);
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
