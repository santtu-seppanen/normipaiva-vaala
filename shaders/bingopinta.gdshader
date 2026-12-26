shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Piirretty pinta (SubViewportin kuva) 3D-maailmassa: bingon pelilippu ja numerotaulu, EU-lomake ja ruutuvihko. Kuvalla ei ole mipmappeja, joten näyte
// lasketaan 4 x 4 pisteestä kuvapisteen alalta: teksti ei välky kauempaakaan.
uniform sampler2D kuva : source_color, filter_linear, repeat_disable;
uniform float hehku = 0.0;       // valotaulu: kuvan oma valo
uniform float karheus = 0.9;
uniform float paperi = 1.0;      // paperin kuitu ja taustapuoli
uniform float taive = 0.0;       // lippu irtoaa vihkosta: vasen reuna nousee kaarelle (m)
uniform float notko = 0.0;       // ilmassa pidetty arkki: reunat roikkuvat keskikohdan alle (m)
uniform vec2 koko = vec2(0.43, 0.17);

varying vec2 lp;

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX.xz;
	if (paperi > 0.0) {
	float u = clamp(0.62 - (VERTEX.x / koko.x + 0.5), 0.0, 1.0);
	VERTEX.y += taive * u * u * 2.6;
	float du = -taive * 2.0 * u * 2.6 / koko.x;
	float s = VERTEX.x / koko.x * 2.0;
	VERTEX.y -= notko * s * s;
	du -= notko * 4.0 * s / koko.x;
	NORMAL = normalize(vec3(-du, 1.0, 0.0) * sign(NORMAL.y + 0.001));
	}
}

void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 c = vec3(0.0);
	vec2 px = vec2(textureSize(kuva, 0));
	if (max(length(dx * px), length(dy * px)) < 1.1) {
		c = texture(kuva, UV).rgb;
	} else {
		for (int i = 0; i < 4; i++) {
			for (int j = 0; j < 4; j++) {
				c += texture(kuva, UV + dx * ((float(i) + 0.5) / 4.0 - 0.5) + dy * ((float(j) + 0.5) / 4.0 - 0.5)).rgb;
			}
		}
		c /= 16.0;
	}
	if (paperi > 0.0) {
		float k = vn(lp * 900.0) * 0.6 + vn(lp * vec2(260.0, 2100.0)) * 0.4;
		if (!FRONT_FACING) {
			c = mix(vec3(0.86, 0.84, 0.78), c, 0.10);  // painatus kuultaa läpi
		}
		c *= 1.0 + 0.05 * (k - 0.5) * paperi;
	}
	ALBEDO = c * (1.0 - 0.75 * step(0.001, hehku));
	EMISSION = c * hehku;
	ROUGHNESS = karheus;
	SPECULAR = hehku > 0.0 ? 0.12 : 0.3;
}
