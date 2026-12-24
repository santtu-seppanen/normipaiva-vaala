shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Parta (mpfb_parta.gd). COLOR.a = 0 pohja, 1 suortuva; COLOR.r = matka juuresta kärkeen, COLOR.g = suortuvan sävy, COLOR.b = peitto.
// Pohja on tumma karvojen väli ja häviää reunoilla karvan kokoisina pisteinä ihoon; suortuvassa on viisi karvaa, jotka eroavat
// toisistaan kärjessä.
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);
uniform float metalli = 0.0;  // patsas (looks.gd pronssiksi)
uniform float karheus = 0.62;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float savy;
	if (COLOR.a < 0.5) {
		vec2 g = vec2(UV.x * 1500.0, UV.y * 420.0);
		g.y += h21(vec2(floor(g.x), 1.0)) * 7.0;
		float r = h21(floor(g));
		if (COLOR.b < 0.4 || r > smoothstep(0.28, 0.62, COLOR.b) * 1.05) {
			discard;
		}
		savy = 0.56 + 0.2 * r;
	} else {
		float karva = UV.x * 5.0;
		float k = floor(karva);
		float r = h21(vec2(k, floor(COLOR.g * 997.0)));
		float reuna = abs(fract(karva) - 0.5) * 2.0;
		// Kärjessä karvat ovat eri pituisia ja erillään.
		if (UV.y > 0.6 && reuna > 1.5 - UV.y * 0.75 - 0.2 * r) {
			discard;
		}
		savy = mix(0.68, 1.04, smoothstep(0.0, 0.8, UV.y)) * (0.80 + 0.36 * COLOR.g) * (0.84 + 0.32 * r) * (1.0 - 0.2 * reuna * reuna);
	}
	ALBEDO = (color.rgb + 0.012) * savy;  // mustassakin parrassa karvat erottuvat hieman
	ROUGHNESS = karheus;
	SPECULAR = 0.35;
	METALLIC = metalli;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
