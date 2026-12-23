shader_type spatial;
render_mode cull_back;
// Juoman pinta avoimessa lasissa ylhäältä (scripts/juomalasit.gd): vaakasuora myös kallistetussa lasissa, sama taso kuin juomalasi.gdshader.
// Levyn reuna haetaan sisäseinän profiilista, joten pinta ei tule seinästä läpi. UV.x = säde 0..1, UV.y = kulma 0..1.
uniform vec3 vari : source_color = vec3(0.8, 0.5, 0.1);
uniform vec3 vaahto_vari : source_color = vec3(0.92, 0.88, 0.78);
uniform float pinta = 0.1;
uniform float vaahto = 0.0;
uniform float pohja = 0.02;
uniform float huuli_y = 0.19;
uniform float huuli_r = 0.037;
uniform float kuplat = 0.0;
uniform vec2 profiili[16];     // sisäseinä huulesta pohjaan (säde, korkeus)
uniform int pisteita = 2;
varying vec2 q;

float arpa(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(arpa(i), arpa(i + vec2(1.0, 0.0)), f.x), mix(arpa(i + vec2(0.0, 1.0)), arpa(i + vec2(1.0, 1.0)), f.x), f.y);
}

float seina(float y) {
	for (int i = 0; i < pisteita - 1; i++) {
		vec2 a = profiili[i];
		vec2 b = profiili[i + 1];
		if (y <= a.y && y >= b.y) {
			return mix(b.x, a.x, (y - b.y) / max(a.y - b.y, 0.00001));
		}
	}
	return -1.0;
}

void vertex() {
	vec3 ylos = normalize(vec3(0.0, 1.0, 0.0) * mat3(MODEL_MATRIX));
	float yy = max(ylos.y, 0.3);
	float taso = min(pinta, huuli_y - vaahto / yy - huuli_r * length(ylos.xz) / max(ylos.y, 0.02));
	float an = UV.y * TAU;
	vec2 suunta = vec2(sin(an), cos(an));
	float c = dot(suunta, ylos.xz) / yy;
	float y0 = taso + vaahto / yy;
	float r = 0.0;
	float askel = 0.0040;
	for (int k = 0; k < 24; k++) {
		if (r + askel < seina(y0 - c * (r + askel))) {
			r += askel;
		} else {
			askel *= 0.5;
		}
	}
	float d = -c * r * UV.x;
	// Vaahto kupertuu keskeltä, juoma nousee reunassa lasia vasten.
	float kupu = vaahto > 0.0001 ? min(vaahto * 0.18, 0.0035) * (1.0 - UV.x * UV.x) : 0.0006 * smoothstep(0.85, 1.0, UV.x);
	VERTEX = pinta < 0.0 || taso < pohja ? vec3(0.0, pohja, 0.0) : vec3(suunta.x * UV.x * r, y0 + d + kupu, suunta.y * UV.x * r);
	NORMAL = ylos;
	q = suunta * UV.x * r;
}

void fragment() {
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float r = UV.x;
	if (vaahto > 0.0001) {
		float isot = kohina(q * 420.0) * 0.55 + kohina(q * 1100.0) * 0.45;
		float kuopat = smoothstep(0.66, 0.80, kohina(q * 520.0 + 11.0)) * 0.16;
		ALBEDO = vaahto_vari * (0.80 + 0.26 * isot - kuopat) * mix(1.0, 0.86, smoothstep(0.86, 1.0, r));
		ROUGHNESS = 0.55;
		SPECULAR = 0.3;
	} else {
		float rengas = smoothstep(0.90, 0.99, r);
		float kuplia = rengas * step(0.60, kohina(q * 1500.0)) * min(kuplat, 1.0);
		ALBEDO = vari * mix(0.55, 1.15, rengas) + vec3(0.18) * kuplia + vec3(0.10) * pow(1.0 - nv, 4.0);
		ROUGHNESS = 0.06;
		SPECULAR = 0.35;
	}
}
