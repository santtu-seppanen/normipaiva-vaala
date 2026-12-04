shader_type spatial;
render_mode cull_disabled;
// Kaljakypärän sinivalkoinen vinoruutukuosi (hatut.gd _kaljakypara). Ruudut lasketaan kypärän paikallisista
// koordinaateista: kiertokulma keskipisteen ympäri ja korkeus. 14 ruutua kierroksella, joten sauma takana ei näy.
uniform vec3 keski = vec3(0.0);
uniform vec3 sininen : source_color = vec3(0.16, 0.56, 0.86);
uniform vec3 valkoinen : source_color = vec3(0.96, 0.97, 0.98);
varying vec3 op;

void vertex() {
	op = VERTEX - keski;
}

void fragment() {
	float a = atan(op.x, -op.z) / TAU * 14.0;
	float b = op.y * 62.0 + a * 0.5;
	float ruutu = mod(floor(a + b) + floor(a - b), 2.0);
	ALBEDO = mix(valkoinen, sininen, ruutu);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
}
