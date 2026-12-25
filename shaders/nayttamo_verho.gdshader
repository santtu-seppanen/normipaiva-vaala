shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Näyttämön verhot (teatterilava.gd verho): esirippu samettia, sivuverhot mattaa moltonia. UV = metreinä kangasta pitkin ja yläreunasta
// alas, verteksivärin r = laskoksen syvyys (0 pohja, 1 harja): pohja jää varjoon. Alareunassa kultahapsut (hapsu > 0) ja päärme.

uniform vec3 vari : source_color = vec3(0.4, 0.03, 0.045);
uniform vec3 hapsu_c : source_color = vec3(0.72, 0.52, 0.2);
uniform float pohja = 0.42;    // laskoksen pohjan kirkkaus (1 = ohut kangas ilman varjoa)
uniform float samett = 1.0;    // sametin kiilto poimun kyljessä
uniform float hapsu = 0.0;     // hapsun korkeus (m)
uniform float korkeus = 5.0;
uniform float poly = 0.25;     // pöly alareunassa
varying float syvyys;

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	syvyys = COLOR.r;
}

void fragment() {
	float ala = korkeus - UV.y;
	float fw = max(fwidth(UV.x), 0.0001);
	vec3 col = vari * mix(pohja, 1.1, smoothstep(0.0, 0.85, syvyys));
	// Nukka: pitkät pystyvedot, joissa sametti on harjautunut eri suuntiin, ja hieno pinta läheltä.
	float veto = vn(vec2(UV.x * 7.0, UV.y * 0.7));
	float hieno = mix(0.5, vn(UV * 160.0), 1.0 - smoothstep(0.25, 0.9, fw * 160.0));
	col *= 0.86 + 0.2 * veto + 0.1 * (hieno - 0.5);
	float kylki = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	col += vari * samett * 0.85 * pow(kylki, 2.5);
	col = mix(col, vec3(dot(col, vec3(0.33))) + vec3(0.02), poly * smoothstep(0.55, 0.0, ala) * (0.4 + 0.6 * vn(UV * 5.0)));
	col *= mix(0.6, 1.0, smoothstep(0.0, 0.02, abs(ala - 0.13 - hapsu)));  // päärmeen ommel
	float r = 0.96;
	if (hapsu > 0.0 && ala < hapsu + 0.045) {
		float d = 1.0 - smoothstep(0.3, 1.0, fw * 70.0);
		float lanka = mix(0.72, 0.45 + 0.55 * abs(fract(UV.x * 70.0) - 0.5) * 2.0, d);
		col = hapsu_c * lanka * mix(0.45, 1.05, syvyys);
		if (ala > hapsu) {
			col = hapsu_c * (0.75 + 0.4 * step(0.5, fract(UV.x * 24.0 + UV.y * 24.0)) * d) * mix(0.5, 1.1, syvyys);  // punottu nauha
		}
		r = 0.7;
	}
	ALBEDO = col;
	ROUGHNESS = r;
	SPECULAR = 0.2;
}
