shader_type spatial;
// Riistan turkki ja höyhenpuku (scripts/riista.gd): väri verkon pisteväreistä (sRGB). COLOR.a = 1: karva tai sileä höyhen,
// alle 1: höyhenten tummat reunat riveinä (0 = selvimmät). UV2.x = 1: karva pystyyn (kaula, jalat, korvat), 0: vaakaan. Kuviot häipyvät, kun ne ovat alle pikselin kokoisia.
render_mode cull_disabled;
uniform float karva = 1.0;     // karvan tai höyhenen säikeiden voimakkuus
uniform float ruutu = 0.022;   // m, höyhenen koko
uniform float mitta = 1.0;     // karvakuvion tiheys (hirvellä harvempi)
varying vec3 p;
varying vec3 pn;

float arpa(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float kohina(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(arpa(i), arpa(i + vec2(1.0, 0.0)), f.x), mix(arpa(i + vec2(0.0, 1.0)), arpa(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	p = VERTEX;
	pn = NORMAL;
}

void fragment() {
	// Pinnan koordinaatit: pitkin eläintä (z ja kaulassa y) ja poikittain.
	vec3 an = abs(normalize(pn));
	vec2 q = an.y > 0.75 ? vec2(p.x, p.z) : vec2(p.y, p.z);
	float px = length(fwidth(p));
	// MSAA laskee värin myös kolmion ulkopuolella: jyrkässä väriliukumassa se menee alle nollan, ja pow antaisi NaN:n (hehku).
	vec3 c = clamp(COLOR.rgb, 0.0, 1.0);
	float sileys = clamp(COLOR.a, 0.0, 1.0);
	vec2 qv = q * mitta;
	vec2 qp = vec2(an.z > an.x ? p.x : p.z, p.y) * mitta;
	float saie = mix(kohina(qv * vec2(520.0, 90.0)) * 0.6 + kohina(qv * vec2(230.0, 45.0)) * 0.4,
		kohina(qp * vec2(520.0, 90.0)) * 0.6 + kohina(qp * vec2(230.0, 45.0)) * 0.4, UV2.x);
	c *= 1.0 + (saie - 0.5) * 0.55 * karva * (1.0 - smoothstep(0.002, 0.007, px * mitta));
	c *= 1.0 + (kohina(qv * vec2(38.0, 26.0)) - 0.5) * 0.22 * karva;
	// Höyhenrivit: limittäiset kaaret, reuna tummempi ja tyvi vaaleampi.
	vec2 r = q / ruutu * vec2(1.0, 0.75);
	float rivi = floor(r.y);
	r.x += mod(rivi, 2.0) * 0.5;
	vec2 f = vec2(fract(r.x) - 0.5, fract(r.y));
	float kaari = length(vec2(f.x, (f.y - 1.0) * 0.55)) * 2.0;
	float reuna = smoothstep(0.62, 0.95, kaari);
	c *= mix(1.0, mix(1.18, 0.42, reuna), (1.0 - sileys) * (1.0 - smoothstep(0.35, 0.9, px / ruutu)));
	ALBEDO = OUTPUT_IS_SRGB ? c : mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));  // OpenGL (selain) ottaa värin sRGB:nä
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
}
