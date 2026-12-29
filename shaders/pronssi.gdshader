shader_type spatial;
// Patsaiden patinoitunut pronssi (scripts/kajaani_patsaat.gd): tumma metalli, vihertävä patina ylöspäin kääntyneillä pinnoilla ja
// valumina, kulunut kiilto muualla. Kuviot patsaan omassa avaruudessa metreinä.

uniform vec3 savy : source_color = vec3(0.3, 0.32, 0.27);
uniform vec3 patina : source_color = vec3(0.4, 0.5, 0.43);
uniform float maara = 0.5;
uniform float metalli = 0.5;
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
	vec3 nn = normalize(onrm);
	vec3 w = pow(abs(nn), vec3(3.0));
	w /= (w.x + w.y + w.z);
	float iso = n3(opos * 0.8 + 0.2, w);
	float valuma = n3(opos * vec3(1.5, 0.28, 1.5) + 0.9, w);
	float hieno = n3(opos * 6.0 + 0.5, w);
	float p = clamp(0.18 + (valuma - 0.5) * 1.3 + (iso - 0.5) * 1.1 + nn.y * 0.5 + (hieno - 0.5) * 0.4, 0.0, 1.0) * maara;
	ALBEDO = mix(savy * (0.86 + 0.3 * hieno), patina, p);
	METALLIC = metalli * (1.0 - 0.6 * p);
	ROUGHNESS = mix(0.4, 0.75, p) + 0.1 * (hieno - 0.5);
}
