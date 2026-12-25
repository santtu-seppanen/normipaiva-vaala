shader_type spatial;
render_mode cull_disabled, fog_disabled, shadows_disabled;
// Horisontin kohde kameran kaukorajan ja usvan takana (Kajaanin paperitehdas, kajaani.gd _build_mill): piirretään aina kaiken
// muun taakse mutta taivaan eteen. Syvyys puristetaan aivan kaukorajan viereen (käänteinen z: kaukoraja = 0), joten kohde ei
// leikkaudu pois eikä tule lähempien talojen eteen; osien järjestys säilyy. Utu ja sen väri tulevat ympäristöstä (_mill_utu).
uniform vec3 utu_vari : source_color = vec3(0.74, 0.8, 0.88);
uniform float utu = 0.25;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	POSITION.z = POSITION.w * 0.0001 / max(length(v.xyz), 1.0);
}

void fragment() {
	// Pisteväri on sRGB; alfa < 1 lisää utua (metsänreunan alareuna häipyy usvaan, alfa 0 = pelkkä usva).
	float u = 1.0 - (1.0 - utu) * COLOR.a;
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {  // OpenGL (selain) ottaa värin sRGB:nä
		c = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
	}
	ALBEDO = c * (1.0 - u);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = utu_vari * u;
}
