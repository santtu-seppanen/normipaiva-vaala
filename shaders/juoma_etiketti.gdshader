shader_type spatial;
render_mode cull_disabled;
// Pullon paperietiketti: etupuolella painatus, lasin läpi näkyvä kääntöpuoli on liimapaperia.
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 paperi : source_color = vec3(0.80, 0.77, 0.70);
uniform float karheus = 0.5;

void fragment() {
	vec4 t = texture(kuva, UV);
	ALBEDO = FRONT_FACING ? t.rgb : paperi;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = karheus;
	SPECULAR = 0.4;
}
