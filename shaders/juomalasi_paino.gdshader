shader_type spatial;
render_mode cull_back;
// Painatuksen kääntöpuoli lasin toisella puolella (scripts/juomalasit.gd): haalea peilikuva. Etupuolen piirtää juomalasi.gdshader.
// Pinta on peittävä, jotta se näkyy lasin läpi. ALPHA_ANTIALIASING_EDGE siirtäisi sen läpinäkyviin, ja kohdalle jäisi reikä.
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec4 t = texture(kuva, UV);
	ALBEDO = mix(vec3(0.34, 0.31, 0.28), t.rgb * 0.55, 0.55);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.5;
	SPECULAR = 0.1;
}
