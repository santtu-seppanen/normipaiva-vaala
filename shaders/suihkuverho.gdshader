shader_type spatial;
// Suihkuverho: yläosa kirkasta muovia, alaosa maitomaista, kuvioton. Alaosan läpi näkyy vain voimakkaasti sumennettu varjo
// (ruudun kuvan mip-tasot), ei yksityiskohtia. raja = maitomaisen osan yläreuna verhon omassa y:ssä (m alareunasta).
render_mode cull_disabled, shadows_disabled;
uniform sampler2D ruutu : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float raja = 1.24;
uniform vec3 maito : source_color = vec3(0.86, 0.91, 0.92);
uniform float peitto = 0.2;
varying vec3 lp;

void vertex() {
	float a = VERTEX.x * 26.0 + sin(VERTEX.x * 7.0) * 1.3;
	VERTEX.z += sin(a) * 0.016;
	NORMAL = normalize(vec3(-cos(a) * 0.38, 0.0, 1.0));
	lp = VERTEX;
}

void fragment() {
	ALBEDO = vec3(0.95);
	ROUGHNESS = 0.08;
	SPECULAR = 0.5;
	ALPHA = 0.03;
}
