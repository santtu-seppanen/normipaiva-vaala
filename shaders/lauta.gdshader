shader_type spatial;
// Puun syyt kappaleen omassa avaruudessa: juovat kulkevat akselin suuntaan. maali = 1: maalattu lauta, jossa syyt vain
// häivähtävät. Syyt tulevat valokuvasta (pinnat.gdshaderinc): yksi kuvahaku, ennen viisi laskettua kohinaa.

#include "res://shaders/pinnat.gdshaderinc"

uniform vec3 vari : source_color = vec3(0.5, 0.36, 0.22);
uniform vec3 akseli = vec3(0.0, 0.0, 1.0);
uniform float maali = 0.0;
uniform float karheus = 0.75;
uniform float siemen = 0.0;  // eri laudoille eri kohta kuviosta
uniform float monta = 0.0;  // 1 = MultiMesh-lankut: joka lankulla oma kuvio ja sävy (ponkkari.gd)
varying vec3 p;
varying flat float savy;

void vertex() {
	float id = float(INSTANCE_ID) * monta;
	p = VERTEX + (siemen + id * 1.7) * vec3(1.37, 2.11, 0.73);
	savy = 1.0 + monta * (fract(id * 0.618) - 0.5) * 0.3;
}

void fragment() {
	float pit = dot(p, akseli);
	// Poikkisuunta yhtenä lukuna: kaksi akselia vastaan kohtisuoraa suuntaa summataan, joten laudan leveä pinta ja kapea reuna
	// saavat kumpikin omat syynsä.
	vec3 e1 = normalize(cross(akseli, abs(akseli.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 e2 = cross(akseli, e1);
	float poikki = dot(p, e1) + dot(p, e2) * 0.83;
	vec4 k = texture(pinta_tex, vec2(poikki * 1.7 + siemen * 0.37, pit * 0.7 + siemen * 0.23));
	ALBEDO = vari * mix(pinta_kerroin(k.r, 0.8), pinta_kerroin(k.a, 0.4), maali) * 0.95 * savy;
	ROUGHNESS = karheus;
}
