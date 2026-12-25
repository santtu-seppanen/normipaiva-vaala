shader_type spatial;
render_mode diffuse_burley;
// Vaalan kirkon lattia: tumma, vahattu laatta (esikuva: kirkon sisäkuva Muhoksen seurakunnan sivulla), josta valkoiset seinät ja ikkunat
// kuultavat epätarkkoina. Lavastuksessa ei ole heijastusluotainta, joten heijastus lasketaan suoraan salin mitoista: heijastussäde
// leikataan alttariseinään, sivuseiniin ja kattoon (sama jako kuin kirkkosali.gd vaala_kuori). Saumat suodatetaan kuten sali_lattia.

uniform vec3 tumma : source_color = vec3(0.2, 0.185, 0.17);
uniform vec3 vaalea : source_color = vec3(0.31, 0.29, 0.265);
uniform vec3 laasti : source_color = vec3(0.12, 0.11, 0.1);
uniform float koko = 0.3;
uniform float kiilto = 1.0;
uniform vec3 sali = vec3(6.0, 6.2, 9.0);  // puolileveys, katon korkeus keskellä, puolipituus
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 wn;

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

float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX + ofs;
	wn = NORMAL;
}

void fragment() {
	vec2 uv = abs(wn.y) > 0.5 ? lp.xz : (abs(wn.x) > 0.5 ? lp.zy : lp.xy);
	vec2 t = uv / koko;
	vec2 w = max(fwidth(t), vec2(0.0001));
	vec2 id = floor(t);
	float fw = max(w.x, w.y);
	float d = 1.0 - smoothstep(0.4, 1.2, fw);
	float kivi = vn(uv * 9.0 + h21(id) * 40.0) * 0.55 + mix(0.5, vn(uv * 55.0), 1.0 - smoothstep(0.25, 0.9, fw * koko * 55.0)) * 0.45;
	vec3 col = mix(mix(tumma, vaalea, 0.4), mix(tumma, vaalea, clamp(kivi * 0.9 + (h21(id + 0.7) - 0.5) * 0.5, 0.0, 1.0)), d);
	float s = clamp(sauma(t.x + 0.01, 0.02, w.x) + sauma(t.y + 0.01, 0.02, w.y), 0.0, 1.0);
	col = mix(col, laasti, s * 0.85);
	float vaha = 0.75 + 0.25 * vn(uv * 0.9 + 5.0);
	ALBEDO = col;
	ROUGHNESS = 0.36 + 0.25 * s + 0.1 * (1.0 - vaha);
	SPECULAR = 0.3;
	if (kiilto > 0.0 && wn.y > 0.5) {
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 r = vec3(-v.x, max(v.y, 0.02), -v.z);
		r.xz += (vec2(vn(uv * 7.0), vn(uv * 7.0 + 31.0)) - 0.5) * 0.05;  // laattojen pieni aaltoilu
		float tz = r.z < 0.0 ? (-sali.z - lp.z) / r.z : (sali.z - lp.z) / max(r.z, 0.0001);
		float tx = r.x < 0.0 ? (-sali.x - lp.x) / r.x : (sali.x - lp.x) / max(r.x, 0.0001);
		float ty = sali.y / r.y;
		vec3 h = lp + r * min(tz, min(tx, ty));
		float pe = 0.12 + 0.05 * min(tz, min(tx, ty));  // epätarkkuus kasvaa matkan mukana
		vec3 heij = vec3(0.62, 0.6, 0.55);
		if (tx < tz && r.x < 0.0) {
			// Vasen sivu: sivukäytävän ikkunat, valkoinen palkkiseinä ja kattoikkunanauha.
			float ala = smoothstep(0.9 - pe, 0.9 + pe, h.y) * (1.0 - smoothstep(2.4 - pe, 2.4 + pe, h.y));
			float nauha = smoothstep(5.0 - pe, 5.0 + pe, h.y);
			heij += vec3(0.5, 0.52, 0.54) * ala + vec3(1.5, 1.45, 1.3) * nauha;
		}
		// Katto vaihtuu seinään liukuen: jyrkkä raja näkyisi vahassa kovareunaisena läikkänä.
		heij = mix(vec3(0.34, 0.22, 0.11), heij, smoothstep(0.75, 1.5, ty / min(tx, tz)));
		float f = 0.045 + 0.6 * pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0);
		EMISSION = heij * f * kiilto * vaha * (1.0 - 0.7 * s);
	}
}
