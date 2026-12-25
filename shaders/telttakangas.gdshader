shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/kangas.gdshaderinc"
// Puolijoukkueteltan kangas (scripts/sotilasteltta.gd): öljytty puuvillakangas, vuotien saumat kahdella tikkauksella, räystään vahvikenauha,
// haalistumat, vesirajat, noki huipussa ja lika helmassa. Sama aine käy ovikankaisiin, paikkoihin ja helman maalieveeseen.
// UV = kankaan koordinaatit (m; seinässä UV.y = korkeus, katossa jatkuu räystäästä lapetta ylös), UV2.x = etäisyys saumasta (m).
// Pistevärit ovat tietoa, ei väriä: r = laskoksen valo (0 pohja, 1 harja), g = noki, b = kosteus ja lika, a = vuodan sävy.
// Värit tulevat source_color-uniformeista ja kertoimista, joten erillistä sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform vec4 vari : source_color = vec4(0.355, 0.45, 0.30, 1.0);
uniform vec4 lika : source_color = vec4(0.16, 0.13, 0.09, 1.0);
uniform vec4 noki : source_color = vec4(0.07, 0.065, 0.055, 1.0);
uniform vec4 lanka : source_color = vec4(0.62, 0.62, 0.48, 1.0);
uniform float raystas = 1.05;   // räystään vahvikenauhan korkeus (UV.y), 0 = ei nauhaa
uniform float helma = 0.05;     // alareunan käänteen korkeus, 0 = ei käännettä

void fragment() {
	vec2 uv = UV;
	float px = fwidth(uv.x) + fwidth(uv.y);
	float lahella = 1.0 - smoothstep(0.0008, 0.0026, px);
	float keski = 1.0 - smoothstep(0.006, 0.02, px);
	float savy = COLOR.a;
	float iso = kg_vn(vec3(uv * vec2(1.1, 0.8), savy * 9.0));
	float hie = kg_vn(vec3(uv * vec2(8.0, 6.0), 3.0 + savy * 5.0));
	// Langat: pystyjuova (loimi) ja palttina lähietäisyydellä.
	float loimi = kg_vn(vec3(uv.x * 330.0, uv.y * 7.0, 1.0));
	float kude = sin(uv.x * 4400.0) * sin(uv.y * 4400.0);
	vec3 c = vari.rgb * (0.8 + 0.22 * iso + 0.1 * hie) * (0.9 + 0.16 * savy);
	c *= 1.0 + (0.12 * (loimi - 0.5) * keski) + 0.09 * kude * lahella;
	// Laskosten pohjat keräävät varjoa ja likaa, harjat ovat haalistuneet.
	c *= mix(0.62, 1.1, COLOR.r);
	// Kuivuneen veden rajat: tummempi reunaviiva läikän ympärillä.
	float laik = kg_vn(vec3(uv * vec2(2.3, 1.7), 11.0 + savy * 3.0));
	c *= 1.0 - 0.16 * smoothstep(0.62, 0.66, laik) * (1.0 - smoothstep(0.66, 0.74, laik)) - 0.05 * smoothstep(0.66, 0.7, laik);
	// Homepilkut kosteissa kohdissa.
	vec2 pu = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv;
	float piste = smoothstep(0.66, 0.92, 0.6 * kg_vn(vec3(pu * 190.0, 5.0)) + 0.4 * kg_vn(vec3(uv.yx * 83.0, 7.0))) * smoothstep(0.5, 0.78, laik) * keski;
	c = mix(c, lika.rgb, 0.4 * piste);
	// Sauma: kaksinkertainen kangas (2,6 cm), reunan varjo ja kaksi tikkausta.
	float d = abs(UV2.x);
	float w = max(fwidth(UV2.x), 0.0004);
	float nauha = 1.0 - smoothstep(0.013, 0.013 + w, d);
	c *= 1.0 - 0.17 * nauha;
	c *= 1.0 - 0.45 * kg_viiva(d - 0.0135, 0.0011);
	c = mix(c, lanka.rgb, 0.55 * kg_tikki(d - 0.0095, uv.y));
	float korko = 0.0011 * nauha + 0.0022 * hie;
	// Räystään vahvikenauha ja alareunan käänne vaakatikkauksineen.
	if (raystas > 0.0) {
		float ry = uv.y - raystas;
		float rn = 1.0 - smoothstep(0.028, 0.028 + fwidth(uv.y), abs(ry));
		c *= 1.0 - 0.14 * rn;
		c *= 1.0 - 0.4 * kg_viiva(abs(ry) - 0.0285, 0.0012);
		c = mix(c, lanka.rgb, 0.5 * kg_tikki(abs(ry) - 0.023, uv.x));
		korko += 0.001 * rn;
	}
	if (helma > 0.0) {
		c *= 1.0 - 0.3 * kg_viiva(uv.y - helma, 0.0012);
		c = mix(c, lanka.rgb, 0.45 * kg_tikki(uv.y - helma + 0.006, uv.x));
	}
	// Lika ja kosteus nousevat helmasta epätasaisena rintamana, noki huipusta ja piipun ympäriltä.
	float b = clamp(COLOR.b * (0.55 + 0.9 * kg_vn(vec3(uv * vec2(6.0, 9.0), 21.0))), 0.0, 1.0);
	c = mix(c, mix(c * 0.5, lika.rgb, 0.55), b * 0.85);
	float g = clamp(COLOR.g * (0.5 + 1.0 * kg_vn(vec3(uv * vec2(4.0, 3.0), 31.0))), 0.0, 1.0);
	c = mix(c, noki.rgb, g * 0.85);
	NORMAL = kg_kohouma(NORMAL, VERTEX, korko * keski);
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
