shader_type spatial;
// MPFB-iho (character.gd _mpfb_skin): ihotekstuuri kerrottuna sävyllä ja maltillinen karvoitus. Karvojen tiheys tulee
// ihon UV-avaruuteen paistetusta maskista (mpfb_rig.gd hair_mask: häpykarvat, ohut vana, harva rinta, sääret ja
// kyynärvarret); itse karvat piirretään lyhyinä viivoina UV-soluihin (3 × 3 naapuria), joten ne eivät suttaannu.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 0.62;
uniform sampler2D hair_mask : hint_default_black, filter_linear;
uniform vec3 hair_color : source_color = vec3(0.2, 0.14, 0.09);
uniform float hair_amt = 0.0;  // 0 = ei karvoja, 1 = maltillinen (naisilla maski antaa vain häpykarvat)
const float CELLS = 650.0;  // karvasoluja UV-yksikköä kohden (karva ~2 solua)

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return smoothstep(w, w * 0.35, length(pa - ba * t));
}

// Karvaviivat: solussa karva todennäköisyydellä d; tiheissä (häpy) kiharampi suunta, harvoissa alaspäin kallistuva.
float strands(vec2 uv, float d, float curl) {
	float cell = 1.0 / CELLS;
	vec2 g = floor(uv / cell);
	vec2 f = uv / cell;
	float amt = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 id = g + vec2(float(i), float(j));
			vec2 h = hash2(id);
			if (h.x > d) {
				continue;
			}
			vec2 h2 = hash2(id + 17.3);
			vec2 a = id + h2;
			float ang = mix(-1.9 + (h.y - 0.5) * 0.9, h.y * 6.283, curl);
			float len = mix(1.3, 2.4, h2.y);
			vec2 b = a + vec2(cos(ang), sin(ang)) * len;
			amt = max(amt, seg(f, a, b, 0.2) * mix(0.6, 1.0, h2.x));
		}
	}
	return amt;
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb * tint.rgb;
	ALBEDO = base;
	ROUGHNESS = rough;
	vec4 m = texture(hair_mask, UV);
	// Naisen häpy (maskin b ja a, mpfb_rig.gd): b = 0,5 + x / 5,2 cm (etumerkillinen, lineaarinen), a = verho. Keskellä
	// kapea tumma halkio (|x| < n. 1,5 mm, kapenee verhon mukana päistä), sen vieressä ulkohäpyhuulet hieman
	// punertavampina ja harjalla kevyt korostus (pyöreys), huulten ulkoreunalla (n. 1,6 cm) loiva poimu.
	if (m.a > 0.02) {
		float ax = abs(m.b - 0.5) * 0.052;
		float env = m.a;
		vec3 lip = base * vec3(0.9, 0.78, 0.78);
		float lips = smoothstep(0.019, 0.012, ax) * env;
		float crease = smoothstep(0.0035, 0.0, abs(ax - 0.016)) * env;
		float ridge = smoothstep(0.002, 0.006, ax) * smoothstep(0.013, 0.008, ax) * env;
		vec3 c = mix(base, lip, lips);
		c = mix(c, base * vec3(0.8, 0.68, 0.66), crease * 0.55);
		c = mix(c, c * 1.1, ridge * 0.6);
		float half_w = 0.0015 * smoothstep(0.15, 0.6, env);
		float fw = max(fwidth(ax), 0.0002);
		float cleft = (1.0 - smoothstep(half_w - fw, half_w + fw, ax)) * step(0.1, env);
		c = mix(c, base * vec3(0.4, 0.26, 0.27), cleft);
		ALBEDO = c;
		base = c;
	}
	if (hair_amt > 0.0) {
		float d = m.r * hair_amt;
		if (d > 0.01) {
			float curl = m.g;
			float s = strands(UV, d, curl);
			// Kaukaa karvasolu on alle pikselin: viivojen sijaan keskimääräinen sävy (ei pistekohinaa).
			float far = smoothstep(0.7, 1.6, length(fwidth(UV)) * CELLS);
			s = mix(s, d * 0.22, far);
			// Tiheällä alueella ihon pohjasävy tummuu hieman (karvat peittävät ihoa myös piirrettyjen viivojen välissä).
			vec3 under = mix(base, hair_color, 0.28 * d * curl);
			ALBEDO = mix(under, hair_color, s * 0.85);
			ROUGHNESS = mix(rough, 0.8, s);
		}
	}
}
