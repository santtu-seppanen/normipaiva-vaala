shader_type spatial;
render_mode cull_disabled;
// Minipelien lavastuksen ruohotupas (minilavastus.gd ruoho): tyvi tumma, kärki vaalea, tuuli huojuttaa kärkeä.
// UV.y = korkeus tupaassa 0..1.

uniform vec3 tyvi : source_color = vec3(0.13, 0.24, 0.08);
uniform vec3 karki : source_color = vec3(0.52, 0.64, 0.26);
uniform float tuuli = 0.12;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying float v_savy;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_savy = textureLod(noise_tex, w.xz * 0.045, 0.0).r;
	float puuska = textureLod(noise_tex, w.xz * 0.02 - vec2(TIME * 0.05, 0.0), 0.0).r;
	float heilu = (sin(TIME * 2.1 + w.x * 0.9 + w.z * 0.7) * 0.4 + puuska * 1.6 - 0.4) * tuuli * UV.y * UV.y;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(heilu, -abs(heilu) * 0.2, heilu * 0.4);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	vec3 c = mix(tyvi, karki, UV.y * UV.y);
	c = mix(c, c * vec3(1.35, 1.12, 0.7), smoothstep(0.45, 0.75, v_savy) * 0.6);
	ALBEDO = c * (0.8 + 0.4 * v_savy);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
