shader_type spatial;
// Järven hiekkapohja sukelluksessa (cutscene.gd _underwater): aallon tekemät harjanteet ("pyykkilauta"), jyvät ja pienet kivet
// sekä pinnan läpi taittuvan auringon valoverkko, joka liikkuu hitaasti. Kuviot maailman koordinaateista.

uniform vec3 hiekka : source_color = vec3(0.78, 0.7, 0.5);
uniform float korkeus = 0.045;  // harjanteen korkeus (m)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wp;

float harja(vec2 p) {
	float m = textureLod(noise_tex, p * 0.021, 0.0).r * 9.0 + textureLod(noise_tex, p * 0.07 + 0.4, 0.0).r * 2.4;
	float s = sin(p.y * 12.0 + p.x * 0.7 + m) * 0.5 + 0.5;
	return s * s * (0.55 + 0.6 * textureLod(noise_tex, p * 0.05 + 0.2, 0.0).r);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += harja(wp.xz) * korkeus;
}

void fragment() {
	vec2 p = wp.xz;
	float h = harja(p);
	float e = 0.03;
	vec3 nrm = normalize(vec3((h - harja(p + vec2(e, 0.0))) * korkeus / e, 1.0, (h - harja(p + vec2(0.0, e))) * korkeus / e));
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	float jyva = texture(noise_tex, p * 2.7).r;
	float laikku = texture(noise_tex, p * 0.09 + 0.6).r;
	vec3 c = hiekka * (0.62 + 0.42 * h + 0.22 * (jyva - 0.5));
	c = mix(c, c * vec3(0.72, 0.8, 0.66), smoothstep(0.5, 0.75, laikku));  // lietelaikut painanteissa
	c = mix(c, vec3(0.34, 0.33, 0.3), smoothstep(0.74, 0.8, texture(noise_tex, p * 1.1 + 0.3).r) * 0.7);  // pikkukivet
	// Valoverkko: kahden vastakkain liukuvan kohinan leikkausviivat.
	float a = texture(noise_tex, p * 0.17 + vec2(TIME * 0.011, TIME * 0.007)).r;
	float b = texture(noise_tex, vec2(-p.y, p.x) * 0.17 + vec2(0.5 - TIME * 0.009, TIME * 0.012)).r;
	float verkko = 1.0 - smoothstep(0.0, 0.07, abs(a - b));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	EMISSION = vec3(0.6, 0.85, 0.66) * hiekka * verkko * verkko * 0.55;
}
