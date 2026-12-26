shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Leimamuste ihossa (scripts/ihokuva.gd, rakaleima_game.gd). UV = ihon tason piste metreinä kuvan keskeltä.
// kuva = leimasimen painopinta (r = muste). k_u ja k_v vievät tason pisteen kuvan koordinaatteihin: kuva.x = dot(k_u, (u, v, 1)).

uniform sampler2D kuva : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kohina : filter_linear_mipmap, repeat_enable;
uniform vec3 k_u = vec3(26.0, 0.0, 0.5);
uniform vec3 k_v = vec3(0.0, -26.0, 0.5);
uniform vec3 muste : source_color = vec3(0.17, 0.05, 0.36);
uniform float maara : hint_range(0.0, 1.0) = 1.0;  // musteen määrä ihossa
uniform vec2 suttu = vec2(0.0);  // hieraisu: siirtymä kuvan koordinaateissa
uniform float leviama = 0.0;  // liian märkä: muste leviää (kuvan koordinaateissa)
uniform vec2 ote_keski = vec2(0.0);  // alue, joka on koskettanut (tason metreinä) ja sen säde
uniform float ote_sade = 1.0;
uniform float marka = 0.0;  // kosteus ihon pinnassa
uniform float koko = 0.034;  // palan säde (m): kosteus häipyy reunaan

void vertex() {
	VERTEX += NORMAL * 0.00035;
}

float painopinta(vec2 q) {
	vec2 s = step(vec2(0.0), q) * step(q, vec2(1.0));
	return texture(kuva, q, leviama * 40.0).r * s.x * s.y;
}

void fragment() {
	vec3 p = vec3(UV, 1.0);
	vec2 q = vec2(dot(k_u, p), dot(k_v, p));
	float m = 0.0;
	for (int i = 0; i < 9; i++) {
		m += painopinta(q + suttu * (float(i) / 8.0 - 0.5));
	}
	m /= 9.0;
	// Leviämä: pehmeä reunus kirjainten ympärillä.
	if (leviama > 0.0) {
		float r = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			r += painopinta(q + vec2(cos(a), sin(a)) * leviama);
		}
		m = mix(m, max(m * 0.8, r / 8.0), 0.65);
	}
	// Iho ei ota mustetta tasaisesti: huokoset ja uurteet jäävät vaaleiksi, sitä enemmän mitä vähemmän mustetta on.
	float huokos = texture(kohina, UV * 95.0).r;
	float laikku = texture(kohina, UV * 17.0 + vec2(0.31, 0.77)).r;
	float kate = smoothstep(0.0, 0.55, maara * 1.25 - (1.0 - huokos) * 0.55 * (1.15 - maara) - (1.0 - laikku) * 0.5 * (1.0 - maara));
	float kosketus = 1.0 - smoothstep(ote_sade * 0.72, ote_sade, length(UV - ote_keski) + (laikku - 0.5) * 0.012);
	float a_muste = clamp(m, 0.0, 1.0) * kate * (0.3 + 0.62 * maara) * kosketus;
	// Kosteus: kiiltävä kalvo ja pisarat.
	float alue = 1.0 - smoothstep(koko * 0.45, koko * 0.98, length(UV) + (laikku - 0.5) * 0.02);
	float pisara = smoothstep(0.62, 0.72, texture(kohina, UV * 19.0 + vec2(0.13, 0.42)).r);
	float kalvo = marka * alue;
	float a_vesi = kalvo * (0.07 + 0.13 * pisara);
	ALBEDO = mix(vec3(0.92, 0.95, 0.96), muste, a_muste / max(a_muste + a_vesi, 0.001));
	ALPHA = clamp(a_muste + a_vesi * (1.0 - a_muste), 0.0, 1.0);
	ROUGHNESS = mix(0.62, 0.08, clamp(kalvo * 1.2, 0.0, 1.0));
	SPECULAR = mix(0.35, 0.9, clamp(kalvo, 0.0, 1.0));
	vec2 e = vec2(0.0012, 0.0);
	float h0 = texture(kohina, UV * 19.0 + vec2(0.13, 0.42)).r;
	float hx = texture(kohina, (UV + e.xy) * 19.0 + vec2(0.13, 0.42)).r;
	float hy = texture(kohina, (UV + e.yx) * 19.0 + vec2(0.13, 0.42)).r;
	vec3 t = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.0)));
	NORMAL = normalize(NORMAL - kalvo * 2.6 * ((hx - h0) * t + (hy - h0) * cross(t, NORMAL)));
}
