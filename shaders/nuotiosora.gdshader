shader_type spatial;
// Nuotiopaikan murske (kaivonrengas.gd sora): 2-4 cm:n kiviä omine sävyineen ja muotoineen. Reunassa kivet harvenevat hiekkaan
// kivi kerrallaan (UV.x = etäisyys keskeltä suhteessa kentän säteeseen). Kaukaa kivet sulautuvat keskisävyyn (ei kohinaa).

uniform float kivi = 0.031;  // kiven koko (m)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

vec2 h2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mod(wpos.xz, 64.0) / kivi;
	p += (vec2(texture(noise_tex, wpos.xz * 1.1).r, texture(noise_tex, wpos.zx * 1.1 + 0.4).r) - 0.5) * 1.4;  // koko ja muoto vaihtelevat
	vec2 ip = floor(p);
	vec2 fp = p - ip;
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 oma = vec2(0.0);
	vec2 ero = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + h2(ip + g) - fp;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				oma = ip + g;
				ero = r;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float rako = sqrt(d2) - sqrt(d1);  // 0 kivien välissä
	vec2 hs = h2(oma + 17.3);
	vec2 kal = h2(oma + 5.1) - 0.5;  // kivet eri asennoissa
	float kaukana = smoothstep(0.35, 1.3, max(fwidth(p.x), fwidth(p.y)));
	// Reuna: kivi jää pois, kun sen arpa on reunan etäisyyttä pienempi.
	float reuna = smoothstep(0.74, 1.0, UV.x + (texture(noise_tex, wpos.xz * 0.8).r - 0.5) * 0.12);
	if (hs.x < reuna * 1.05 || (reuna > 0.25 && rako < 0.12)) {
		discard;
	}
	vec3 c = mix(vec3(0.17, 0.168, 0.165), vec3(0.52, 0.51, 0.49), hs.y * hs.y);
	c = mix(c, vec3(0.5, 0.41, 0.36), step(0.86, hs.x) * 0.7);  // punertavaa graniittia
	c *= 0.85 + 0.3 * texture(noise_tex, wpos.xz * 9.0).r;
	float kolo = smoothstep(0.02 + 0.16 * hs.x, 0.2 + 0.2 * hs.x, rako);  // osa kivistä pieniä: väliin jää kivituhkaa
	c = mix(mix(vec3(0.13, 0.125, 0.118), c, kolo), vec3(0.24, 0.236, 0.23) * (0.8 + 0.4 * hs.y), kaukana);
	// Tuhkaa ja nokea renkaan juurella.
	c *= mix(0.62, 1.0, smoothstep(0.36, 0.6, UV.x + (texture(noise_tex, wpos.xz * 1.7).r - 0.5) * 0.25));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	vec3 nm = normalize(vec3((-ero * 0.9 + kal * 0.9) * (1.0 - kaukana), 1.0).xzy);
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
}
