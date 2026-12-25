shader_type spatial;
// Sinkitty pelti (kiuaskivi.gd sanko): harmaa, himmeästi kiiltävä, kuumasinkityksen kulmikas kidekuvio ja likainen alareuna.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

float n3(vec3 p, vec3 w) {
	return texture(noise_tex, p.yz).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z;
}

void fragment() {
	vec3 w = abs(normalize(onrm));
	w = w * w;
	w /= (w.x + w.y + w.z);
	// Kiteet: kohina portaiksi, jolloin pinta jakautuu kulmikkaisiin, eri tavoin heijastaviin läiskiin.
	float kide = floor((n3(opos * 3.1, w) * 0.6 + n3(opos * 7.3 + 0.37, w) * 0.4) * 11.0) / 11.0;
	float lika = n3(opos * 1.7 + 0.2, w);
	vec3 c = vec3(0.36, 0.37, 0.38) * (0.74 + 0.6 * kide);
	c = mix(c, vec3(0.2, 0.19, 0.17), (1.0 - smoothstep(0.0, 0.07, opos.y)) * 0.55 + smoothstep(0.55, 0.8, lika) * 0.22);
	ALBEDO = c;
	METALLIC = 0.3;
	ROUGHNESS = 0.4 + 0.25 * kide;
	SPECULAR = 0.5;
}
