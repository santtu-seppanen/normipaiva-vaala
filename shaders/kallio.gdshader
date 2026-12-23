shader_type spatial;
render_mode cull_disabled;
// Kallioseinä (minilavastus.gd kallio): gneissin suuntaus, halkeamat, vaaleat jäkälälaikut, valumajuovat ja sammal
// ylöspäin kääntyneillä tahkoilla. Kuviot maailman koordinaateista, joten ne jatkuvat palasta toiseen.

uniform vec3 savy : source_color = vec3(0.52, 0.5, 0.49);
uniform float sammal = 0.5;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float n(vec2 p) { return texture(noise_tex, p).r; }

void fragment() {
	vec3 a = abs(wnrm);
	vec2 p = a.x > a.z ? wpos.zy : wpos.xy;
	if (a.y > 0.8) p = wpos.xz;
	float iso = n(p * 0.06);
	float keski = n(p * 0.21 + 0.3);
	float hieno = n(p * 1.3);
	// Gneissin vaaleat ja tummat raidat loivasti vinossa.
	float raita = sin((p.y * 1.0 + p.x * 0.28 + iso * 2.6) * 9.0) * 0.5 + 0.5;
	vec3 c = savy * (0.62 + 0.55 * iso + 0.3 * (hieno - 0.5));
	c = mix(c, c * vec3(1.16, 1.04, 0.94), raita * 0.45);
	c = mix(c, c * vec3(0.84, 0.87, 0.93), smoothstep(0.45, 0.8, keski));
	// Halkeamat: kohinan tasa-arvokäyrät.
	float h1 = abs(n(p * vec2(0.13, 0.07) + 0.71) - 0.5);
	float h2 = abs(n(p * vec2(0.05, 0.19) + 0.17) - 0.5);
	float hal = max((1.0 - smoothstep(0.0, 0.012, h1)) * smoothstep(0.42, 0.55, iso), (1.0 - smoothstep(0.0, 0.009, h2)) * smoothstep(0.52, 0.64, keski));
	c *= 1.0 - 0.6 * hal;
	// Valumajuovat ja jäkälä.
	float juova = smoothstep(0.56, 0.7, n(vec2(p.x * 0.33, p.y * 0.02 + 0.4)));
	c *= 1.0 - 0.35 * juova * (1.0 - a.y);
	float jak = smoothstep(0.6, 0.78, n(p * 0.9 + 0.9)) * smoothstep(0.5, 0.68, iso);
	c = mix(c, vec3(0.6, 0.63, 0.5) * (0.8 + 0.4 * hieno), jak * 0.45);
	// Sammal hyllyille ja painanteisiin.
	float sa = smoothstep(0.7 - sammal * 0.45, 1.2 - sammal * 0.45, wnrm.y + (keski - 0.5) * 1.5 + (hieno - 0.5) * 0.9 + hal * 0.2);
	c = mix(c, mix(vec3(0.09, 0.15, 0.05), vec3(0.26, 0.35, 0.12), hieno), sa);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.55, juova * 0.6);
	SPECULAR = 0.25;
}
