shader_type spatial;
// Pöntön vesi (pontto.gd): tyyni pinta, osuman väreet ja vaahto, kellastuminen ja huuhtelun pyörre. UV = paikka pinnalla.
render_mode blend_mix, cull_back;

uniform vec3 vari : source_color = vec3(0.6, 0.78, 0.82);
uniform vec3 kelta : source_color = vec3(0.86, 0.74, 0.16);
uniform float keltaisuus = 0.0;
uniform vec2 osuma = vec2(0.5);
uniform float osuma_voima = 0.0;
uniform float pyorre = 0.0;
uniform float sameus = 0.0;  // paperi ja muu: pinta samenee ruskeaksi

float kohina(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float d = distance(UV, osuma) * 2.0;
	float rengas = sin(d * 34.0 - TIME * 13.0) * exp(-d * 3.2) * osuma_voima;
	float lepo = sin(r * 17.0 - TIME * 1.3) * 0.015;
	float kulma = atan(p.y, p.x) + r * 5.0 * pyorre - TIME * 8.0 * pyorre;
	float kierre = sin(kulma * 3.0) * pyorre * 0.22 * smoothstep(0.05, 0.35, r);
	float vaahto = smoothstep(0.22, 0.0, d) * osuma_voima;
	vaahto *= 0.55 + 0.45 * kohina(floor(UV * 46.0) + floor(TIME * 9.0));
	vec3 c = mix(vari, kelta, clamp(keltaisuus, 0.0, 1.0));
	c = mix(c, vec3(0.42, 0.33, 0.2), clamp(sameus, 0.0, 1.0));
	c *= 0.72 + 0.28 * smoothstep(0.0, 1.0, r);  // keskeltä syvempi ja tummempi
	c += vec3(rengas * 0.2 + lepo + kierre);
	ALBEDO = mix(c, vec3(1.0, 0.99, 0.92), clamp(vaahto, 0.0, 0.8));
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	// Kirkas vesi: posliini kuultaa läpi; kellastunut, samea tai vaahtoava pinta peittää.
	ALPHA = clamp(mix(0.42, 0.9, max(clamp(keltaisuus, 0.0, 1.0) * 0.8, clamp(sameus, 0.0, 1.0))) + vaahto * 0.5 + abs(rengas) * 0.6 + abs(kierre) * 1.5, 0.0, 0.96);
}
