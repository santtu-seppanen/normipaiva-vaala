shader_type spatial;
render_mode cull_disabled;
// Vaalan maasto yhtenä meshinä: maankäytön värit verteksiväreinä (COLOR = väri a, CUSTOM0.rgb = väri b,
// CUSTOM0.a = sorapintaisuus), joten pellon, pihan, metsänpohjan ja pientareen rajat liukuvat ruudun matkalla
// eivätkä näy 4 m portaina. Kuvio kuten ground.gdshaderissa (maailmankoordinaattien kohina + kuoppaisuus).

uniform float scale = 0.04;
uniform float roughness_v = 0.95;
uniform float bump = 0.7;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;
varying vec3 col_a;
varying vec4 col_b;

vec3 srgbksi(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Värit tulevat lineaarisina; OpenGL (selain) ottaa ALBEDOn sRGB:nä, muuten maa jää siellä paljon työpöytää tummemmaksi.
	col_a = OUTPUT_IS_SRGB ? srgbksi(COLOR.rgb) : COLOR.rgb;
	col_b = OUTPUT_IS_SRGB ? vec4(srgbksi(CUSTOM0.rgb), CUSTOM0.a) : CUSTOM0;
}

// Kuopan kaltevuus enintään noin 20 astetta OpenGL:llä (selain), jossa auringosta poispäin kääntyvä pinta on lähes musta:
// muuten nurmella on matalassa auringossa mustia laikkuja. Työpöydällä arvo on ennallaan.
vec2 loivaksi(vec2 g) {
	return OUTPUT_IS_SRGB ? g / sqrt(1.0 + dot(g, g) / 0.1225) : g;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * scale * 0.15).r;
	float m = texture(noise_tex, p * scale).r;
	// Hieno kuvio kahdella taajuudella (nurmi/metsänpohja ja sora): sekoitetaan, ei venytetä taajuutta.
	float fine = col_b.a;
	float f = mix(texture(noise_tex, p * 0.7).r, texture(noise_tex, p * 1.4).r, fine);
	float t = clamp(n * 0.6 + m * 0.4 + (f - 0.5) * 0.3, 0.0, 1.0);
	ALBEDO = mix(col_a, col_b.rgb, smoothstep(0.2, 0.8, t));
	ROUGHNESS = roughness_v;
	// Kohoumat kummallakin taajuudella erikseen ja sekoitus vasta kaltevuuksista: jos taajuus vaihtuisi ruudun matkalla,
	// kaukana origosta p * fs juoksisi tuhansia jaksoja metrillä ja reunaruudut silottuisivat teräväreunaisiksi laikuiksi.
	// Sora on tallattua: matalat kohoumat, muuten piha näyttää laikukkaalta.
	float e = 0.4;
	vec2 g_nurmi = vec2(texture(noise_tex, (p + vec2(e, 0.0)) * 0.7).r, texture(noise_tex, (p + vec2(0.0, e)) * 0.7).r) - texture(noise_tex, p * 0.7).r;
	vec2 g_sora = vec2(texture(noise_tex, (p + vec2(e, 0.0)) * 1.4).r, texture(noise_tex, (p + vec2(0.0, e)) * 1.4).r) - texture(noise_tex, p * 1.4).r;
	vec2 g = loivaksi(mix(g_nurmi * 6.0, g_sora * 1.1, fine) * bump);
	vec3 nw = normalize(wnorm + vec3(-g.x, 0.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
