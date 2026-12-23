shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Parta (mpfb_parta.gd): kuoret ihosta ulospäin. COLOR.r = kuoren korkeus (0 iho, 1 karvan kärki), COLOR.g = parran tiheys.
// Kuoresta leikataan karvat ruudukon kohinalla: mitä ylempi kuori, sitä vähemmän karvaa; karvat ohenevat kärkeä kohti.
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float h = COLOR.r;
	vec2 g = UV * vec2(720.0, 360.0);  // karvat pystysuunnassa pidempiä: kampautuvat alas
	g.x += (h21(vec2(floor(g.y * 0.5), 3.0)) - 0.5) * 0.8;
	vec2 c = floor(g);
	float r = h21(c);
	float d = length((fract(g) - 0.5) * vec2(1.0, 0.7));
	float karva = step(h, r * 1.15) * step(d, mix(0.75, 0.28, h));
	float iho = h < 0.01 ? step(h21(c * 1.7) * 0.9 + 0.05, COLOR.g) : 1.0;
	if (karva * iho < 0.5 || COLOR.g < 0.04 || r > COLOR.g * 1.6 + 0.1) {
		discard;
	}
	float savy = 0.62 + 0.55 * h21(c + 7.0);
	ALBEDO = color.rgb * savy * mix(0.55, 1.15, h);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
