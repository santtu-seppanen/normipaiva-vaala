shader_type spatial;
// Solmittu matto (kartanosali.gd): reunanauhat, kulmaneliöt, keskimedaljonki ja pieni toistuva kuvio, nukka ja kulunut keskikohta.
// UV tulee metreinä VERTEX.xz:stä; puoli = maton puolikas (m).
uniform vec2 puoli = vec2(2.0, 1.4);
uniform vec4 pohja : source_color = vec4(0.42, 0.07, 0.07, 1.0);
uniform vec4 reuna : source_color = vec4(0.09, 0.12, 0.24, 1.0);
uniform vec4 kuvio : source_color = vec4(0.76, 0.62, 0.38, 1.0);
uniform vec4 kuvio2 : source_color = vec4(0.32, 0.36, 0.24, 1.0);
varying vec3 lp;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
}

// Kukka: kahdeksan terälehteä säteellä r.
float kukka(vec2 q, float r) {
	float a = atan(q.y, q.x);
	return 1.0 - smoothstep(r * 0.92, r, length(q) / (0.72 + 0.28 * abs(cos(a * 4.0))));
}

void fragment() {
	vec2 p = floor(lp.xz / 0.008) * 0.008;  // solmut: 8 mm:n ruudutus
	float d = min(puoli.x - abs(p.x), puoli.y - abs(p.y));
	vec3 col = pohja.rgb;
	// Kenttä: vinoruudukko pikkukukkia
	vec2 g = vec2(p.x + p.y, p.x - p.y) / 0.46;
	vec2 f = (fract(g) - 0.5) * 0.46;
	col = mix(col, kuvio2.rgb, step(abs(abs(f.x) - 0.215), 0.006) * 0.8 + step(abs(abs(f.y) - 0.215), 0.006) * 0.8);
	col = mix(col, kuvio.rgb, kukka(f, 0.075));
	col = mix(col, reuna.rgb, 1.0 - smoothstep(0.022, 0.026, length(f)));
	// Keskimedaljonki
	float m = length(p / vec2(1.55, 1.0) / (puoli.y * 0.3)) / (0.9 + 0.1 * cos(atan(p.y, p.x / 1.55) * 12.0));
	col = mix(col, reuna.rgb, 1.0 - smoothstep(0.99, 1.0, m));
	col = mix(col, kuvio.rgb, step(abs(m - 0.93), 0.025) + step(abs(m - 0.42), 0.02));
	float a = atan(p.y, p.x / 1.55);
	col = mix(col, pohja.rgb * 1.25, step(abs(m - 0.68), 0.1 + 0.07 * cos(a * 12.0)));
	col = mix(col, kuvio.rgb, step(abs(m - 0.68), 0.05 * max(0.0, cos(a * 12.0))));
	col = mix(col, kuvio2.rgb * 1.3, 1.0 - smoothstep(0.38, 0.4, m));
	col = mix(col, kuvio.rgb, kukka(p / vec2(1.2, 1.0), puoli.y * 0.085));
	// Reunanauhat: leveä sininen ruusukkeineen, kapeat kullanväriset molemmin puolin.
	if (d < 0.42) {
		col = kuvio.rgb;
		if (d < 0.38 && d > 0.1) {
			col = reuna.rgb;
			bool vaaka = (puoli.x - abs(p.x)) > (puoli.y - abs(p.y));
			float u = vaaka ? p.x : p.y;
			vec2 q = vec2((fract(u / 0.34) - 0.5) * 0.34, d - 0.24);
			col = mix(col, pohja.rgb * 1.3, kukka(q, 0.1));
			col = mix(col, kuvio.rgb, kukka(q, 0.05));
			vec2 q2 = vec2((fract(u / 0.34 + 0.5) - 0.5) * 0.34, d - 0.24);
			col = mix(col, kuvio2.rgb * 1.4, step(abs(q2.x) * 0.7 + abs(q2.y), 0.05));
		} else if (d <= 0.1) {
			col = d > 0.075 ? kuvio.rgb : pohja.rgb * 0.75;
		}
	}
	col *= 0.72 + 0.36 * vn(lp.xz * 150.0) + 0.12 * vn(lp.xz * 3.0);
	col = mix(col, vec3(dot(col, vec3(0.33))) * 1.25, 0.12 + 0.14 * smoothstep(0.5, 0.85, vn(lp.xz * 0.8 + 5.0)));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
