shader_type spatial;
// Autotallin pinnat (scripts/autotalli.gd): laji 0 = hierretty betonilattia (liikuntasauma, öljyläikät, renkaan jäljet),
// 1 = maalattu harkkoseinä (saumat, likainen alareuna). Kuvio omassa avaruudessa metreinä.

uniform int laji = 0;
uniform vec3 savy : source_color = vec3(0.36, 0.355, 0.34);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;
varying vec3 onor;

void vertex() {
	opos = VERTEX;
	onor = NORMAL;
}

float laikka(vec2 p, vec2 c, float r, float n) {
	return 1.0 - smoothstep(r * 0.72, r, length(p - c) + (n - 0.5) * r * 0.9);
}

void fragment() {
	vec3 c;
	float rough = 0.88;
	if (laji == 0) {
		vec2 p = opos.xz;
		float iso = texture(noise_tex, p * 0.21).r;
		float keski = texture(noise_tex, p * 1.3 + 0.37).r;
		float hieno = texture(noise_tex, p * 7.0).r;
		c = savy * (0.72 + 0.32 * iso + 0.2 * keski + 0.12 * hieno);
		// Liikuntasaumat 3,5 m välein ja yksi halkeama.
		float px = fwidth(p.x) + fwidth(p.y);
		float s = min(abs(p.x), abs(p.y + 0.4));
		c *= 1.0 - 0.55 * (1.0 - smoothstep(0.004, 0.007 + px, s));
		float h = abs(p.x - 1.9 - 0.35 * (texture(noise_tex, vec2(p.y * 0.35, 0.2)).r - 0.5) - 0.12 * p.y);
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0015, 0.004 + px, h)) * smoothstep(0.2, 1.2, p.y);
		// Renkaan jäljet ajolinjoilla ja öljyläikät moottorin alla.
		float jalki = (1.0 - smoothstep(0.07, 0.11, abs(abs(p.x - 0.6) - 0.68))) * smoothstep(0.35, 0.7, keski + 0.2 * iso);
		c *= 1.0 - 0.28 * jalki;
		float o = max(laikka(p, vec2(0.5, 1.25), 0.42, keski), laikka(p, vec2(0.95, 1.75), 0.2, keski));
		o = max(o, laikka(p, vec2(-1.7, -2.75), 0.3, keski) * 0.8);
		o = max(o, laikka(p, vec2(-0.55, 2.9), 0.16, hieno * 0.4 + keski * 0.6) * 0.7);
		c = mix(c, vec3(0.035, 0.03, 0.026), o * 0.82);
		rough = mix(rough, 0.3, o);
	} else {
		vec2 p = abs(onor.x) > 0.5 ? opos.zy : opos.xy;
		vec2 k = vec2(0.6, 0.2);
		vec2 q = p / k;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = (fract(q) - 0.5) * k;
		vec2 r = k * 0.5 - abs(f);
		float d = min(r.x, r.y);
		float px = fwidth(p.x) + fwidth(p.y);
		float n = texture(noise_tex, p * 0.6).r;
		float n2 = texture(noise_tex, p * 5.0).r;
		c = savy * (0.86 + 0.12 * n + 0.1 * n2);
		float sauma = 1.0 - smoothstep(0.003, 0.008 + px, d);
		c *= 1.0 - 0.3 * sauma * (1.0 - smoothstep(0.02, 0.08, px));
		float yy = opos.y + 1.5; // laatikon keskeltä lattiaan 1,5 m
		c = mix(c, c * vec3(0.52, 0.49, 0.44), smoothstep(0.55, 0.0, yy + (n - 0.5) * 0.5));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
