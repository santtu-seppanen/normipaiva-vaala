shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// Kirkas kellertävä liitosteippi. pala = 1: liitoksessa oleva pala (UV 0..1), muuten nauha (UV.x matka metreinä, UV.y leveys).
uniform float pala = 0.0;
uniform float reiat = 0.0;    // rei'itetty (puristettu)
uniform float kuplat = 0.0;   // ilmakuplat ja rypyt 0..1
uniform float vino = 0.0;     // palan siirtymä filmin suunnassa (m)
uniform float valo = 0.0;     // läpi tuleva valo (tarkistus kangasta vasten)

const float JAKO = 0.00762;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float a = 0.17;
	vec3 c = vec3(0.93, 0.83, 0.55);
	vec2 m = pala > 0.5 ? (UV - 0.5) * vec2(0.019, 0.016) : vec2(UV.x, (UV.y - 0.5) * 0.019);
	float reuna = pala > 0.5 ? min(0.0095 - abs(m.x), 1.0) : 0.0095 - abs(m.y);
	a += 0.38 * (1.0 - smoothstep(0.0, 0.00035, reuna));
	if (pala > 0.5 && reiat > 0.5) {
		vec2 q = vec2(abs(fract((m.x + vino) / JAKO) - 0.5) * JAKO, abs(m.y) - 0.00615);
		vec2 b = abs(q) - vec2(0.000635, 0.000915);
		if (max(b.x, b.y) < 0.0) discard;
		a += 0.25 * (1.0 - smoothstep(0.0, 0.00025, max(b.x, b.y)));
	}
	float k = kohina(m * 900.0) * 0.6 + kohina(m * 2300.0) * 0.4;
	float kupla = smoothstep(0.60, 0.70, k) * kuplat;
	a += kupla * 0.45;
	ALBEDO = mix(c, vec3(0.97, 0.95, 0.88), kupla);
	EMISSION = c * valo * 0.10;
	ALPHA = clamp(a, 0.0, 0.92);
	ROUGHNESS = 0.12 + 0.4 * kupla;
	SPECULAR = 0.6;
}
