// Järvien ja jokien pinta (water, water_aukko, uinti_vesi): tumma humusvesi, jonka kirkkaus tulee taivaan heijastuksesta. Aallot
// kahdessa koossa; kaukana ne tasoittuvat, ettei pinta rae. Matalalta katsottuna vastarannan metsä heijastuu tummana vyönä.

uniform vec3 deep : source_color = vec3(0.05, 0.085, 0.10);
uniform vec3 shallow : source_color = vec3(0.09, 0.15, 0.19);
uniform vec3 metsa : source_color = vec3(0.14, 0.18, 0.14);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float vesi_aalto(vec2 p) {
	return texture(noise_tex, p * vec2(0.045, 0.075) + vec2(TIME * 0.011, TIME * 0.006)).r
		+ texture(noise_tex, p.yx * vec2(0.13, 0.19) - vec2(TIME * 0.015, -TIME * 0.019)).r * 0.42;
}

// Pinnan normaali maailmassa; ulos: väri, x = karheus, y = heijastavuus. silma = suunta pinnasta kameraan, d = matka kameraan.
vec3 vesi_pinta(vec2 p, vec3 silma, float d, out vec3 vari, out vec2 kiilto) {
	const float e = 0.18;
	float a = vesi_aalto(p);
	vec2 g = vec2(vesi_aalto(p + vec2(e, 0.0)) - a, vesi_aalto(p + vec2(0.0, e)) - a) / e;
	// Tuulen laikut: osassa järveä pinta on tyynempi.
	float tuuli = 0.35 + 0.95 * smoothstep(0.35, 0.65, texture(noise_tex, p * 0.004 + vec2(TIME * 0.0012, 0.0)).r);
	float lahella = 1.0 / (1.0 + d * 0.035);
	vec3 nw = normalize(vec3(-g.x * 0.85 * tuuli * lahella, 1.0, -g.y * 0.85 * tuuli * lahella));
	// Kaukana näkyvät vain aaltojen katsojaan päin kallistuvat puolet: pinta heijastaa taivasta ylempää (sininen) eikä rantaa.
	vec3 kalteva = normalize(nw + vec3(silma.x, 0.0, silma.z) * 0.17 * (1.0 - lahella) * tuuli);
	// Matalalta läheltä aallon takarinne kääntyy pois kamerasta ja heijastus osoittaisi horisontin alle: pintaan tuli ruskeita,
	// teräväreunaisia läiskiä. Oikeasti säde kimpoaa seuraavasta aallosta ylös, joten heijastus pidetään pehmeästi horisontin yllä.
	vec3 heij = reflect(-silma, kalteva);
	heij.y = sqrt(heij.y * heij.y + 0.005);
	kalteva = normalize(normalize(heij) + silma);
	float fres = pow(1.0 - clamp(dot(kalteva, silma), 0.0, 1.0), 4.0);
	// Vastarannan metsä: loivassa kulmassa heijastus osuu puihin eikä taivaaseen. Kulma tyynestä pinnasta: aaltojen omasta
	// kulmasta laskettuna metsä näkyi irrallisina läiskinä.
	float puut = (1.0 - smoothstep(0.02, 0.085, silma.y + (a - 0.71) * 0.05)) * smoothstep(12.0, 60.0, d);
	vari = mix(mix(deep, shallow, fres * 0.8), metsa, puut * 0.8);
	kiilto = vec2(mix(0.06, 0.16, smoothstep(20.0, 200.0, d)), mix(0.42, 0.12, puut));
	return kalteva;
}
