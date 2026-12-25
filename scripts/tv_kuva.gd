extends RefCounted
## Kuvaputkitelevision kuva päällä ollessa: varjostin piirtää ohjelman lajin mukaan (uutiset, dekkari, ostoskanava,
## virityskuva), päälle juovat ja kohina. Mökin tuvan ja kodin telkkarit (V-755: katsottu telkkari oli ennen pimeä).
## Käyttö: ruutu.material_override = TvKuva.materiaali(TvKuva.UUTISET); lajin saa kellosta (laji).

const VIRITYSKUVA := 0
const UUTISET := 1
const DEKKARI := 2
const OSTOS := 3

const KOODI := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform int laji = 1;
uniform float kirkkaus = 1.15;
uniform vec4 alue = vec4(0.0);  // ruutu verkon omissa mitoissa (keskikohta xy, puolikkaat zw), kun verkossa ei ole UV:tä

float boksi(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return 1.0 - smoothstep(0.0, 0.008, max(d.x, d.y));
}
float soikio(vec2 p, vec2 c, vec2 r) {
	return 1.0 - smoothstep(0.94, 1.04, length((p - c) / r));
}
float arpa(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
// Puolivartalo ruudun alareunasta: hartiat, kaula, kasvot, hiukset, silmät ja suu (puhuu).
vec3 henkilo(vec3 c, vec2 p, float x, vec3 takki, vec3 tukka, float t) {
	float nyok = sin(t * 1.7) * 0.006;
	c = mix(c, takki, max(soikio(p, vec2(x, 0.16), vec2(0.2, 0.24)), 0.0));
	c = mix(c, vec3(0.95), boksi(p, vec2(x, 0.3), vec2(0.025, 0.07)));
	c = mix(c, takki * 0.4, boksi(p, vec2(x, 0.28), vec2(0.009, 0.08)));
	c = mix(c, tukka, soikio(p, vec2(x, 0.62 + nyok), vec2(0.105, 0.15)));
	c = mix(c, vec3(0.8, 0.6, 0.48), boksi(p, vec2(x, 0.41), vec2(0.035, 0.06)));
	c = mix(c, vec3(0.9, 0.7, 0.57), soikio(p, vec2(x, 0.57 + nyok), vec2(0.08, 0.125)));
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? -1.0 : 1.0;
		c = mix(c, vec3(0.12, 0.1, 0.1), soikio(p, vec2(x + s * 0.03, 0.59 + nyok), vec2(0.011, 0.013)));
	}
	float suu = 0.007 + 0.013 * abs(sin(t * 9.0)) * step(0.2, sin(t * 0.9) + 0.9);
	c = mix(c, vec3(0.5, 0.18, 0.16), soikio(p, vec2(x, 0.505 + nyok), vec2(0.026, suu)));
	return c;
}
vec3 virityskuva(vec2 p) {
	vec3 c = vec3(0.45);
	vec2 r = abs(fract(p * vec2(12.0, 9.0)) - 0.5);
	c = mix(c, vec3(0.9), step(0.47, max(r.x, r.y)));
	float k = soikio(p, vec2(0.5), vec2(0.36, 0.45));
	int i = int(clamp((p.x - 0.14) / 0.72 * 8.0, 0.0, 7.0));
	vec3 v = vec3[](vec3(0.9), vec3(0.85, 0.85, 0.1), vec3(0.1, 0.8, 0.8), vec3(0.1, 0.75, 0.15), vec3(0.8, 0.15, 0.75),
		vec3(0.8, 0.12, 0.1), vec3(0.1, 0.15, 0.8), vec3(0.05))[i];
	vec3 s = v;
	if (p.y < 0.45) { s = vec3(float(i) / 7.0); }
	if (p.y < 0.3) { s = vec3(0.5 + 0.5 * sin(p.x * p.x * 260.0)); }
	if (abs(p.y - 0.45) < 0.012 || abs(p.x - 0.5) < 0.004) { s = vec3(1.0); }
	return mix(c, s, k);
}
vec3 uutiset(vec2 p, float t) {
	vec3 c = mix(vec3(0.05, 0.12, 0.35), vec3(0.12, 0.32, 0.62), p.y);
	c += 0.05 * step(0.5, fract(p.x * 6.0 + p.y * 2.0 - t * 0.05));
	c = mix(c, vec3(0.75, 0.85, 0.95), boksi(p, vec2(0.74, 0.68), vec2(0.17, 0.18)));
	float suomi = max(soikio(p, vec2(0.74, 0.62), vec2(0.06, 0.12)), soikio(p, vec2(0.755, 0.76), vec2(0.035, 0.07)));
	c = mix(c, vec3(0.2, 0.5, 0.3), suomi);
	c = henkilo(c, p, 0.36, vec3(0.16, 0.17, 0.24), vec3(0.24, 0.16, 0.1), t);
	c = mix(c, vec3(0.42, 0.26, 0.15), boksi(p, vec2(0.5, 0.05), vec2(0.5, 0.06)));
	c = mix(c, vec3(0.95), boksi(p, vec2(0.36, 0.115), vec2(0.08, 0.012)));
	return c;
}
vec3 dekkari(vec2 p, float t) {
	vec3 c = mix(vec3(0.06, 0.07, 0.12), vec3(0.16, 0.17, 0.24), p.y);
	for (int i = 0; i < 5; i++) {
		float x = float(i) * 0.24 + 0.02;
		float h = 0.4 + 0.3 * arpa(vec2(float(i), 3.0));
		c = mix(c, vec3(0.035, 0.035, 0.05), boksi(p, vec2(x, h * 0.5), vec2(0.105, h * 0.5)));
		vec2 q = floor(p * vec2(24.0, 18.0));
		c = mix(c, vec3(0.85, 0.7, 0.3), boksi(p, vec2(x, h * 0.5), vec2(0.09, h * 0.45)) * step(0.86, arpa(q)) * boksi(fract(p * vec2(24.0, 18.0)), vec2(0.5), vec2(0.28)));
	}
	c = mix(c, vec3(0.7, 0.62, 0.38), 0.55 * soikio(p, vec2(0.7, 0.62), vec2(0.13, 0.16)));
	c = mix(c, vec3(0.95, 0.9, 0.65), soikio(p, vec2(0.7, 0.64), vec2(0.018, 0.024)));
	c = mix(c, vec3(0.02), boksi(p, vec2(0.7, 0.32), vec2(0.007, 0.3)));
	c = mix(c, vec3(0.1, 0.1, 0.12), step(p.y, 0.12));
	float x = 0.12 + 0.05 * mod(t, 14.0);
	float askel = sin(t * 5.0) * 0.022;
	vec3 musta = vec3(0.012);
	c = mix(c, musta, soikio(p, vec2(x, 0.33), vec2(0.045, 0.13)));
	c = mix(c, musta, soikio(p, vec2(x, 0.5), vec2(0.025, 0.036)));
	c = mix(c, musta, boksi(p, vec2(x, 0.525), vec2(0.045, 0.006)));
	c = mix(c, musta, boksi(p, vec2(x, 0.545), vec2(0.024, 0.02)));
	c = mix(c, musta, boksi(p, vec2(x + askel, 0.14), vec2(0.013, 0.08)));
	c = mix(c, musta, boksi(p, vec2(x - askel, 0.14), vec2(0.013, 0.08)));
	c += 0.1 * step(0.985, arpa(vec2(floor(p.x * 90.0 + p.y * 14.0), floor(p.y * 16.0 + t * 14.0))));
	return c;
}
vec3 ostos(vec2 p, float t) {
	vec3 c = mix(vec3(0.85, 0.35, 0.5), vec3(0.98, 0.78, 0.4), p.y);
	c = henkilo(c, p, 0.28, vec3(0.75, 0.12, 0.3), vec3(0.85, 0.68, 0.3), t + 2.0);
	c = mix(c, vec3(0.92), boksi(p, vec2(0.7, 0.26), vec2(0.18, 0.1)));
	float k = t * 0.8;
	c = mix(c, vec3(0.75, 0.78, 0.82), soikio(p, vec2(0.7, 0.44), vec2(0.1, 0.09)));
	c = mix(c, vec3(0.2, 0.2, 0.22), boksi(p, vec2(0.7 + 0.13 * cos(k), 0.46), vec2(0.05 * abs(cos(k)) + 0.01, 0.012)));
	c = mix(c, vec3(0.95, 0.9, 0.1), boksi(p, vec2(0.7, 0.8), vec2(0.2, 0.08)) * step(0.3, fract(t * 0.7)));
	c = mix(c, vec3(0.8, 0.05, 0.05), boksi(p, vec2(0.7, 0.8), vec2(0.15, 0.03)) * step(0.35, fract(p.x * 16.0)));
	return mix(c, vec3(0.1, 0.12, 0.5), boksi(p, vec2(0.5, 0.05), vec2(0.5, 0.05)));
}
void vertex() {
	if (alue.z > 0.0) {
		UV = vec2(0.5) + (VERTEX.xy - alue.xy) / alue.zw * vec2(0.5, -0.5);
	}
}
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float t = TIME;
	vec3 c = laji == 0 ? virityskuva(p) : laji == 1 ? uutiset(p, t) : laji == 2 ? dekkari(p, t) : ostos(p, t);
	float tarkkuus = clamp(1.0 - fwidth(p.y) * 150.0, 0.0, 1.0);
	c *= 1.0 - 0.16 * tarkkuus * (0.5 + 0.5 * sin(p.y * 900.0));
	c += (arpa(floor(p * vec2(220.0, 160.0)) + floor(t * 25.0)) - 0.5) * 0.05;
	c *= 1.0 + 0.05 * sin(p.y * 5.0 - t * 2.6);
	vec2 v = p * (1.0 - p);
	c *= smoothstep(0.0, 0.06, v.x) * smoothstep(0.0, 0.06, v.y) * 0.35 + 0.65;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * kirkkaus;
}
"

static var _varjostin: Shader


static func materiaali(laji: int, alue := Vector4.ZERO) -> ShaderMaterial:
	if _varjostin == null:
		_varjostin = Shader.new()
		_varjostin.code = KOODI
	var m := ShaderMaterial.new()
	m.shader = _varjostin
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("alue", alue)
	return m


## Ohjelma kellon mukaan (min keskiyöstä): samat ajat kuin kodin telkkarin teksteissä (main.gd _on_talo_acted "tv").
static func laji_ajasta(kello: float) -> int:
	if kello < 6.0 * 60.0:
		return VIRITYSKUVA
	if kello < 10.0 * 60.0 or (kello >= 17.0 * 60.0 and kello < 22.0 * 60.0):
		return UUTISET
	return DEKKARI if kello >= 22.0 * 60.0 else OSTOS


## Kuvan valo huoneeseen: sinertävä, elää kuvan mukana (kutsu valo.light_energy = hehku(t) joka ruutu).
static func hehku(t: float) -> float:
	return 0.55 + 0.12 * sin(t * 2.6) + 0.08 * sin(t * 7.3 + 1.0)
