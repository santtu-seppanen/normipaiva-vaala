shader_type spatial;
render_mode cull_disabled;
// Kotipihan nurmikon pohja (lawn.gd): pitkä ruoho tummaa ja rehevää, leikattu vaaleaa, joten leikkurin
// jälki erottuu. Pituus samasta leikkuuruudukosta kuin korsilla.

#include "res://shaders/maa.gdshaderinc"

uniform vec2 origin = vec2(0.0);
uniform vec2 size = vec2(1.0);
uniform vec2 pivot = vec2(0.0);  // nurmikon keskipiste maailmassa (origin ja size paikallisessa kehyksessä)
uniform float angle = 0.0;
uniform sampler2D cut : filter_linear;
uniform float max_len = 0.8;
uniform vec3 long_col : source_color = vec3(0.16, 0.24, 0.09);
uniform vec3 cut_col : source_color = vec3(0.32, 0.385, 0.18);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec2 v_wp;

// Epätasainen, kulmista pyöristetty reuna: > 0 nurmella, < 0 hiekalla (sama korsille ja pohjalle).
float reuna(vec2 lp, vec2 wp) {
	vec2 q = abs(lp - origin - size * 0.5) - size * 0.5 + 0.5;
	float d = 0.5 - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	return d - 0.16 * textureLod(noise_tex, wp * 0.31, 0.0).r - 0.08 * textureLod(noise_tex, wp * 1.3, 0.0).r;
}

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 d = v_wp - pivot;
	vec2 lp = vec2(cos(angle) * d.x + sin(angle) * d.y, -sin(angle) * d.x + cos(angle) * d.y);
	if (reuna(lp, v_wp) < 0.0) {
		discard;
	}
	float len = texture(cut, (lp - origin) / size).r * max_len;
	float n = texture(noise_tex, v_wp * 0.08).r;
	vec3 col = mix(cut_col, long_col, smoothstep(0.05, 0.3, len));
	ALBEDO = maa_ulos(maa_lineaariseksi(col) * maa_nurmi_kerroin(v_wp) * (0.85 + n * 0.3));
	ROUGHNESS = 0.95;
}
