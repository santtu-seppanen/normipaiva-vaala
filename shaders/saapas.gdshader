shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Varrelliset jalkineet (scripts/perusvaate.gd): laji 0 = kumisaapas, 1 = nahkasaapas, 2 = maihari, 3 = kuukenkä, 4 = lapikas (varsi vaaleampaa nahkaa, remmi ja solki,
// villasukan käänne suun päällä).
// CUSTOM0 = lepoasennon paikka (m, +Y ylös, +Z eteen) ja osa (0 terä, 1 varsi, 2 sisäpuoli, 3 villasukka).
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
	} else if (laji == 4) {
		float kul = atan(rp.z + 0.018, ax - 0.108);  // 0 = ulkosivu, +90 astetta = eteen
		float kaari = kul * 0.056;
		float lahi = 1.0 - smoothstep(0.0005, 0.0018, fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z));
		float rae = kg_vn(rp.xyz * 850.0) * 0.6 + kg_vn(rp.xyz * 380.0) * 0.4;
		float kulu = kg_vn(rp.xyz * 26.0);
		float korko = 0.00018 * rae * lahi;
		if (rp.w > 2.5) {
			// Harmaa villasukka, punaiset raidat ja neulesilmukat.
			vec2 g = vec2(kaari, rp.y) / vec2(0.0052, 0.0046);
			float sl = 1.0 - smoothstep(0.35, 1.0, max(fwidth(g.x), fwidth(g.y)));
			vec2 fr = fract(g) - 0.5;
			float vv = abs(fract(g.y + abs(fr.x) * 0.9) - 0.5) * 2.0;
			c = vec3(0.205, 0.200, 0.185) * (0.86 + 0.24 * kg_vn(rp.xyz * 210.0));
			float h2 = suu - rp.y;
			float rd = max(1.0 - smoothstep(0.0030, 0.0036, abs(h2 - 0.0130)), 1.0 - smoothstep(0.0030, 0.0036, abs(h2 - 0.0255)));
			c = mix(c, vec3(0.25, 0.020, 0.018), rd);
			c *= mix(0.84, 0.62 + 0.40 * smoothstep(0.0, 0.6, vv) * smoothstep(0.5, 0.36, abs(fr.x)), sl);
			korko = 0.0013 * smoothstep(0.0, 0.7, vv) * smoothstep(0.5, 0.3, abs(fr.x)) * sl;
			r = 0.97;
		} else {
			float varsi = step(0.5, rp.w);
			c = mix(vari.rgb * 0.58, vari.rgb, varsi);
			c *= 0.70 + 0.50 * kulu + 0.14 * (rae - 0.5) * lahi;
			// Hankauma kärjessä ja kannassa, lian tummentama alaosa.
			c = mix(c, c * 1.9 + vec3(0.015), smoothstep(0.55, 0.8, kg_vn(rp.xyz * 60.0)) * smoothstep(0.15, 0.20, rp.z) * (1.0 - varsi) * 0.6);
			c *= 0.72 + 0.28 * smoothstep(0.02, 0.075, h);
			r = karheus + 0.14 * kulu;
			if (varsi > 0.5) {
				// Takasauma, varren alareunan sauma, remmi ja messinkisolki ulkosivulla.
				float ts = (abs(abs(kul + 1.5708) - 0.0)) * 0.05;
				c = mix(c, c * 0.45, kg_viiva(ts, 0.0010) * step(rp.z, 0.0));
				c = mix(c, vari.rgb * 1.8, kg_tikki(ts - 0.0045, rp.y) * step(rp.z, 0.0));
				float ry = rp.y - (suu - 0.082) - 0.010 * sin(kul);
				float rm = abs(ry) - 0.0095;
				float remmi = 1.0 - smoothstep(-0.0004, 0.0004, rm);
				c = mix(c, c * 0.5, (1.0 - smoothstep(0.0, 0.004, rm)) * step(0.0, rm) * 0.6);
				c = mix(c, vari.rgb * 0.46 * (0.8 + 0.4 * rae), remmi);
				c = mix(c, vari.rgb * 1.7, kg_tikki(abs(ry) - 0.0068, kaari) * remmi);
				korko += 0.0022 * (1.0 - smoothstep(-0.0016, 0.0003, rm));
				vec2 sq = vec2(kaari - 0.012, ry);
				float sk = abs(kg_laatikko(sq, vec2(0.0125, 0.0125))) - 0.0019;
				sk = min(sk, max(abs(sq.y) - 0.0012, abs(sq.x - 0.002) - 0.0125));
				float so = 1.0 - smoothstep(-0.0003, 0.0004, sk);
				c = mix(c, vec3(0.62, 0.45, 0.19), so);
				METALLIC = 0.85 * so;
				r = mix(r, 0.32, so);
				korko += 0.0022 * (1.0 - smoothstep(-0.0018, 0.0004, sk));
				float rei = 1.0 - smoothstep(0.0012, 0.0017, length(vec2(abs(fract((kaari + 0.052) / 0.013) - 0.5) * 0.013, ry)));
				c = mix(c, vec3(0.02), rei * remmi * step(kaari, -0.008) * step(-0.05, kaari));
				// Nilkan rypyt.
				float ry2 = smoothstep(0.045, 0.07, h) * smoothstep(0.20, 0.12, h);
				korko += 0.0030 * ry2 * kg_vn(vec3(rp.x * 26.0, rp.y * 95.0, rp.z * 26.0));
			} else {
				c = mix(c, c * 0.45, kg_viiva(rp.z - 0.135 + 0.35 * abs(ax - 0.108), 0.0011) * smoothstep(0.02, 0.03, h));
				c = mix(c, vari.rgb * 1.5, kg_tikki(rp.z - 0.131 + 0.35 * abs(ax - 0.108), ax) * smoothstep(0.02, 0.03, h));
				c = mix(c, vari.rgb * 1.6, kg_tikki(h - ph - 0.0035, rp.z + ax) * 0.8);
			}
		}
		NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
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
	if ((rp.w > 1.5 && rp.w < 2.5) || !FRONT_FACING) {
		c = vari.rgb * 0.25;
		r = 0.95;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = 0.45;
}
