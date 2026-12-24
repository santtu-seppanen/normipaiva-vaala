shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Laavun porukan varusteiden pinnat (scripts/porukan_varusteet.gd): kuvio lasketaan esineen omasta avaruudesta (m), joten
// kaarevat mallit (muoto.gd) eivät tarvitse UV-karttaa. laji: 0 visakoivu, 1 kulunut nahka, 2 kanvaasi, 3 nokinen pelti,
// 4 tuohi, 5 emali, 6 tweed (kalanruoto), 7 kulunut huopa, 8 metson sulka, 9 ruutupaperi (käsin piirretty kartta),
// 10 kivi, 11 kaarna, 12 sahattu pää (raja = pölkyn säde).
uniform int laji = 0;
uniform vec4 vari : source_color = vec4(0.62, 0.42, 0.24, 1.0);
uniform vec4 vari2 : source_color = vec4(0.3, 0.16, 0.07, 1.0);
uniform float karheus = 0.5;
uniform float raja = 0.0;  // nokinen pelti: noen yläraja (y), emali: reunuksen alaraja
varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 c = vari.rgb;
	float r = karheus;
	float korko = 0.0;
	float lahella = 1.0 - smoothstep(0.0004, 0.0014, fwidth(op.x) + fwidth(op.y) + fwidth(op.z));
	if (laji == 0) {
		// Visa: aaltoilevat vuosirenkaat ja tummat visakuviot, joissa syyt kiertyvät.
		vec3 q = op * 46.0;
		float w = kg_vn(q * 0.9) * 2.4 + kg_vn(q * 2.7) * 0.9;
		float syy = 0.5 + 0.5 * sin((op.x * 0.8 + op.y * 1.5 + op.z * 0.5) * 620.0 + w * 5.5);
		float visa = smoothstep(0.60, 0.80, kg_vn(op * 130.0 + vec3(3.0, 7.0, 1.0))) * smoothstep(0.35, 0.62, kg_vn(q * 0.7 + 9.0));
		c = mix(vari.rgb, vari2.rgb, 0.42 * syy * (0.55 + 0.45 * kg_vn(q)) + 0.10 * kg_vn(op * vec3(900.0, 160.0, 900.0)) * lahella);
		c = mix(c, vari2.rgb * 0.6, visa * 0.75);
		korko = -0.00025 * visa * lahella;
	} else if (laji == 1) {
		// Nahka: rakeet, kulumat ja öljyn tummentamat kohdat.
		float iso = kg_vn(op * 38.0);
		float rae = kg_vn(op * 900.0) * 0.6 + kg_vn(op * 420.0) * 0.4;
		c *= 0.74 + 0.42 * iso + 0.16 * (rae - 0.5) * lahella;
		c = mix(c, vari2.rgb, smoothstep(0.62, 0.86, kg_vn(op * 24.0 + 5.0)) * 0.55);
		r = karheus + 0.18 * iso;
		korko = 0.00022 * rae * lahella;
	} else if (laji == 2) {
		// Kanvaasi: palttinasidos, haalistumat ja tahrat.
		float kude = sin(op.x * 5200.0) * sin(op.y * 5200.0 + op.z * 5200.0);
		c *= 0.86 + 0.22 * kg_vn(op * 17.0) + 0.09 * kude * lahella;
		c = mix(c, vari2.rgb, smoothstep(0.60, 0.84, kg_vn(op * 11.0 + 2.0)) * 0.5);
		korko = 0.0045 * kg_vn(op * vec3(24.0, 40.0, 24.0)) + 0.00015 * kude * lahella;
	} else if (laji == 3) {
		// Noki: musta alhaalta, ylempänä pelti paistaa kulumien läpi.
		float nk = 1.0 - smoothstep(raja - 0.035, raja + 0.045, op.y + 0.045 * (kg_vn(op * 36.0) - 0.5));
		float naarmu = smoothstep(0.72, 0.8, kg_vn(vec3(op.x * 60.0, op.y * 900.0, op.z * 60.0))) * lahella;
		c = mix(vari.rgb * (0.85 + 0.25 * naarmu), vari2.rgb * (0.7 + 0.6 * kg_vn(op * 90.0)), nk);
		METALLIC = 0.85 * (1.0 - nk);
		r = mix(karheus, 0.95, nk);
	} else if (laji == 4) {
		// Tuohi: vaaleat ja ruskeat kerrokset ja vaakajuovat (ilmahuokoset).
		c = mix(vari.rgb, vari2.rgb, 0.5 * kg_vn(op * 210.0) + 0.3 * step(0.5, fract(op.z * 900.0)));
	} else if (laji == 6) {
		// Tweed: kalanruotosidos, värilliset nupukat ja lätsän kahdeksan kiilan saumat. Kukin kiila on leikattu suorasta kankaasta:
		// q.y kulkee napista reunaan pintaa pitkin ja q.x kiilan poikki (reunan alapuolella säde lyhenee, joten merkki vaihtuu).
		float kii = (floor(atan(op.x, -op.z) / 0.7853982) + 0.5) * 0.7853982;
		vec2 q = vec2(op.x * cos(kii) + op.z * sin(kii), (op.x * sin(kii) - op.z * cos(kii)) * (on.y > 0.0 ? 1.0 : -1.0) - op.y);
		if (op.y < 0.0012) {
			q = vec2(op.x, op.z);  // lippa
		}
		float raita = floor(q.x / 0.0085);
		float ruoto = fract(q.y / 0.0030 + (mod(raita, 2.0) < 0.5 ? 1.0 : -1.0) * q.x / 0.0030);
		float lahi = 1.0 - smoothstep(0.3, 0.9, fwidth(q.y) / 0.0030);
		float k = mix(0.5, smoothstep(0.2, 0.5, abs(ruoto - 0.5) * 2.0), lahi);
		c = mix(vari.rgb, vari2.rgb, 0.22 + 0.56 * k);
		c *= 0.86 + 0.26 * kg_vn(op * 260.0);
		float nupu = kg_vn(op * 420.0 + 3.0);
		c = mix(c, vec3(0.24, 0.085, 0.04), smoothstep(0.78, 0.86, nupu) * 0.7 * lahi);
		c = mix(c, vec3(0.40, 0.35, 0.21), smoothstep(0.80, 0.88, kg_vn(op * 390.0 + 11.0)) * 0.6 * lahi);
		if (op.y > raja) {
			float a = atan(op.x, -op.z) / 0.7853982;
			float sm = abs(fract(a) - 0.5);
			sm = (0.5 - sm) * 0.7854 * length(op.xz);
			c = mix(c, c * 0.42, kg_viiva(sm, 0.0009) * step(0.006, length(op.xz)));
			korko -= 0.0012 * (1.0 - smoothstep(0.0, 0.0035, sm)) * step(0.006, length(op.xz));
		}
		korko += 0.00035 * k * lahi + 0.0012 * kg_vn(op * vec3(60.0, 40.0, 60.0));
	} else if (laji == 7) {
		// Huopa: haalistunut yläpinta, hikiraja nauhan yllä ja nuhjaantuneet kohdat.
		float n1 = kg_vn(op * 22.0);
		c *= 0.78 + 0.34 * n1 + 0.16 * (kg_vn(op * 700.0) - 0.5) * lahella;
		c = mix(c, vari2.rgb, smoothstep(0.55, 0.85, kg_vn(op * 13.0 + 4.0)) * 0.6);
		c *= 1.0 - 0.38 * (1.0 - smoothstep(raja, raja + 0.012 + 0.008 * n1, op.y)) * step(0.0, op.y);
		c = mix(c, c * 1.45, smoothstep(0.055, 0.10, op.y) * 0.5);
		korko = 0.0011 * n1 + 0.00025 * kg_vn(op * 520.0) * lahella;
	} else if (laji == 8) {
		// Sulka: ruoto keskellä, vinot haituvat ja vaaleat poikkiraidat (UV: x = -1..1 leveys, y = 0..1 pituus).
		float hai = 0.5 + 0.5 * sin((UV.y * 150.0 - abs(UV.x) * 14.0) * 3.0);
		float juova = smoothstep(0.42, 0.50, abs(fract(UV.y * 5.0 - abs(UV.x) * 0.35) - 0.5) * 2.0);
		c = mix(vari2.rgb, vari.rgb, juova) * (0.80 + 0.30 * hai);
		c = mix(c, vec3(0.62, 0.55, 0.42), 1.0 - smoothstep(0.05, 0.10, abs(UV.x)));
	} else if (laji == 9) {
		// Ruutupaperi: sininen ruudukko, lyijykynällä piirretty joki, reitti ja rasti (UV metreinä).
		vec2 g = abs(fract(UV / 0.005) - 0.5) * 0.005;
		c = vari.rgb * (0.94 + 0.08 * kg_vn(vec3(UV * 90.0, 1.0)));
		c = mix(c, vec3(0.42, 0.56, 0.74), (1.0 - smoothstep(0.0001, 0.0004, 0.0025 - max(g.x, g.y))) * 0.55);
		float joki = abs(UV.x - 0.030 - 0.008 * sin(UV.y * 95.0));
		c = mix(c, vec3(0.16, 0.17, 0.19), kg_viiva(joki - 0.0026, 0.0004) * 0.85);
		float reitti = abs(UV.y - 0.020 - 0.35 * UV.x - 0.003 * sin(UV.x * 260.0));
		c = mix(c, vec3(0.62, 0.10, 0.06), kg_viiva(reitti, 0.0005) * step(0.4, fract(UV.x * 190.0)));
		c = mix(c, c * 0.8, kg_viiva(UV.x - 0.028, 0.0004));  // taite
	} else if (laji == 10) {
		// Kivi: rakeita, jäkälää ja nokea.
		c *= 0.72 + 0.40 * kg_vn(op * 26.0) + 0.30 * (kg_vn(op * 240.0) - 0.5);
		c = mix(c, vari2.rgb, smoothstep(0.55, 0.8, kg_vn(op * 48.0 + 6.0)) * 0.6);
		c = mix(c, vec3(0.36, 0.38, 0.27), smoothstep(0.70, 0.78, kg_vn(op * 34.0 + 21.0)) * 0.5);
		korko = 0.0035 * kg_vn(op * 60.0) + 0.0008 * kg_vn(op * 320.0) * lahella;
	} else if (laji == 11) {
		// Kaarna: pystyuurteet ja lohkeamat.
		float a = atan(op.x, op.z);
		float u = kg_vn(vec3(sin(a) * 9.0, op.y * 7.0, cos(a) * 9.0) + 2.0);
		float uurre = kg_vn(vec3(sin(a) * 34.0, op.y * 9.0, cos(a) * 34.0) + u * 1.5);
		c = mix(vari2.rgb, vari.rgb, smoothstep(0.30, 0.62, uurre)) * (0.75 + 0.45 * kg_vn(op * 130.0));
		c = mix(c, vari.rgb * 1.5, smoothstep(0.70, 0.86, uurre) * 0.45);
		korko = 0.009 * smoothstep(0.25, 0.65, uurre) + 0.0012 * kg_vn(op * 160.0);
	} else if (laji == 12) {
		// Sahattu pää: vuosirenkaat, säteittäiset halkeamat ja kirveen jäljet.
		float d = length(op.xz + 0.012 * vec2(kg_vn(op * 9.0) - 0.5, kg_vn(op * 9.0 + 5.0) - 0.5));
		float rengas = 0.5 + 0.5 * sin(d * 1150.0 + kg_vn(op * 20.0) * 3.0);
		c = mix(vari.rgb, vari2.rgb, 0.34 * rengas * (1.0 - smoothstep(0.0006, 0.0025, fwidth(d))) + 0.30 * (1.0 - smoothstep(0.02, 0.09, d)));
		float a = atan(op.x, op.z);
		float halk = abs(sin(a * 3.5 + 0.8 * kg_vn(op * 14.0))) * d;
		c = mix(c, vec3(0.10, 0.07, 0.045), (1.0 - smoothstep(0.0008, 0.0022, halk)) * smoothstep(0.015, 0.05, d) * 0.8);
		vec2 q = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * op.xz;
		float isku = kg_viiva(fract(q.x * 34.0 + kg_vn(vec3(floor(q.x * 34.0), 1.0, 3.0))) / 34.0 - 0.014, 0.0011) * step(0.45, kg_vn(vec3(floor(q.x * 34.0) * 1.7, q.y * 11.0, 4.0)));
		c = mix(c, vari2.rgb * 0.55, isku * 0.75);
		c = mix(c, vec3(0.20, 0.145, 0.10), smoothstep(raja * 0.915, raja * 0.945, length(op.xz)));
		c *= 0.80 + 0.32 * kg_vn(op * 30.0);
		korko = -0.0016 * isku;
	} else {
		// Emali: valkoinen, sininen reunus ja muutama lohkeama, josta näkyy musta pelti.
		c = mix(c, vari2.rgb, smoothstep(raja - 0.0004, raja + 0.0004, op.y));
		c = mix(c, vec3(0.06, 0.05, 0.05), smoothstep(0.80, 0.83, kg_vn(op * 95.0 + 4.0)));
	}
	if (korko != 0.0) {
		NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	SPECULAR = laji == 5 ? 0.6 : 0.35;
}
