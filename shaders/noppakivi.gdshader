shader_type spatial;
// Patsaiden kiveykset (scripts/kajaani_patsaat.gd): nupukivet tai tiilet riveissä puolen kiven limityksellä, saumat, kivikohtainen
// sävy ja kulunut pinta. Kuvio kiveyksen omassa xz-tasossa metreinä; keha > 0 = rivit ympyröinä keskipisteen ympäri.

uniform vec3 savy : source_color = vec3(0.5, 0.49, 0.47);
uniform vec3 sauma : source_color = vec3(0.3, 0.28, 0.25);
uniform vec2 kivi = vec2(0.16, 0.12);
uniform float keha = 0.0;
uniform float vaihtelu = 0.35;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 q = opos.xz;
	if (keha > 0.0) {
		float r = length(q);
		float rivi = floor(r / kivi.y);
		float kpl = max(floor(TAU * (rivi + 0.5) * kivi.y / kivi.x), 3.0);
		q = vec2((atan(q.y, q.x) / TAU + 0.5) * kpl * kivi.x, r);
	}
	vec2 g = q / kivi;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 id = floor(g);
	vec2 f = (fract(g) - 0.5) * kivi;
	vec2 reuna = kivi * 0.5 - abs(f);
	float d = min(reuna.x, reuna.y);
	// Kaukana sauma häviää alle pikselin: häivytetään keskiarvoon, ettei pinta välky.
	float px = max(fwidth(q.x), fwidth(q.y));
	float n = texture(noise_tex, opos.xz * 3.1).r;
	float s = 1.0 - smoothstep(0.004, 0.011 + px, d + (n - 0.5) * 0.006);
	s = mix(s, 0.16, smoothstep(0.02, 0.09, px));
	float h = mix(hash(id), 0.5, smoothstep(0.05, 0.16, px));
	vec3 c = savy * (1.0 + vaihtelu * (h - 0.5) * 2.0) * (0.86 + 0.28 * n);
	ALBEDO = mix(c, sauma, s);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
