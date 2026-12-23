shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// MPFB-hiukset ja kulmat: alfa tekstuurista, väri look-arvosta ja tekstuurin kirkkaus suortuvien vaihteluna.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);
uniform float karheus = 0.55;
uniform vec3 hohde : source_color = vec3(0.0);  // suortuvien kiilto mustassa tukassa (väri * kirkkaus ei erotu, kun väri on musta)
uniform float metalli = 0.0;  // patsas (looks.gd pronssiksi)
uniform float kiilto = 0.4;  // heijastus; pienempi, kun päällä on kiharat.gd:n tukka (looks.gd add_tukka: sama himmeys)

void fragment() {
	vec4 t = texture(tex, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float hl = clamp((l - 0.05) / 0.12, 0.0, 1.0);  // vain kirkkaimmat suortuvat kiiltävät
	ALBEDO = color.rgb * clamp(0.45 + l * 2.4, 0.2, 1.5) + hohde * (hl * hl * 0.5);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = karheus;
	SPECULAR = kiilto;
	METALLIC = metalli;
}
