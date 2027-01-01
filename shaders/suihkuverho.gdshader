shader_type spatial;
// Suihkuverho: yläosa kirkasta muovia, alaosa maitomaista ja kuviollista. Alaosan läpi näkyy vain voimakkaasti sumennettu varjo
// (ruudun kuvan mip-tasot), ei yksityiskohtia. raja = maitomaisen osan yläreuna verhon omassa y:ssä (m alareunasta).
render_mode cull_disabled, shadows_disabled;
uniform sampler2D ruutu : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float raja = 1.24;
uniform vec3 maito : source_color = vec3(0.86, 0.91, 0.92);
uniform vec3 kuvio : source_color = vec3(0.35, 0.6, 0.72);
uniform float peitto = 0.72;
varying vec3 lp;

void vertex() {
	float a = VERTEX.x * 26.0 + sin(VERTEX.x * 7.0) * 1.3;
	VERTEX.z += sin(a) * 0.016;
	NORMAL = normalize(vec3(-cos(a) * 0.38, 0.0, 1.0));
	lp = VERTEX;
}

void fragment() {
	float ala = 1.0 - smoothstep(raja - 0.035, raja, lp.y);
	float lod = clamp(log2(VIEWPORT_SIZE.y / 14.0), 4.0, 8.0);
	vec3 takaa = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		vec2 o = vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) * 0.035;
		takaa += textureLod(ruutu, SCREEN_UV + o, lod).rgb / 9.0;
	}
	vec2 r = vec2(lp.x, lp.y + floor(lp.x / 0.16) * 0.08) / 0.16;
	vec2 k = fract(r) - 0.5;
	float pilkku = 1.0 - smoothstep(0.17, 0.2, length(k));
	float rengas = smoothstep(0.24, 0.26, length(k)) * (1.0 - smoothstep(0.29, 0.31, length(k)));
	vec3 m = mix(maito, kuvio, max(pilkku, rengas) * 0.55);
	float sauma = smoothstep(raja - 0.02, raja - 0.012, lp.y) * (1.0 - smoothstep(raja + 0.0, raja + 0.008, lp.y));
	ALBEDO = mix(vec3(0.95), m, ala) * mix(1.0, peitto, ala);
	EMISSION = takaa * (1.0 - peitto) * ala;
	ROUGHNESS = mix(0.08, 0.45, ala);
	SPECULAR = 0.5;
	ALPHA = clamp(max(mix(0.03, 1.0, ala), sauma * 0.6), 0.0, 1.0);
}
