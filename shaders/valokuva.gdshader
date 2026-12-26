shader_type spatial;
// Paperikuva (karhu_game.gd): kuva valkoisin reunoin, 90-luvun värifilmin sävyt ja rae sekä tärähdys kuvaan tallentuneena suuntana.
// Puolikiiltävä pinta. UV 0..1 koko paperin yli.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 tarahdys = vec2(0.0);  // osuus kuvan mitoista
uniform float sumu = 0.0;  // tarkennusvirhe, mip-taso
uniform float reuna = 0.035;
uniform float siemen = 0.0;
uniform float hamara = 0.0;

float satu(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + siemen) * 43758.5453);
}

void fragment() {
	vec2 r = vec2(reuna, reuna * 1.5);
	vec2 u = (UV - r) / (1.0 - 2.0 * r);
	vec3 c = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		float k = (float(i) - 4.0) / 8.0;
		vec2 q = clamp(u + tarahdys * k + vec2(0.0, 1.0) * tarahdys.x * 0.2 * sin(k * 5.0), 0.001, 0.999);
		c += textureLod(kuva, q, max(sumu, 0.0)).rgb;
	}
	c /= 9.0;
	// Filmi: hieman haalea musta, lämmin valo, viileä varjo, rae
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.92);
	c = c * vec3(1.36, 1.28, 1.17) / (1.0 + 0.22 * c) + vec3(0.010, 0.012, 0.018);
	float rae = satu(floor(u * vec2(620.0, 414.0))) - 0.5;
	c *= 1.0 + rae * mix(0.10, 0.24, hamara);
	float sisalla = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
	ALBEDO = mix(vec3(0.88, 0.87, 0.84), c, sisalla);
	ROUGHNESS = 0.42;
	SPECULAR = 0.30;
}
