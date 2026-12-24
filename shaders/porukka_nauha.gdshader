shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Nauhat ja neuleet, joilla on UV metreinä (scripts/porukan_varusteet.gd): laji 0 = jesari (ilmastointiteippi: hopeanharmaa
// muovi, kudoksen ruudukko, rypyt ja repäisty reuna), 1 = neule (puseron hiha, mailansuojus, villasukan varsi; UV.x
// ympäri, UV.y pituus), 2 = kudottu nailonhihna, 3 = puuvillapyyhe raitoineen.
uniform int laji = 0;
uniform vec4 vari : source_color = vec4(0.56, 0.58, 0.6, 1.0);
uniform vec4 raita : source_color = vec4(0.1, 0.32, 0.2, 1.0);
uniform vec4 raidat = vec4(0.0);  // neule ja pyyhe: raidan jakso (m), raidan leveys (m), alku (m), loppu (m); jakso 0 = ei raitoja
uniform float silmukka = 0.0052;  // neuleen silmukan leveys (m)

void fragment() {
	vec3 c = vari.rgb;
	float korko = 0.0;
	float r = 0.9;
	float m = 0.0;
	if (laji == 0) {
		float l = 1.0 - smoothstep(0.0003, 0.0011, fwidth(UV.x) + fwidth(UV.y));
		vec2 g = abs(fract(UV / vec2(0.0019, 0.0026)) - 0.5);
		float kudos = smoothstep(0.30, 0.48, max(g.x, g.y));
		float ryppy = kg_vn(vec3(UV.x * 55.0, UV.y * 150.0, 1.0)) - 0.5;
		float pitka = kg_vn(vec3(UV.x * 420.0, UV.y * 16.0, 4.0)) - 0.5;
		c *= 0.90 + 0.16 * kg_vn(vec3(UV * 34.0, 2.0)) + 0.10 * kudos * l + 0.25 * ryppy;
		c = mix(c, c * 0.62, smoothstep(0.64, 0.86, kg_vn(vec3(UV * 60.0, 7.0))) * 0.6);  // lika
		korko = 0.00016 * kudos * l + 0.0011 * ryppy + 0.0007 * pitka;
		r = 0.42 + 0.2 * kg_vn(vec3(UV * 80.0, 3.0));
		m = 0.35;
	} else if (laji == 1) {
		// Sileä neule: V-silmukat pystyriveissä.
		vec2 s = UV / vec2(silmukka, silmukka * 0.72);
		float l = 1.0 - smoothstep(0.25, 0.8, max(fwidth(s.x), fwidth(s.y)));
		float x = fract(s.x) - 0.5;
		float y = fract(s.y + abs(x) * 1.25) - 0.5;
		float lanka = (1.0 - smoothstep(0.16, 0.5, abs(y))) * (1.0 - smoothstep(0.30, 0.5, abs(x)) * 0.7) * smoothstep(0.0, 0.10, abs(x) + 0.03);
		if (raidat.x > 0.0 && UV.y > raidat.z && UV.y < raidat.w && mod(floor(s.y + abs(x) * 1.25) * silmukka * 0.72 - raidat.z, raidat.x) < raidat.y) {
			c = raita.rgb;
		}
		c *= mix(0.84, 0.52 + 0.56 * lanka, l) * (0.9 + 0.2 * kg_vn(vec3(UV * 90.0, 1.0)));
		korko = 0.0013 * lanka * l;
		r = 0.98;
	} else if (laji == 2) {
		float l = 1.0 - smoothstep(0.3, 1.0, fwidth(UV.y) / 0.0017);
		float k = sin((UV.y + abs(UV.x) * 0.9) * 6.28318 / 0.0034);
		c *= 0.86 + 0.18 * k * l + 0.12 * kg_vn(vec3(UV * 70.0, 1.0));
		korko = 0.00022 * k * l;
		r = 0.75;
	} else {
		float l = 1.0 - smoothstep(0.0005, 0.0016, fwidth(UV.x) + fwidth(UV.y));
		float nukka = kg_vn(vec3(UV * 900.0, 1.0));
		if (raidat.x > 0.0 && UV.y > raidat.z && UV.y < raidat.w && mod(UV.y - raidat.z, raidat.x) < raidat.y) {
			c = raita.rgb;
		}
		c *= 0.88 + 0.2 * nukka * l + 0.05 * kg_vn(vec3(UV * 25.0, 1.0));
		korko = 0.0007 * nukka * l;
		r = 1.0;
	}
	NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = laji == 0 ? 0.5 : 0.15;
}
