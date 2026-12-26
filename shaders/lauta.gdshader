shader_type spatial;
// Puun syyt kappaleen omassa avaruudessa: juovat kulkevat akselin suuntaan. maali = 1: maalattu lauta, jossa syyt vain
// häivähtävät. Käyttö: soutuvene.gd.
uniform vec3 vari : source_color = vec3(0.5, 0.36, 0.22);
uniform vec3 akseli = vec3(0.0, 0.0, 1.0);
uniform float maali = 0.0;
uniform float karheus = 0.75;
uniform float siemen = 0.0;  // eri laudoille eri kohta kuviosta
uniform float monta = 0.0;  // 1 = MultiMesh-lankut: joka lankulla oma kuvio ja sävy (ponkkari.gd)
varying vec3 p;
varying flat float savy;

float hajonta(vec3 v) {
	return fract(sin(dot(v, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float kohina(vec3 v) {
	vec3 i = floor(v);
	vec3 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hajonta(i), hajonta(i + vec3(1, 0, 0)), f.x), mix(hajonta(i + vec3(0, 1, 0)), hajonta(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hajonta(i + vec3(0, 0, 1)), hajonta(i + vec3(1, 0, 1)), f.x), mix(hajonta(i + vec3(0, 1, 1)), hajonta(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	float id = float(INSTANCE_ID) * monta;
	p = VERTEX + (siemen + id * 1.7) * vec3(1.37, 2.11, 0.73);
	savy = 1.0 + monta * (fract(id * 0.618) - 0.5) * 0.3;
}

void fragment() {
	float pit = dot(p, akseli);
	vec3 poikki = p - akseli * pit;
	float syy = kohina(poikki * 160.0 + akseli * pit * 5.0) * 0.6 + kohina(poikki * 55.0 + akseli * pit * 1.7) * 0.4;
	float laikku = kohina(p * 6.0);
	// Kaukana syyt sulautuvat keskiarvoon, ettei pinta välky.
	float lahella = 1.0 - smoothstep(4.0, 14.0, length(VERTEX));
	syy = mix(0.5, syy, lahella);
	vec3 puu = vari * mix(0.66, 1.2, syy) * mix(0.88, 1.08, laikku);
	vec3 maalattu = vari * mix(0.95, 1.04, syy) * mix(0.92, 1.05, laikku);
	ALBEDO = mix(puu, maalattu, maali) * savy;
	ROUGHNESS = karheus;
}
