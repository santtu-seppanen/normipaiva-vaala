shader_type spatial;
render_mode depth_draw_opaque, cull_back;
// Golfradan leikatut pinnat (golf_rata.gd): laji 0 väylä, 1 griini, 2 tii, 3 räsymatto.
// UV.x = poikittain -1..1 (väylä) tai säde / reunan säde (kiekot), UV.y = matka väylää pitkin tai kulma, UV2 = metrejä.
uniform float laji = 0.0;
// Niitto kesken (golf_kohtaus.gd talkoot): väylästä näkyy kaikki, mikä on kaistan vasemmalla puolella (UV2.x < kaista), ja itse
// kaistasta matkaan asti (UV.y).
uniform float asti = 1e6;
uniform float kaista = 1e6;
varying vec3 paikka;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	paikka = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (UV2.x > kaista && UV.y > asti) {
		discard;
	}
	vec2 p = paikka.xz;
	float etais = length(VERTEX);
	float hieno = 1.0 - smoothstep(6.0, 28.0, etais);
	float korret = (kohina(p * 95.0) - 0.5) * 0.30 * hieno + (kohina(p * 31.0) - 0.5) * 0.16 * (1.0 - smoothstep(20.0, 70.0, etais));
	float laikut = kohina(p * 0.35) * 0.6 + kohina(p * 1.3) * 0.4;
	vec3 c;
	float reuna;
	if (laji < 0.5) {
		// Väylä: leikkuuraidat 1,9 m leveinä ajosuuntaan, nurmi kirjavaa kesannon heinää.
		float raita = smoothstep(-0.12, 0.12, sin(UV2.x * 3.14159 / 1.9));
		c = mix(vec3(0.150, 0.235, 0.050), vec3(0.205, 0.300, 0.072), raita);
		c = mix(c, vec3(0.30, 0.28, 0.10), smoothstep(0.58, 0.82, laikut) * 0.45);
		reuna = (1.0 - abs(UV.x)) * 7.0;
	} else if (laji < 1.5) {
		// Griini: tiivis ja tasainen, ristikkäiset raidat.
		float r1 = smoothstep(-0.2, 0.2, sin(UV2.x * 3.14159 / 0.9));
		float r2 = smoothstep(-0.2, 0.2, sin(UV2.y * 3.14159 / 0.9));
		c = mix(vec3(0.130, 0.290, 0.060), vec3(0.175, 0.365, 0.085), (r1 + r2) * 0.5);
		c = mix(c, vec3(0.24, 0.33, 0.10), smoothstep(0.6, 0.85, laikut) * 0.3);
		korret *= 0.55;
		reuna = (1.12 - UV.x) * 7.0;
	} else if (laji < 2.5) {
		c = mix(vec3(0.150, 0.270, 0.060), vec3(0.24, 0.21, 0.10), smoothstep(0.45, 0.8, laikut) * 0.6);
		reuna = (1.14 - UV.x) * 2.4;
	} else {
		// Räsymatto: kudotut raidat mattoa poikki, loimilangat ja hapsut.
		float z = UV.y * 26.0;
		float n = floor(z);
		float v = h21(vec2(n, 3.0));
		c = v < 0.22 ? vec3(0.45, 0.10, 0.09) : v < 0.42 ? vec3(0.12, 0.20, 0.36) : v < 0.60 ? vec3(0.62, 0.56, 0.42) : v < 0.78 ? vec3(0.10, 0.10, 0.11) : vec3(0.50, 0.34, 0.12);
		c *= 0.78 + 0.35 * abs(sin(fract(z) * 3.14159)) + (h21(floor(vec2(UV.x * 150.0, z * 3.0))) - 0.5) * 0.25;
		korret = 0.0;
		reuna = 1.0;
	}
	// Reuna rispaantuu: pitkä heinä työntyy leikatun päälle.
	if (reuna < 0.55 * kohina(p * 9.0) + 0.45 * kohina(p * 41.0)) {
		discard;
	}
	ALBEDO = c * (1.0 + korret * 1.6);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
