shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Golfradan pitkä heinä (golf_rata.gd _raffi): korsikortit kaisua_pelto.gd:n korsikuvasta (vasen puolisko nurmi), huojuu tuulessa.
uniform sampler2D korsi : filter_linear_mipmap;
varying float kork;
varying float savy;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	kork = UV.y;
	savy = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float w = sin(TIME * 1.5 + o.x * 0.35 + o.z * 0.22) * 0.12 + sin(TIME * 3.1 + o.x * 1.1) * 0.04;
	VERTEX.x += w * UV.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 t = texture(korsi, vec2(UV.x * 0.49 + 0.005, 1.0 - UV.y));
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	vec3 vihrea = mix(vec3(0.115, 0.190, 0.045), vec3(0.30, 0.38, 0.13), kork);
	vec3 kuiva = mix(vec3(0.17, 0.18, 0.06), vec3(0.52, 0.45, 0.22), kork);
	ALBEDO = mix(vihrea, kuiva, smoothstep(0.35, 0.95, savy) * 0.7 + t.g * 0.25) * (0.7 + 0.5 * t.r);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
