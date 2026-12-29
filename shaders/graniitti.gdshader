shader_type spatial;
// Muistomerkkien graniitti (scripts/kajaani_patsaat.gd): vaaleat ja tummat rakeet, vaimea laikukkuus ja valumajäljet. Kuviot kiven
// omassa avaruudessa metreinä. kiilto 0 = karkea lohkopinta, 1 = kiillotettu. OpenGL ja Vulkan samoin (vain source_color-värejä).

uniform vec3 savy : source_color = vec3(0.58, 0.57, 0.55);
uniform float rae = 1.0;
uniform float kiilto = 0.0;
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
	vec3 w = pow(abs(normalize(onrm)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float laikku = n3(opos * 0.7 + 0.3, w);
	float hieno = n3(opos * 9.0 + 0.7, w);
	float hieno2 = n3(opos.zxy * 13.0 + 0.2, w.zxy);
	float valuma = n3(opos * vec3(0.9, 0.12, 0.9) + 1.7, w);
	vec3 c = savy * (0.84 + 0.32 * laikku);
	c *= 1.0 + rae * 0.3 * smoothstep(0.55, 0.7, hieno);
	c *= 1.0 - rae * 0.36 * smoothstep(0.45, 0.31, hieno2);
	c *= 1.0 - (1.0 - kiilto) * 0.12 * smoothstep(0.48, 0.75, valuma) * (1.0 - w.y);
	ALBEDO = c;
	ROUGHNESS = mix(0.88, 0.22, kiilto);
	SPECULAR = mix(0.3, 0.5, kiilto);
}
