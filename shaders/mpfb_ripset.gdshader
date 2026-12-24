shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Ripset ja kulmakarvat (character.gd _mpfb_hair): ohuet kortit ihon päällä piirretään läpikuultavina. Tukan alfaraja teki
// niistä rakeisia pisteitä, kun reunoja ei pehmennetä (OpenGL-piirto eli selainversio, V-601), ja kaukaa ne katosivat.

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);
uniform float karheus = 0.55;
uniform float metalli = 0.0;  // patsas (looks.gd pronssiksi)
uniform vec3 hohde : source_color = vec3(0.0);

void fragment() {
	vec4 t = texture(tex, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = color.rgb * clamp(0.45 + l * 2.4, 0.2, 1.5);
	NORMAL = normalize(NORMAL - 2.0 * min(dot(NORMAL, VIEW), 0.0) * VIEW);
	ALPHA = clamp(t.a * 1.25, 0.0, 1.0);
	ROUGHNESS = karheus;
	SPECULAR = 0.3;
	METALLIC = metalli;
}
