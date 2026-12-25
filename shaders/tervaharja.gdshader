shader_type spatial;
render_mode cull_disabled;
// Tervaharjan karvat (tervavalineet.gd): valkofiiberitupot taipuvat vetoa vastaan ja painuvat seinän muotoon. COLOR.r = kohta
// karvassa (0 tyvi, 1 kärki), COLOR.g = tupon sävy. etaisyys = seinä harjan leveydellä tyvestä mitattuna (m).

uniform vec3 taipuma = vec3(0.0);  // kärjen siirto harjan omassa kehyksessä (m)
uniform float etaisyys[9];
uniform float pituus = 0.062;
uniform float leveys = 0.16;
uniform float terva : hint_range(0.0, 1.0) = 0.0;  // kuorma: karvat mustuvat ja kiiltävät kärjestä ylöspäin

varying float kohta;
varying float savy;

void vertex() {
	kohta = COLOR.r;
	savy = COLOR.g;
	float u = clamp(VERTEX.x / leveys + 0.5, 0.0, 1.0) * 8.0;
	int i = int(min(floor(u), 7.0));
	float vapaa = mix(etaisyys[i], etaisyys[i + 1], u - float(i));
	float t = pow(kohta, 1.7);
	float lyhyt = clamp(vapaa / pituus, 0.35, 1.0);
	VERTEX.y *= mix(1.0, lyhyt, kohta);
	// Painettu karva levenee sivuille sen verran kuin se lyhenee.
	float levio = (1.0 - lyhyt) * pituus * 0.55 * t;
	VERTEX.z += sign(VERTEX.z + (savy - 0.5) * 0.004) * levio;
	VERTEX.xz += taipuma.xz * t;
}

void fragment() {
	vec3 kuitu = mix(vec3(0.78, 0.73, 0.6), vec3(0.6, 0.53, 0.4), savy);
	// Käytetty harja: tyvessäkin vanhaa tervaa, kärjestä ylöspäin märkää.
	float vanha = 0.12 + 0.55 * smoothstep(0.25, 0.95, kohta + (savy - 0.5) * 0.5);
	float marka = smoothstep(1.02 - terva * 1.25, 1.12 - terva * 0.9, kohta + (savy - 0.5) * 0.25);
	vec3 c = mix(kuitu, vec3(0.2, 0.11, 0.05), vanha);
	c = mix(c, vec3(0.035, 0.018, 0.01), marka);
	ALBEDO = c * (0.75 + 0.5 * savy) * mix(0.55, 1.0, smoothstep(0.0, 0.35, kohta));  // tyvi varjossa
	ROUGHNESS = mix(0.95, 0.42, marka);
	SPECULAR = mix(0.08, 0.32, marka);
}
