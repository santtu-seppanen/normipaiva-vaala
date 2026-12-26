shader_type canvas_item;
// Järjestelmäkameran etsin (karhu_game.gd): 3:2-kuva-ala, keskellä kiilamitta (kuva poikki, kun tarkennus heittää), sen ympärillä
// mikroprismarengas, reunoilla etsimen oma varjo. Peilin nousu pimentää. sumu = varakeino, kun 3D:n syväterävyys ei ole käytössä (selain).
uniform sampler2D ruutu : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 koko = vec2(1280.0, 720.0);  // ruutu (px)
uniform vec2 kehys = vec2(432.0, 288.0);  // kuva-alan puolikkaat (px)
uniform float siirto = 0.0;  // kiilan puoliskojen siirto (px), + = tarkennettu liian lähelle
uniform float sumu = 0.0;  // px
uniform float peili = 0.0;  // 1 = peili ylhäällä: musta
uniform float hamara = 0.0;

vec3 kuva(vec2 p, float lod) {
	return textureLod(ruutu, p / koko, lod).rgb;
}

void fragment() {
	vec2 p = UV * koko;
	vec2 d = p - koko * 0.5;
	vec2 a = abs(d);
	vec2 r = a - kehys;
	// Kuva-alan ulkopuoli musta, kulmat hieman pyöreät
	float ulkona = length(max(r + 7.0, 0.0)) - 7.0;
	float lod = log2(1.0 + sumu);
	vec3 c = kuva(p, lod);
	float e = length(d);
	const float KIILA = 30.0;
	const float PRISMA = 47.0;
	if (e < KIILA) {
		c = kuva(p + vec2(d.y < 0.0 ? siirto : -siirto, 0.0), 0.0);
		float jako = smoothstep(1.2, 0.2, abs(d.y));
		c = mix(c, dot(c, vec3(0.33)) < 0.30 ? vec3(0.6, 0.6, 0.56) : vec3(0.05), 0.42 * jako);
	} else if (e < PRISMA) {
		// Mikroprismat: epätarkka kuva särkyy pieniksi kolmioiksi
		vec2 s = floor(d / 4.0);
		vec2 suunta = vec2(mod(s.x + s.y, 2.0) * 2.0 - 1.0, mod(s.x, 2.0) * 2.0 - 1.0);
		c = kuva(p + suunta * abs(siirto) * 0.4 * smoothstep(3.0, 11.0, abs(siirto)), lod * 0.5) * (0.90 + 0.06 * suunta.x);
	}
	// Renkaat näkyvät sekä tummalla turkilla että taivasta vasten
	float rengas = smoothstep(1.3, 0.0, abs(e - KIILA)) + smoothstep(1.3, 0.0, abs(e - PRISMA));
	float valo = dot(c, vec3(0.33));
	c = mix(c, valo < 0.30 ? vec3(0.62, 0.62, 0.58) : vec3(0.05), 0.42 * rengas);
	// Keskialueen mittausrengas
	c *= 1.0 - 0.18 * smoothstep(1.0, 0.0, abs(e - kehys.y * 0.42));
	float v = length(d / kehys);
	c *= 1.0 - 0.42 * smoothstep(0.62, 1.42, v);
	c = mix(c, c * vec3(0.97, 1.0, 0.98), 0.6);
	c *= 1.0 - peili;
	COLOR = vec4(mix(c, vec3(0.0), smoothstep(-0.6, 0.6, ulkona)), 1.0);
}
