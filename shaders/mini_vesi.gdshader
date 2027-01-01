shader_type spatial;
render_mode cull_disabled;
// Minipelien lähikuvavesi (minilavastus.gd vesi): kaksi ristikkäistä aallokkoa, taivaan heijastus loivassa kulmassa,
// auringon kimmellys ja läpikuultavuus suoraan alas katsottaessa, jolloin uimarin vartalo ja paalut näkyvät pinnan alta.
// lapi = 0 on umpinainen vesi. Kaukana aallot tasoittuvat, jottei horisontti välky.

uniform vec3 syva : source_color = vec3(0.05, 0.17, 0.2);
uniform vec3 taivas : source_color = vec3(0.55, 0.72, 0.85);
uniform float lapi = 0.45;
uniform float aalto = 0.34;  // aallokon tiheys
uniform float korkeus = 1.0;
uniform float heijastus = 0.0;  // 1 = pelin taivas heijastuu itse (retkipaikat): pinta on tumma eikä saa taivaan väriä kahteen kertaan
uniform float ranta_z = -10000.0;  // rantaviiva: vaahtoreuna ja matala vesi, kun z lähestyy tätä
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float aallot(vec2 p) {
	return texture(noise_tex, p * vec2(0.21, 0.4) + vec2(TIME * 0.016, TIME * 0.011)).r
		+ texture(noise_tex, p * vec2(0.47, 0.8) - vec2(TIME * 0.021, -TIME * 0.017)).r * 0.55;
}

void fragment() {
	vec2 p = wpos.xz * aalto;
	float d = length(wpos - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float e = 0.05;
	float a = aallot(p);
	float k = korkeus * 1.5 / (1.0 + d * 0.06);
	vec3 nw = normalize(vec3(-(aallot(p + vec2(e, 0.0)) - a) * k, 1.0, -(aallot(p + vec2(0.0, e)) - a) * k));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(syva * (0.85 + 0.3 * a), mix(taivas, syva * 1.5 + 0.02, heijastus), fres);
	float peitto = mix(1.0 - lapi, 1.0, clamp(fres * 2.2, 0.0, 1.0));
	if (ranta_z > -9999.0) {
		float m = ranta_z - wpos.z + (a - 0.75) * 1.6 + 0.35 * sin(TIME * 0.7 + wpos.x * 0.25);
		float vaahto = smoothstep(0.55, 0.0, abs(m - 0.4)) + 0.7 * smoothstep(0.3, 0.0, abs(m - 3.2 - sin(TIME * 0.5 + wpos.x * 0.12))) * step(0.72, a);
		c = mix(mix(vec3(0.45, 0.66, 0.62), c, smoothstep(0.0, 7.0, m)), vec3(0.97, 0.99, 1.0), clamp(vaahto, 0.0, 1.0) * 0.9);
		peitto = mix(peitto, 1.0, vaahto) * smoothstep(-0.15, 0.15, m);
	}
	ALBEDO = c;
	ALPHA = peitto;
	ROUGHNESS = 0.12;
	SPECULAR = mix(0.6, 0.45, heijastus);
}
