shader_type spatial;
// Pystylaudoitus yhtenä tasaisena pintana: laudan raja ja sävy lasketaan kappaleen omasta avaruudesta. Rako piirtyy sen mukaan,
// kuinka suuren osan kuvapisteestä se peittää, joten se haalistuu kaukana tasaisesti. Erillisten lautojen kapeat kyljet
// piirtyivät alle kuvapisteen levyisinä mustana katkoviivana (torikioski.gd). Seinän suunta tulee normaalista: x- tai z-seinä.
uniform vec3 vari : source_color = vec3(0.36, 0.085, 0.05);
uniform float leveys = 0.11;  // laudan leveys (m)
uniform float rako = 0.006;  // raon leveys (m)
uniform float karheus = 0.92;
uniform vec3 poikki = vec3(0.0);  // muu kuin nolla = kaistojen poikkisuunta itse, molemmat puolet samoin (katon huopakaistat)
varying vec3 p;
varying flat float x_seina;

float hajonta(float v) {
	return fract(sin(v * 127.1) * 43758.5453);
}

float kohina(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	float a = i.x + i.y * 57.0;
	return mix(mix(hajonta(a), hajonta(a + 1.0), f.x), mix(hajonta(a + 57.0), hajonta(a + 58.0), f.x), f.y);
}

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
	float savy = mix(0.88, 1.08, hajonta(lauta + 3.0 + x_seina * 41.0));
	float lahella = 1.0 - smoothstep(3.0, 10.0, length(VERTEX));
	float syy = mix(0.5, kohina(vec2(s * 260.0, p.y * 5.0 + lauta * 7.0)), lahella);
	ALBEDO = vari * savy * mix(0.90, 1.08, syy) * mix(1.0, 0.28, peitto);
	ROUGHNESS = karheus;
}
