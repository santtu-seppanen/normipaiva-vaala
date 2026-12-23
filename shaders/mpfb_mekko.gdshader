shader_type spatial;
render_mode cull_disabled;
// Mekon satiini (scripts/mekko.gd): väri look-arvosta, pisteiden väri sävyttää (helma, yläreuna), sisäpinta näkyy
// halkiosta tummempana. Hyllyntä kuten tiukassa yläosassa (mpfb_cloth.gdshader): samat uniformit ja painot kuin iholla.
uniform vec4 color : source_color = vec4(1.0, 0.78, 0.16, 1.0);
uniform float rough = 0.34;
uniform vec3 jiggle_rinta = vec3(0.0);
uniform vec3 jiggle_rinta_ero = vec3(0.0);
uniform vec4 jiggle_rinta_taso = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec3 jiggle_vatsa = vec3(0.0);
uniform vec3 jiggle_pakara = vec3(0.0);

void vertex() {
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;
}

void fragment() {
	vec3 c = color.rgb * COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		c *= 0.82;  // sisäpinta hieman tummempi; ei vahvaa eroa, koska ristiin astuessa kankaan laskos kääntyy nurin
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 0.08;
	SPECULAR = 0.6;
}
