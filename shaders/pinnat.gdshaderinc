// Rakennettujen pintojen yksityiskohdat valokuvista (assets/luonto/pinnat.png, tools/luonto/pinnat.py). Kanavat ovat kertoimia
// (0,5 = pinnan oma väri): r harmaantunut puu, g rappaus ja betoni, b asfaltti ja huopa, a maalattu tai sileä puu. Puun syyt kulkevat
// kuvan v-suuntaan. Kaukana pienennetty kuva on tasainen 0,5, joten yksityiskohta häipyy itsestään eikä väreile.
uniform sampler2D pinta_tex : filter_linear_mipmap_anisotropic, repeat_enable;

// Kerroin k (1 = ei muutosta) voimakkuudella v. OpenGL ottaa värin sRGB:nä, joten kerroin muutetaan samaan avaruuteen.
float pinta_kerroin(float k, float v) {
	float x = max(mix(1.0, k * 2.0, v), 0.02);
	return OUTPUT_IS_SRGB ? pow(x, 1.0 / 2.2) : x;
}

// Raon (osuus a jaksosta, alkaa kohdasta 0) peitto kuvapisteen levyiseltä alueelta w: rako haalistuu kaukana eikä katkeile.
float pinta_rako(float x, float a, float w) {
	float v = max(w, 0.0005) * 1.6;
	float x0 = x - v * 0.5;
	float x1 = x + v * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / v, 0.0, 1.0);
}

float pinta_haja(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
