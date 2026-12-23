shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Parransänki (mpfb_parta.gd tyyli "sanki"): lyhyet karvat ihossa tummina pisteinä ja varjona. COLOR.b = peitto.
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 g = UV * vec2(1300.0, 1000.0);
	g.y += h21(vec2(floor(g.x), 1.0)) * 5.0;
	float piste = step(0.45, h21(floor(g))) * (1.0 - smoothstep(0.25, 0.5, length(fract(g) - 0.5)));
	float lahi = 1.0 - smoothstep(0.35, 1.1, length(fwidth(g)));  // kaukaa pisteet sulavat tasaiseksi varjoksi
	ALBEDO = color.rgb * 0.7;
	ALPHA = COLOR.b * mix(0.42, 0.22 + 0.6 * piste, lahi);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
