shader_type spatial;
// Kaupan näyteikkuna: lasin takana näkyy matala myymälä (sisätila lasketaan katselukulmasta, ei omaa geometriaa): hyllyt
// tavaroineen takaseinällä, vaalea katto loisteputkineen ja lattia. Lasi heijastaa taivasta. Verkko on ohut laatikko, jonka
// ulkopinta on +Z ja mitat metrejä; lattia ja katto annetaan laatikon keskikohdasta.
uniform float lattia = -1.2;
uniform float katto = 1.5;
uniform float syvyys = 2.6;
uniform float valo = 0.42;
uniform float vaihtelu = 0.0;  // 1 = liikkeen seinän ja vyön väri, hyllyväli ja puolityhjät hyllyt vaihtelevat noin liikkeen välein (12 m)
varying vec3 paikka;
varying vec3 silma;
varying float siemen;
varying flat float liike;

float arpa(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	paikka = VERTEX;
	silma = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	siemen = mod(floor(MODEL_MATRIX[3].x * 3.0 + MODEL_MATRIX[3].z * 7.0), 97.0);  // iso luku veisi arvan tarkkuuden
	vec2 ruutu = floor(MODEL_MATRIX[3].xz / 12.0);
	liike = fract(sin(dot(mod(ruutu, 61.0), vec2(12.9898, 78.233))) * 4375.85) * vaihtelu;
}

vec3 tavara(vec2 p) {
	float vali = 0.44 + 0.22 * fract(liike * 5.0);
	float r = floor(p.y / vali);
	float y = fract(p.y / vali);
	float lev = mix(0.11, 0.24, arpa(vec2(r, siemen)));
	float s = floor(p.x / lev);
	float x = fract(p.x / lev);
	float a = arpa(vec2(s, r + siemen));
	vec3 c = 0.5 + 0.42 * cos(6.2832 * (vec3(0.0, 0.33, 0.62) + arpa(vec2(floor(s / 3.0), r * 3.0 + siemen))));
	c = mix(c, vec3(0.95, 0.94, 0.9), 0.4 + 0.35 * a);
	float kork = 0.45 + 0.4 * a;
	float maski = step(0.08, y) * step(y, kork) * step(0.06, x) * step(x, 0.94);
	vec3 pohja = mix(vec3(0.52, 0.51, 0.48), vec3(0.8, 0.8, 0.78), step(y, 0.08));
	maski *= step(0.55 * fract(liike * 11.0), arpa(vec2(floor(s / 2.0), r * 7.0 + siemen)));
	return mix(pohja, c * mix(0.75, 1.0, smoothstep(0.1, 0.4, y)), maski);
}

void fragment() {
	vec3 d = normalize(paikka - silma);
	float kohti = max(-d.z, 0.03);
	float tz = syvyys / kohti;
	float ty = d.y > 0.0 ? (katto - paikka.y) / max(d.y, 0.0001) : (lattia - paikka.y) / min(d.y, -0.0001);
	float t = min(tz, ty);
	vec3 q = paikka + d * t;
	vec3 c;
	if (tz < ty) {
		float hy = q.y - lattia;
		c = tavara(vec2(q.x, hy));
		vec3 vyo = liike > 0.0 ? 0.36 + 0.30 * cos(6.2832 * (vec3(0.0, 0.36, 0.64) + liike * 1.7)) : vec3(0.62, 0.12, 0.1);
		if (hy > 1.76) {  // hyllyn yläpuolella valkoinen seinä ja punainen vyö
			c = mix(mix(vec3(0.86, 0.85, 0.81), vec3(0.80, 0.70, 0.52), step(0.6, fract(liike * 3.0))), vyo, step(1.86, hy) * step(hy, 2.02));
		}
		c *= mix(0.75, 1.0, (q.y - lattia) / (katto - lattia));
	} else if (d.y > 0.0) {
		float putki = smoothstep(0.1, 0.05, abs(fract(-q.z / 1.1) - 0.5) * 1.1) * step(fract(q.x / 1.7), 0.85);
		c = mix(vec3(0.62), vec3(1.6, 1.55, 1.45), putki);
	} else {
		vec2 l = step(vec2(0.03), fract(q.xz / 0.4));
		c = vec3(0.46, 0.44, 0.4) * mix(0.8, 1.0, l.x * l.y);
	}
	c *= mix(1.0, 0.6, clamp(-q.z / syvyys, 0.0, 1.0));
	float reuna = step(0.5, abs(NORMAL.z) + 1.0);  // sivupinnat samaa lasia
	ALBEDO = c * 0.3 * reuna;
	EMISSION = c * c * valo;
	if (OUTPUT_IS_SRGB) {  // OpenGL (selain): valaisematon osa sRGB:nä, muuten myymälä jää pimeäksi
		EMISSION = pow(EMISSION, vec3(1.0 / 2.2)) * 0.8;
	}
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
