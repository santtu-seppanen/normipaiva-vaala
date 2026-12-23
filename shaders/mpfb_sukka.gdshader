shader_type spatial;
// Sukka (scripts/sukka.gd): neulos, varren resori ja raidat, kärjen sauma. UV.x = neuloksen matka m, UV2 = (matka varren suusta alas m, matka varpaista m).
render_mode cull_disabled;
uniform vec4 vari : source_color = vec4(0.93, 0.93, 0.9, 1.0);
uniform vec4 raidat : source_color = vec4(0.0);

void fragment() {
	float suu = UV2.x;
	float vaihe = UV.x * 4800.0;  // silmukkarivi 1,3 mm
	float silmukka = (0.5 + 0.5 * sin(vaihe)) * (1.0 - smoothstep(0.7, 2.2, fwidth(vaihe)));  // häviää kaukana (ei moiré-kuviota)
	float resori = 1.0 - smoothstep(0.045, 0.05, suu);
	vec3 c = vari.rgb * (1.0 - 0.07 * silmukka);
	// Kaksi raitaa resorissa.
	float r1 = smoothstep(0.011, 0.012, suu) * (1.0 - smoothstep(0.018, 0.019, suu));
	float r2 = smoothstep(0.025, 0.026, suu) * (1.0 - smoothstep(0.032, 0.033, suu));
	c = mix(c, raidat.rgb, max(r1, r2) * raidat.a);
	// Kärjen sauma ja hieman tummempi pohja sekä varjo resorin alareunassa.
	float sauma = exp(-pow((UV2.y - 0.012) / 0.0016, 2.0));
	c *= 1.0 - 0.14 * sauma;
	c *= 1.0 - 0.10 * exp(-pow((suu - 0.049) / 0.0025, 2.0));
	ALBEDO = c * (0.97 + 0.03 * resori);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	RIM = 0.25;
	RIM_TINT = 0.8;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
