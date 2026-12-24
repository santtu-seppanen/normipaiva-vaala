shader_type spatial;
// Märkä asfaltti sateella (alkulavaste.gd kylanraitti): karkea tumma pinta, painanteissa lätäköitä, joihin taivas peilautuu ja
// sadepisarat piirtävät laajenevia renkaita. Kuvio maailmakoordinaateista.

uniform vec3 kuiva : source_color = vec3(0.2, 0.2, 0.21);
uniform vec3 marka : source_color = vec3(0.075, 0.078, 0.085);
uniform float latakko = 0.52;  // kohinan raja: suurempi = vähemmän lätäköitä
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 h22(vec2 p) {
	p = mod(p, 289.0);
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Yhden ruudukon renkaat: jokaisessa ruudussa pisara putoaa satunnaiseen kohtaan omassa tahdissaan. Palauttaa kaltevuuden.
vec2 renkaat(vec2 p, float koko, float vaihe) {
	vec2 q = p / koko;
	vec2 id = floor(q);
	vec2 sum = vec2(0.0);
	float jakso = 0.9;
	float t = TIME / jakso + vaihe + h22(id + 7.0).x;
	vec2 c = 0.25 + 0.5 * h22(id + floor(t));
	vec2 d = fract(q) - c;
	float r = length(d);
	float ika = fract(t);
	float aalto = sin((r - ika * 0.26) * 95.0) * smoothstep(0.05, 0.0, abs(r - ika * 0.26)) * (1.0 - ika);
	sum += d / max(r, 0.01) * aalto;
	return sum;
}

void fragment() {
	vec2 p = wpos.xz;
	float iso = texture(noise_tex, p * 0.035).r;
	float hieno = texture(noise_tex, p * 0.9).r;
	float kivi = texture(noise_tex, p * 5.0).r;
	float vesi = smoothstep(latakko, latakko + 0.05, iso + (hieno - 0.5) * 0.12);
	vec3 col = mix(kuiva, marka, 0.55 + 0.3 * smoothstep(0.35, 0.6, iso));
	col *= 0.75 + 0.5 * kivi;
	ALBEDO = mix(col, marka * 0.55, vesi);
	ROUGHNESS = mix(0.42 + 0.2 * kivi, 0.03, vesi);
	SPECULAR = 0.6;
	vec2 k = (renkaat(p, 0.34, 0.0) + renkaat(p + 3.7, 0.23, 0.5)) * 0.22 * vesi;
	k += vec2(texture(noise_tex, p * 5.0 + vec2(0.02, 0.0)).r - kivi, texture(noise_tex, p * 5.0 + vec2(0.0, 0.02)).r - kivi) * 1.2 * (1.0 - vesi);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-k.x, 1.0, -k.y)), 0.0)).xyz);
}
