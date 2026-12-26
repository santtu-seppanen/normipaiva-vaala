shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// Kosken vaahto tason päällä (retki_esineet.gd vaahto): virran suuntaan (paikallinen +X) venyneet, liikkuvat vaahtolautat, jotka
// häipyvät tason reunoille. maara = peitto keskellä 0..1.

uniform float maara = 0.5;
uniform float vauhti = 0.9;
uniform vec2 koko = vec2(2.0, 1.0);  // tason koko metreinä
uniform float vaihe = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = UV * koko;
	float t = TIME * vauhti;
	float iso = texture(noise_tex, vec2((p.x - t) * 0.11, p.y * 0.42 + vaihe)).r;
	float hieno = texture(noise_tex, vec2((p.x - t * 1.25) * 0.42, p.y * 1.15 - vaihe)).r;
	vec2 r = abs(UV * 2.0 - 1.0);
	float reuna = (1.0 - smoothstep(0.35, 1.0, r.x)) * (1.0 - smoothstep(0.3, 1.0, r.y));
	float v = iso * 0.6 + hieno * 0.4;
	float peitto = smoothstep(0.0, 0.13, v - (0.86 - 0.5 * maara * reuna)) * smoothstep(0.0, 0.2, reuna);
	ALBEDO = mix(vec3(0.62, 0.72, 0.76), vec3(0.93, 0.95, 0.95), smoothstep(0.3, 0.7, hieno));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	ALPHA = peitto * 0.92;
}
