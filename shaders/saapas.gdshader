shader_type spatial;
render_mode cull_disabled;
// Varrelliset jalkineet (scripts/perusvaate.gd): laji 0 = kumisaapas, 1 = nahkasaapas, 2 = maihari, 3 = kuukenkä.
// CUSTOM0 = lepoasennon paikka (m, +Y ylös, +Z eteen) ja osa (0 terä, 1 varsi, 2 sisäpuoli).
uniform vec4 vari : source_color = vec4(0.13, 0.3, 0.14, 1.0);
uniform vec4 pohja : source_color = vec4(0.86, 0.83, 0.74, 1.0);
uniform float karheus = 0.4;
uniform int laji = 0;
uniform float maa = 0.0;  // pohjan alin kohta
uniform float suu = 0.35;  // varren suun korkeus
varying vec4 rp;

void vertex() {
	rp = CUSTOM0;
}

float viiva(float d, float puoli) {
	return 1.0 - smoothstep(puoli, puoli + max(fwidth(d), 0.0004), abs(d));
}

void fragment() {
	vec3 c = vari.rgb;
	float r = karheus;
	float h = rp.y - maa;
	float ax = abs(rp.x);
	float ph = laji == 3 ? 0.03 : 0.021;  // pohjan paksuus
	if (laji == 0) {
		c = mix(c, c * 0.62, viiva(h - 0.034, 0.0022));  // terän reunavahvike
		c = mix(c, c * 1.25 + vec3(0.02), smoothstep(suu - 0.014, suu - 0.013, rp.y) * step(0.5, rp.w));  // suun kantti
		c = mix(c, c * 0.6, viiva(rp.y - suu + 0.015, 0.0012) * step(0.5, rp.w));
	} else if (laji == 1) {
		c = mix(c, c * 0.5, viiva(rp.y - suu + 0.012, 0.0008) * step(0.5, rp.w));
	} else if (laji == 2) {
		// Nauhat rinnalla: kaksi nyöririviä ristikkäin ja iltti niiden välissä.
		float w = 0.021;
		float x = (ax - 0.112) / w;
		if (rp.z > 0.02 && abs(x) < 1.0 && h > 0.075) {
			c *= 0.7;
			float s = fract((rp.y + rp.z * 0.0) / 0.018);
			float n1 = abs(s - (0.5 + 0.5 * x));
			float n2 = abs(s - (0.5 - 0.5 * x));
			c = mix(c, vec3(0.1, 0.095, 0.09), 1.0 - smoothstep(0.09, 0.14, min(n1, n2)));
		}
		c = mix(c, c * 0.5, viiva(abs(x) - 1.1, 0.05) * step(0.02, rp.z) * step(0.075, h));
	} else {
		float sauma = abs(fract((rp.y - 0.09) / 0.062 + 0.0) - 0.0);
		sauma = min(sauma, 1.0 - sauma);
		c = mix(c, c * 0.6, (1.0 - smoothstep(0.03, 0.09, sauma)) * step(0.5, rp.w));
		c = mix(c, vec3(0.1, 0.25, 0.75), smoothstep(suu - 0.03, suu - 0.029, rp.y) * step(0.5, rp.w));
	}
	if (rp.w < 0.5 && h < ph) {
		c = pohja.rgb * (0.8 + 0.2 * smoothstep(0.0, ph, h));
		r = 0.8;
	}
	if (rp.w > 1.5 || !FRONT_FACING) {
		c = vari.rgb * 0.25;
		r = 0.95;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = 0.45;
}
