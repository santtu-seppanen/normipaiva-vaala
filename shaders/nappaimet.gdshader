shader_type spatial;
render_mode specular_schlick_ggx;
// Näppäimistön hatut yhtenä verkkona: UV = paikka painokuvassa (assets/atk/nappaimet.png), UV2.x = näppäimen numero.
// alhaalla = kaksi painettua näppäintä: (numero, syvyys m, numero, syvyys m).
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 alhaalla = vec4(-1.0, 0.0, -1.0, 0.0);

void vertex() {
	float n = floor(UV2.x + 0.5);
	if (abs(n - alhaalla.x) < 0.5) VERTEX.y -= alhaalla.y;
	if (abs(n - alhaalla.z) < 0.5) VERTEX.y -= alhaalla.w;
}

void fragment() {
	vec3 c = texture(kuva, UV).rgb;
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
}
