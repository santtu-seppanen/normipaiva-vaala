shader_type spatial;
// Luonnonkivi (pihaesineet.gd luonnonkivi): karkea graniitti, jäkälälaikut, sammal ylöspäin kääntyneillä pinnoilla ja maan kosteus
// tyvessä. Kuviot kiven omassa avaruudessa metreinä. Pisteväri: r = tahkojen välinen painanne (0 = syvä), g = korkeus maasta (0..1).

uniform vec3 savy : source_color = vec3(0.42, 0.40, 0.385);
uniform float sammal = 0.5;
uniform float siemen = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

float n3(vec3 p, vec3 w) {
	return texture(noise_tex, p.yz).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z;
}

void fragment() {
	vec3 nn = normalize(onrm);
	vec3 w = pow(abs(nn), vec3(3.0));
	w /= (w.x + w.y + w.z);
	vec3 p = opos + vec3(siemen * 0.37, siemen * 0.11, siemen * 0.23);
	float iso = n3(p * 0.55, w);
	float keski = n3(p * 1.9 + 0.4, w);
	float hieno = n3(p * 12.0 + 0.7, w);
	vec3 c = savy * (0.66 + 0.6 * iso + 0.22 * (keski - 0.5));
	// Graniitin rakeet: vaalea ja punertava maasälpä, tumma kiille.
	c = mix(c, c * vec3(1.5, 1.36, 1.27), smoothstep(0.54, 0.7, hieno) * 0.6);
	c *= 1.0 - 0.42 * smoothstep(0.42, 0.28, hieno);
	// Painanteet ja tyvi ovat tummempia ja kosteampia.
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.6, COLOR.r));
	c *= mix(vec3(0.5, 0.47, 0.42), vec3(1.0), smoothstep(0.02, 0.3, COLOR.g + (keski - 0.5) * 0.2));
	// Karttajäkälä: vaaleanharmaita ja kellanvihreitä laikkuja, joiden reuna on epätasainen.
	float j1 = smoothstep(0.66, 0.71, n3(p * 1.3 + 2.1, w) + (hieno - 0.5) * 0.18);
	float j2 = smoothstep(0.69, 0.73, n3(p * 1.7 + 5.3, w) + (hieno - 0.5) * 0.2);
	c = mix(c, vec3(0.36, 0.38, 0.35) * (0.8 + 0.5 * hieno), j1 * 0.6);
	c = mix(c, vec3(0.33, 0.35, 0.17) * (0.7 + 0.6 * hieno), j2 * 0.55);
	// Sammal: paksummin päällä ja painanteissa, reuna hajoaa laikuiksi.
	float raja = nn.y * 0.75 + (keski - 0.5) * 1.5 + (iso - 0.5) * 0.9 + (hieno - 0.5) * 0.5 + (1.0 - COLOR.r) * 0.25;
	float sa = smoothstep(0.95 - sammal * 0.5, 1.2 - sammal * 0.5, raja);
	c = mix(c, mix(vec3(0.05, 0.075, 0.018), vec3(0.17, 0.21, 0.06), hieno * 0.7 + keski * 0.4), sa);
	ALBEDO = c;
	ROUGHNESS = mix(0.86, 1.0, sa);
	SPECULAR = mix(0.3, 0.05, sa);
}
