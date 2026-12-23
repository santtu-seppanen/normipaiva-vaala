shader_type spatial;
render_mode cull_disabled;
// Pentin bootsit, vyö ja solki (scripts/pentin_asu.gd, docs/nahkaliivi.md): sama nahka, kultalanka ja patina kuin liivissä (nahkaliivi.gdshader).
//   UV = paikka kuviokartassa, CUSTOM0 = (lepoasennon paikka xyz, osa), UV2.x = kengän alkuperäinen korkeus (pohjan raja).
// Osat: 0 kuvioitu nahka, 1 bootsin terä (kuvion paikka lasketaan jalan ympäri), 2 vuori, 3 korko ja pohja, 4 solki (metalli), 5 tumma
// kantti, 6 sileä nahka (terän suun reunus).
// Kuviokartta (tools/liivi/pentin_kuvio.py): R korkeus, G kulta (0,6 lanka, 1 metalli), B tumma nahka.
uniform vec4 nahka : source_color = vec4(0.37, 0.205, 0.09, 1.0);
uniform vec4 tumma : source_color = vec4(0.13, 0.065, 0.032, 1.0);
uniform vec4 lanka : source_color = vec4(0.88, 0.62, 0.24, 1.0);
uniform vec4 kulta : source_color = vec4(1.0, 0.74, 0.3, 1.0);
uniform vec4 pohja : source_color = vec4(0.05, 0.03, 0.02, 1.0);
uniform sampler2D kuvio : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float syvyys = 0.0011;  // kohokuvion korkeus (m) kartan ääriarvossa
uniform vec2 jalka = vec2(0.112, 0.103);  // jalkaterän keskilinjan |x| kannassa ja kärjessä
varying vec4 rest;
varying float y0;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Terän kuvion paikka: kiertokulma jalan päältä sivulle ja matka kannasta kärkeen (pentin_kuvio.py K).
vec2 tera(vec3 p) {
	float dx = abs(abs(p.x) - mix(jalka.x, jalka.y, smoothstep(0.05, 0.24, p.z)));
	float kulma = atan(dx, max(p.y - 0.012, 0.001));
	return vec2((360.0 + min(kulma / 1.75, 1.0) * 209.0) / 1280.0, (8.0 + (0.245 - p.z) * 3000.0) / 1024.0);
}

void vertex() {
	rest = CUSTOM0;
	y0 = UV2.x;
}

void fragment() {
	int part = int(rest.w + 0.5);
	vec3 p = rest.xyz;
	float rae = vnoise(p * 1500.0) * 0.55 + vnoise(p * 420.0) * 0.45;
	float laikku = vnoise(p * 38.0) * 0.6 + vnoise(p * 95.0) * 0.4;
	vec3 c = nahka.rgb * (0.86 + laikku * 0.24) * (0.9 + rae * 0.2);
	float r = 0.44 + (rae - 0.5) * 0.14;
	float cc = 0.4;
	float met = 0.0;
	bool pohjaa = part == 3 || (part == 1 && y0 < 0.0045);
	if (part == 2) {
		c = vec3(0.42, 0.29, 0.17) * (0.8 + 0.3 * laikku);
		r = 0.75;
		cc = 0.0;
	} else if (pohjaa) {
		// Päällekkäin ladotut nahkalevyt: ohuet vaakaviivat koron kyljessä.
		float levy = smoothstep(0.25, 0.5, abs(fract(p.y / 0.0042) - 0.5));
		c = pohja.rgb * (0.8 + 0.6 * laikku) * mix(1.25, 0.6, levy * (part == 3 ? 1.0 : 0.0));
		r = 0.5;
		cc = 0.25;
	} else if (part == 5) {
		c = tumma.rgb * (0.85 + rae * 0.35);
	} else if (part == 6) {
		c *= 0.85;
		r = 0.6;
		cc = 0.1;
	} else {
		vec2 uv = part == 1 ? tera(p) : UV;
		vec2 ux = part == 1 ? tera(p + dFdx(p)) - uv : dFdx(UV);
		vec2 uy = part == 1 ? tera(p + dFdy(p)) - uv : dFdy(UV);
		vec3 k = textureGrad(kuvio, uv, ux, uy).rgb;
		float kx = textureGrad(kuvio, uv + ux, ux, uy).r;
		float ky = textureGrad(kuvio, uv + uy, ux, uy).r;
		float sy = syvyys * (part == 4 ? 1.5 : 1.0);
		vec3 n = normalize(NORMAL);
		vec3 vx = dFdx(VERTEX);
		vec3 vy = dFdy(VERTEX);
		vec3 r1 = cross(vy, n);
		vec3 r2 = cross(n, vx);
		float det = dot(vx, r1);
		vec3 g = sign(det) * ((kx - k.r) * 2.0 * sy * r1 + (ky - k.r) * 2.0 * sy * r2);
		NORMAL = normalize(abs(det) * n - g);
		if (part == 4) {  // solki: kohokuvio kirkas, syvänteet patinoituneet
			float ylhaalla = smoothstep(0.42, 0.78, k.r);
			c = mix(vec3(0.2, 0.095, 0.025), kulta.rgb * 1.05, ylhaalla * (1.0 - 0.35 * k.b));
			r = mix(0.55, 0.16, ylhaalla);
			met = mix(0.5, 0.9, ylhaalla);
			cc = 0.0;
		} else {
			c = mix(c, tumma.rgb * (0.8 + rae * 0.4), k.b * 0.9);
			c *= mix(0.55, 1.0, smoothstep(0.3, 0.5, k.r));
			c = mix(c, nahka.rgb * 1.35, 0.5 * smoothstep(0.62, 0.72, k.r) * (1.0 - smoothstep(0.1, 0.4, k.b)));
			float s = smoothstep(0.3, 0.55, k.g);
			float m = smoothstep(0.74, 0.92, k.g);
			c = mix(c, lanka.rgb * mix(0.55, 1.1, smoothstep(0.5, 0.85, k.r)), s);
			r = mix(r, 0.48, s);
			met = 0.3 * s;
			c = mix(c, kulta.rgb, m);
			r = mix(r, 0.24, m);
			met = mix(met, 0.95, m);
			cc *= (1.0 - s) * (1.0 - 0.5 * k.b);
			if (part == 1) {  // pohjan yläpuolella reunostikki ja kävelyn pöly
				float d = abs(y0 - 0.0085);
				c = mix(c, tumma.rgb * 0.7, 1.0 - smoothstep(0.0045, 0.0065, y0));
				c = mix(c, vec3(0.42, 0.36, 0.28), 0.16 * (1.0 - smoothstep(0.0, 0.035, p.y)) * laikku);
			}
		}
	}
	ALBEDO = c;
	METALLIC = met;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = 0.3;
}
