shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
// Salibandymaalin verkko: valkoinen vinoruutuinen naruverkko. UV on metreinä. Narujen peitto lasketaan pikselin alalta (fwidth),
// joten läheltä näkyvät silmät ja pelin kamerasta (20 m) verkko on tasainen puoliläpinäkyvä harso eikä pisteviivaa.

uniform vec3 vari : source_color = vec3(0.96, 0.96, 0.93);
uniform float silma = 0.045;   // silmän sivu (m)
uniform float lanka = 0.13;    // narun paksuus silmän osuutena
uniform float harso = 0.08;    // pohjapeitto (takana olevat narut ja solmut)

float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV / silma;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	vec2 w = max(fwidth(q), vec2(0.0001));
	float a = sauma(q.x + lanka * 0.5, lanka, w.x);
	float b = sauma(q.y + lanka * 0.5, lanka, w.y);
	float peitto = 1.0 - (1.0 - a) * (1.0 - b);
	ALBEDO = vari;
	ROUGHNESS = 0.9;
	ALPHA = clamp(harso + peitto * 1.2, 0.0, 1.0);
}
