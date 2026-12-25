shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/kangas.gdshaderinc"
// Puolijoukkueteltan lattia (scripts/sotilasteltta.gd): tallattu metsänpohja. Kankaan laidoilla sammalta ja karikketta, kulkureitillä
// ovelta kaminalle paljasta multaa ja hiekkaa, kaminan alla palanut kehä ja tuhkaa. Kuvio lasketaan paikasta (m, origo keskisalossa).
// Värit ovat source_color-uniformeja, joten erillistä sRGB-muunnosta ei tarvita (docs/kehitys.md).

uniform vec4 multa : source_color = vec4(0.27, 0.205, 0.14, 1.0);
uniform vec4 hiekka : source_color = vec4(0.46, 0.38, 0.27, 1.0);
uniform vec4 sammal : source_color = vec4(0.22, 0.29, 0.12, 1.0);
uniform vec4 neulanen : source_color = vec4(0.50, 0.33, 0.17, 1.0);
uniform vec4 palanut : source_color = vec4(0.055, 0.05, 0.045, 1.0);
uniform vec4 tuhka : source_color = vec4(0.50, 0.48, 0.45, 1.0);
uniform vec2 kamina = vec2(0.0, 0.36);
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

// Karikkeen neulaset ja korret: ruudussa yksi lyhyt viiva satunnaisessa suunnassa.
float neulaset(vec2 p, float solu, float s) {
	vec2 q = p / solu + s * 7.3;
	vec2 id = floor(q);
	float r1 = kg_h(vec3(id, s));
	float r2 = kg_h(vec3(id, s + 4.0));
	vec2 f = (fract(q) - 0.5 - (vec2(r1, r2) - 0.5) * 0.3) * solu;
	float a = r1 * 6.2832;
	vec2 g = vec2(f.x * cos(a) + f.y * sin(a), -f.x * sin(a) + f.y * cos(a));
	g.y += g.x * g.x * (r2 - 0.5) * 14.0;
	return kg_viiva(g.y, 0.0007) * (1.0 - smoothstep(solu * 0.3, solu * 0.36, abs(g.x))) * step(0.3, r2);
}

void fragment() {
	vec2 p = lp.xz;
	float px = fwidth(p.x) + fwidth(p.y);
	float lahella = 1.0 - smoothstep(0.002, 0.008, px);
	float r = length(p);
	float iso = kg_vn(vec3(p * 2.1, 2.0));
	float hie = kg_vn(vec3(p * 17.0, 5.0));
	float rae = kg_vn(vec3(p * 160.0, 7.0));
	vec3 c = multa.rgb * (0.72 + 0.35 * iso + 0.3 * (hie - 0.5)) * (1.0 + 0.35 * (rae - 0.5) * lahella);
	// Kulkureitti ovelta kaminalle: kuivaa hiekkaa, kengän painaumia.
	float polku = (1.0 - smoothstep(0.35, 0.95, abs(p.x + 0.05) + 0.25 * (iso - 0.5))) * smoothstep(-0.3, 0.6, p.y);
	c = mix(c, hiekka.rgb * (0.7 + 0.4 * hie) * (1.0 + 0.4 * (rae - 0.5) * lahella), clamp(polku * (0.35 + 0.6 * iso), 0.0, 0.85));
	// Sammal laidoilla ja polun ulkopuolella.
	float laita = smoothstep(1.0, 2.1, r + 0.6 * (iso - 0.5)) * (1.0 - polku);
	float s = laita * smoothstep(0.35, 0.6, kg_vn(vec3(p * 5.0, 9.0)));
	c = mix(c, sammal.rgb * (0.55 + 0.8 * kg_vn(vec3(p * 70.0, 11.0))), s * 0.85);
	// Neulaset ja korret: kolme tiheyttä, vähemmän polulla.
	float n = max(neulaset(p, 0.030, 1.0), max(neulaset(p, 0.043, 2.0), neulaset(p + 3.1, 0.036, 3.0)));
	c = mix(c, neulanen.rgb * (0.7 + 0.5 * hie), n * (0.8 - 0.45 * polku) * (1.0 - smoothstep(0.004, 0.012, px)));
	// Kaminan alla palanut kehä, tuhkaa luukun ja venttiilin puolella.
	float kd = length(p - kamina) + 0.10 * (hie - 0.5) + 0.12 * (iso - 0.5);
	c = mix(c, palanut.rgb * (0.7 + 0.7 * hie), 0.88 * (1.0 - smoothstep(0.24, 0.46, kd)));
	float td = length((p - kamina - vec2(0.02, 0.27)) * vec2(1.0, 1.25)) + 0.08 * (hie - 0.5);
	c = mix(c, tuhka.rgb * (0.6 + 0.6 * rae), 0.6 * (1.0 - smoothstep(0.05, 0.17, td)));
	// Seinän vierustan hämärä.
	c *= 1.0 - 0.45 * smoothstep(2.05, 2.5, r);
	NORMAL = kg_kohouma(NORMAL, VERTEX, (0.010 * hie + 0.0016 * rae + 0.004 * s) * lahella);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
