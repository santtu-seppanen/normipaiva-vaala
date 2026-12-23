shader_type spatial;
// Turkis (scripts/lakit.gd _turkis): sama pinta kerroksina ulospäin, COLOR.r = kerroksen korkeus karvan pituudesta (0 = iho,
// 1 = kärki). UV on ruutuina, yksi karva ruudussa: karva kapenee kärkeen ja pituus vaihtelee. Kaukaa (ruutu alle pikselin)
// uloimmat kerrokset harvenevat tasaisesti, jotta reuna ei välky.
render_mode cull_disabled;
uniform vec4 juuri : source_color = vec4(0.12, 0.08, 0.05, 1.0);
uniform float ruutu = 0.0015;  // m, yhden karvan ruutu (_turkis)
uniform vec4 karki : source_color = vec4(0.45, 0.33, 0.22, 1.0);

float arpa(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(arpa(i), arpa(i + vec2(1.0, 0.0)), f.x), mix(arpa(i + vec2(0.0, 1.0)), arpa(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float h = COLOR.r;
	vec2 id = floor(UV);
	vec2 f = fract(UV) - 0.5;
	float a = arpa(id);
	float pituus = mix(0.45, 1.0, a) * mix(0.75, 1.0, kohina(UV * 0.06));
	vec2 siirto = (vec2(arpa(id + 7.3), arpa(id + 3.1)) - 0.5) * 0.4;
	float sade = 0.62 * (1.0 - h / pituus);
	// Pikselin koko ruutuina etäisyydestä, ei UV:n muutoksesta: loivassa kulmassa muutos kasvaa ja reunat puuroutuivat laikuiksi.
	float w = -VERTEX.z * INV_PROJECTION_MATRIX[1][1] * 2.0 / VIEWPORT_SIZE.y / ruutu;
	float kaukaa = smoothstep(0.5, 1.2, w);
	float lahi = step(length(f - siirto), sade);
	float peitto = mix(lahi, step(h, 0.55 + 0.25 * kohina(UV * 0.2)), kaukaa);
	if (h > 0.02 && peitto < 0.5) {
		discard;
	}
	float laikku = kohina(UV * vec2(0.035, 0.05) + 4.0);
	vec3 c = mix(juuri.rgb, karki.rgb, clamp(h * 1.15 * mix(0.55, 1.2, laikku), 0.0, 1.0));
	ALBEDO = c * mix(0.75, 1.15, arpa(id + 1.7));
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	AO = mix(0.45, 1.0, h);
	AO_LIGHT_AFFECT = 0.6;
}
