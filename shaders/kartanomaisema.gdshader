shader_type spatial;
render_mode unshaded;
// Kartanon ikkunasta näkyvä maisema (kartanosali.gd): taivas kellon mukaan (paiva 0..1, rusko = aurinko matalalla), pilvet,
// tähdet, kaukainen vaara, joki, kuusikon reuna ja pihan nurmi käytävineen. sivu = ikkunan paikka seinällä, joten maisema jatkuu
// ikkunasta toiseen. Taso on lasin takana: näkymä liikkuu katsojan mukana.
uniform float paiva = 1.0;
uniform float rusko = 0.0;
uniform float sivu = 0.0;
uniform float horisontti = 0.0;
varying vec2 lp;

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
	lp = VERTEX.xy;
}

// Kuusirivi: 1 puun sisällä. lev = puun väli, kork = suurin korkeus, pohja = tyven korkeus.
float kuuset(float x, float y, float lev, float kork, float pohja, float siemen) {
	float tulos = 0.0;
	for (int k = -1; k <= 1; k++) {
		float i = floor(x / lev) + float(k);
		float cx = (i + 0.5 + (h21(vec2(i, siemen)) - 0.5) * 0.6) * lev;
		float hh = kork * (0.55 + 0.45 * h21(vec2(i, siemen + 3.0)));
		float t = (y - pohja) / hh;
		if (t < 0.0 || t > 1.0) {
			tulos = max(tulos, step(y, pohja));
			continue;
		}
		// Oksakerrokset: leveys kapenee latvaan ja aaltoilee kerroksittain.
		float w = lev * 0.62 * (1.0 - t) * (0.72 + 0.28 * abs(fract(t * 7.0) - 0.5) * 2.0) + 0.004;
		tulos = max(tulos, step(abs(x - cx), w));
	}
	return tulos;
}

void fragment() {
	float x = lp.x + sivu;
	float y = lp.y - horisontti;
	float t = clamp(y / 2.4, 0.0, 1.0);
	vec3 taivas = mix(mix(vec3(0.07, 0.1, 0.2), vec3(0.02, 0.035, 0.1), t), mix(vec3(0.8, 0.87, 0.94), vec3(0.4, 0.6, 0.88), t), paiva);
	taivas = mix(taivas, vec3(0.98, 0.62, 0.34), rusko * exp(-max(y, 0.0) * 1.7) * 0.8);
	taivas = mix(taivas, vec3(0.72, 0.45, 0.55), rusko * exp(-max(y, 0.0) * 0.6) * 0.3);
	vec2 tg = vec2(x, y) * 24.0;
	float tahti = step(0.985, h21(floor(tg))) * step(length(fract(tg) - 0.5), 0.16) * (1.0 - paiva) * smoothstep(0.35, 1.0, y);
	taivas += vec3(0.8, 0.82, 0.75) * tahti;
	float pilvi = smoothstep(0.5, 0.78, vn(vec2(x * 0.7, y * 2.4) + 3.0) * 0.65 + vn(vec2(x * 2.3, y * 6.5)) * 0.35) * smoothstep(0.15, 0.8, y);
	vec3 pilvi_c = mix(vec3(0.1, 0.12, 0.2), vec3(1.0, 0.99, 0.96), paiva) + rusko * vec3(0.32, 0.12, 0.02);
	taivas = mix(taivas, pilvi_c, pilvi * 0.6);
	vec3 col = taivas;
	// Kaukainen vaara ja sen juurella joki, joka heijastaa taivasta.
	float vaara = 0.2 + 0.12 * vn(vec2(x * 0.45, 1.0)) + 0.025 * vn(vec2(x * 4.0, 5.0));
	vec3 vaara_c = mix(mix(vec3(0.03, 0.045, 0.08), vec3(0.34, 0.45, 0.5), paiva), taivas, 0.3);
	col = mix(col, vaara_c, step(y, vaara));
	float joki = step(y, 0.06) * step(-0.04, y);
	col = mix(col, taivas * 0.85 + 0.04 * step(0.6, vn(vec2(x * 9.0, y * 120.0))), joki);
	// Kuusikko kahdessa kerroksessa ja pihan nurmi.
	vec3 metsa1 = mix(vec3(0.03, 0.045, 0.05), vec3(0.22, 0.33, 0.25), paiva);
	vec3 metsa2 = mix(vec3(0.015, 0.025, 0.025), vec3(0.11, 0.2, 0.13), paiva);
	col = mix(col, metsa1 + rusko * vec3(0.05, 0.02, 0.0), kuuset(x + 7.3, y, 0.2, 0.42, -0.05, 1.0));
	col = mix(col, metsa2 + rusko * vec3(0.03, 0.01, 0.0), kuuset(x, y, 0.36, 0.95, -0.32, 9.0));
	if (y < -0.32) {
		vec3 nurmi = mix(vec3(0.02, 0.035, 0.03), vec3(0.3, 0.44, 0.2), paiva) * (0.85 + 0.3 * vn(vec2(x * 7.0, y * 30.0)));
		float kaytava = 1.0 - smoothstep(0.1, 0.14, abs(y + 0.95 + 0.12 * sin(x * 0.8)));
		vec3 sora = mix(vec3(0.07, 0.07, 0.08), vec3(0.72, 0.66, 0.54), paiva) * (0.9 + 0.2 * vn(vec2(x, y) * 60.0));
		col = mix(nurmi, sora, kaytava);
		col *= mix(0.6, 1.0, smoothstep(-0.32, -0.5, y));
	}
	ALBEDO = col;
}
