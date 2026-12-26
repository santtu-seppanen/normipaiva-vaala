shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Veturitallin pinnat (veturitalli_sali.gd): laji 0 = tiiliseinä, jonka alaosassa on lohkeillut kalkkimaali ja yläosassa savun noki,
// 1 = betonilattia öljyläikkineen ja halkeamineen. ofs = palan paikka huoneessa, joten kuvio jatkuu palasta toiseen. Saumat suodatetaan pikselin
// koon mukaan (sama tapa kuin bricks.gdshader).
uniform int laji = 0;
uniform vec3 ofs = vec3(0.0);
uniform vec3 tiili : source_color = vec3(0.36, 0.15, 0.10);
uniform vec3 laasti : source_color = vec3(0.45, 0.42, 0.37);
uniform vec3 kalkki : source_color = vec3(0.66, 0.65, 0.58);
uniform vec3 betoni : source_color = vec3(0.30, 0.29, 0.27);
uniform float kalkin_y = 1.55;
varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}

float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}
float koh(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return koh(p) * 0.5 + koh(p * 2.1 + 3.7) * 0.28 + koh(p * 4.3 + 9.1) * 0.15 + koh(p * 8.9 + 1.3) * 0.07; }
float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

void fragment() {
	if (laji == 0) {
		float u = abs(ln.x) > abs(ln.z) ? lp.z : lp.x;
		vec2 p = vec2(u / 0.27, lp.y / 0.0755);
		vec2 w = max(fwidth(p), vec2(0.0001));
		float row = floor(p.y);
		p.x += mod(row, 2.0) * 0.5;
		vec2 cell = floor(p);
		float s = clamp(sauma(p.x, 0.045, w.x) + sauma(p.y, 0.14, w.y), 0.0, 1.0);
		float fw = max(w.x, w.y);
		float detail = 1.0 - smoothstep(0.25, 0.7, fw);
		float tone = h21(cell) * 0.55 - 0.25;
		float karhe = fbm(vec2(u, lp.y) * 38.0);
		vec3 c = tiili * (1.0 + tone * detail) * (0.78 + 0.44 * karhe);
		c = mix(c, laasti * (0.7 + 0.4 * karhe), mix(0.17, s, detail));
		// Kalkkimaali alhaalla: reuna epätasainen, lohkeamia, saumat kuultavat läpi
		float raja = kalkin_y + 0.06 * (koh(vec2(u * 3.0, 1.0)) - 0.5);
		float lohki = smoothstep(0.50, 0.60, fbm(vec2(u * 1.7, lp.y * 2.3) + 11.0) + 0.10 * smoothstep(0.5, 0.0, lp.y));
		float m = (1.0 - smoothstep(raja - 0.012, raja, lp.y)) * (1.0 - lohki);
		vec3 k = kalkki * (0.80 + 0.28 * fbm(vec2(u, lp.y) * 6.0)) * (1.0 - 0.22 * s * detail);
		k *= mix(vec3(0.50, 0.46, 0.40), vec3(1.0), smoothstep(0.0, 0.55, lp.y + 0.25 * koh(vec2(u * 4.0, 7.0))));
		c = mix(c, k, m);
		// Veturin noki ylhäällä ja valumat
		float noki = smoothstep(2.2, 4.4, lp.y + 0.8 * fbm(vec2(u * 0.8, lp.y * 0.5)));
		c *= 1.0 - 0.55 * noki;
		c *= 1.0 - 0.18 * smoothstep(0.55, 0.8, koh(vec2(u * 7.0, lp.y * 0.35 + 5.0)));
		ALBEDO = c;
		ROUGHNESS = mix(0.92, 0.78, m);
		SPECULAR = 0.3;
		vec3 n = NORMAL;
		float hh = (karhe - 0.5) * 0.35 * detail - s * detail * 0.55 + m * 0.12;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, n);
		vec3 r2 = cross(n, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2) * 0.006;
		NORMAL = normalize(abs(det) * n - g);
	} else {
		vec2 q = lp.xz;
		float f = fbm(q * 1.3);
		vec3 c = betoni * (0.74 + 0.5 * f) * (0.92 + 0.16 * koh(q * 55.0));
		// Valusaumat, halkeamat, öljy ja kulkureitin kuluma
		vec2 sm = abs(fract(q / 2.6 + 0.5) - 0.5) * 2.6;
		vec2 fwq = fwidth(q);
		float saumat = max(smoothstep(0.006 + fwq.x, 0.004, sm.x), smoothstep(0.006 + fwq.y, 0.004, sm.y));
		c *= 1.0 - 0.45 * saumat;
		float hk = abs(fbm(q * 0.9 + 4.0) - 0.47);
		c *= 1.0 - 0.38 * smoothstep(0.0045 + fwq.x * 0.4, 0.0, hk) * smoothstep(0.45, 0.6, koh(q * 0.5 + 2.0));
		float oljy = smoothstep(0.56, 0.72, fbm(q * 0.75 + 21.0)) * smoothstep(3.4, 1.6, abs(q.y));
		c = mix(c, vec3(0.022, 0.020, 0.018), oljy * 0.78);
		c *= 1.0 - 0.35 * smoothstep(3.6, 4.1, abs(q.x));
		ALBEDO = c;
		ROUGHNESS = mix(0.86 - 0.14 * f, 0.36, oljy);
		SPECULAR = 0.35;
	}
}
