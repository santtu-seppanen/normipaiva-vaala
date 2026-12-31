shader_type spatial;
// Pystylaudoitus yhtenä tasaisena pintana: laudan raja ja sävy lasketaan kappaleen omasta avaruudesta. Rako piirtyy sen mukaan,
// kuinka suuren osan kuvapisteestä se peittää, joten se haalistuu kaukana tasaisesti. Erillisten lautojen kapeat kyljet
// piirtyivät alle kuvapisteen levyisinä mustana katkoviivana (torikioski.gd). Seinän suunta tulee normaalista: x- tai z-seinä.
#include "res://shaders/pinnat.gdshaderinc"

uniform vec3 vari : source_color = vec3(0.36, 0.085, 0.05);
uniform float leveys = 0.11;  // laudan leveys (m)
uniform float rako = 0.006;  // raon leveys (m)
uniform float karheus = 0.92;
uniform vec3 poikki = vec3(0.0);  // muu kuin nolla = kaistojen poikkisuunta itse, molemmat puolet samoin (katon huopakaistat)
varying vec3 p;
varying flat float x_seina;

// Rakojen yhteinen leveys nollasta kohtaan s.
float rakoja(float s) {
	return floor(s / leveys) * rako + min(fract(s / leveys) * leveys, rako);
}

void vertex() {
	p = VERTEX;
	x_seina = step(abs(NORMAL.x), abs(NORMAL.z));
}

void fragment() {
	float s = dot(poikki, poikki) > 0.0 ? dot(abs(p), poikki) : mix(p.z, p.x, x_seina);
	float w = max(fwidth(s), 0.0004);
	float peitto = clamp((rakoja(s + 0.5 * w) - rakoja(s - 0.5 * w)) / w, 0.0, 1.0);
	float lauta = floor(s / leveys);
	float savy = mix(0.88, 1.08, pinta_haja(vec2(lauta + 3.0, x_seina * 41.0)));
	float syy = texture(pinta_tex, vec2(s * 1.3 + pinta_haja(vec2(lauta, 7.0)), p.y * 0.6 + lauta * 0.37)).r;
	ALBEDO = vari * savy * pinta_kerroin(syy, 0.6) * mix(1.0, 0.28, peitto);
	ROUGHNESS = karheus;
}
