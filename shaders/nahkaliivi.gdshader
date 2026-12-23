shader_type spatial;
// Pentin nahkaliivi (amatoori_asu.gd liivi, docs/nahkaliivi.md): ruskea nahka, jossa punottu reuna, kaarrokkeet, painetut köynnökset,
// taskut ja selän kirjonta. Verkon tiedot kuten nahka.gdshaderissa:
//   UV2 = (etäisyys leikkausreunasta m, matka reunaa pitkin m), CUSTOM0 = (lepoasennon paikka xyz, osa).
// Osat: 0 ulkopinta, 1 vuori, 2 leikattu reuna.
// Kuviokartta (tools/liivi/kuvio.py): R korkeus, G kulta (0,6 lanka, 1 metalli), B tumma nahka; mitat metreinä lepoasennossa.
uniform vec4 nahka : source_color = vec4(0.3, 0.17, 0.08, 1.0);
uniform vec4 tumma : source_color = vec4(0.13, 0.065, 0.032, 1.0);
uniform vec4 vuori : source_color = vec4(0.3, 0.03, 0.05, 1.0);  // viininpunainen satiini
uniform vec4 lanka : source_color = vec4(0.88, 0.62, 0.24, 1.0);
uniform vec4 kulta : source_color = vec4(1.0, 0.74, 0.3, 1.0);
uniform sampler2D kuvio : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 kartta_mitta = vec3(1.0, 1.0, 0.0);  // lepoasennon x-kerroin, y-kerroin ja y-siirto kartan mittoihin
uniform float punos = 0.0075;  // punotun reunan leveys (m)
uniform float tikki = 0.0118;  // kultatikki reunasta (m)
uniform float side_z = 0.02;  // etukappaleen ja selän raja (sivu- ja olkasauma), sama kuin kuviokartassa
uniform float syvyys = 0.0011;  // kohokuvion korkeus (m) kartan ääriarvossa
varying vec4 rest;
varying vec2 rn;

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

vec2 kartta(vec3 p, bool etu) {
	float x = etu ? abs(atan(p.x, p.z - side_z)) * 0.15 : 0.44 - p.x * kartta_mitta.x;
	return vec2(x / 0.64, (1.56 - (p.y * kartta_mitta.y + kartta_mitta.z)) / 0.54);
}

// Punottu reuna: nahkanauha kiertää reunan yli vinosti. x = säikeen korkeus 0..1.
float punos_h(vec2 r) {
	float t = fract(r.y / 0.0078 + r.x / punos * 0.55);
	return sqrt(max(1.0 - pow(abs(t * 2.0 - 1.0), 2.4), 0.0)) * (1.0 - 0.5 * smoothstep(punos * 0.6, punos, r.x));
}

// Tikkirivi: x = lanka 0..1, d = etäisyys rivistä, u = matka riviä pitkin.
float tikkirivi(float d, float u) {
	float t = fract(u / 0.0052);
	return (1.0 - smoothstep(0.00045, 0.0008, abs(d))) * smoothstep(0.2, 0.3, t) * (1.0 - smoothstep(0.9, 1.0, t));
}

void vertex() {
	rest = CUSTOM0;
	rn = UV2;
}

void fragment() {
	int part = int(rest.w + 0.5);
	vec3 p = rest.xyz;
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec2 rx = dFdx(rn);
	vec2 ry = dFdy(rn);
	float d = rn.x;
	float rae = vnoise(p * 1500.0) * 0.55 + vnoise(p * 420.0) * 0.45;
	float laikku = vnoise(p * 38.0) * 0.6 + vnoise(p * 95.0) * 0.4;  // kuluneisuus isossa mitassa
	vec3 c = nahka.rgb * (0.86 + laikku * 0.24) * (0.9 + rae * 0.2);
	float r = 0.46 + (rae - 0.5) * 0.14;
	float cc = 0.35;
	float met = 0.0;
	if (part == 1) {
		c = vuori.rgb * (0.85 + 0.3 * vnoise(vec3(p.x * 900.0, p.y * 60.0, p.z * 900.0)));
		r = 0.38;
		cc = 0.0;
		if (d < punos) {  // punos näkyy vuorin puolella
			float ph = punos_h(rn);
			c = tumma.rgb * (0.5 + 0.7 * ph);
			r = 0.6;
		}
	} else if (part == 2) {  // punos kiertää reunan yli: himmeä, ettei kapea ylöspäin osoittava pinta heijasta taivasta
		float ph = punos_h(vec2(0.0, rn.y));
		c = tumma.rgb * (0.5 + 0.7 * ph);
		r = 0.85;
		cc = 0.0;
	} else {
		bool etu = p.z > side_z;
		vec2 uv = kartta(p, etu);
		vec2 ux = kartta(p + px, etu) - uv;
		vec2 uy = kartta(p + py, etu) - uv;
		float sisus = smoothstep(punos + 0.0004, punos + 0.0016, d);  // kuviot loppuvat punokseen
		vec3 k = textureGrad(kuvio, uv, ux, uy).rgb;
		float kx = textureGrad(kuvio, uv + ux, ux, uy).r;
		float ky = textureGrad(kuvio, uv + uy, ux, uy).r;
		float ph = punos_h(rn);
		float reuna = 1.0 - smoothstep(punos - 0.0003, punos, d);
		// Korkeudet metreinä ja niiden muutos viereiseen kuvapisteeseen.
		float h0 = (k.r - 0.5) * 2.0 * syvyys * sisus + ph * 0.0012 * reuna;
		float hx = (kx - 0.5) * 2.0 * syvyys * sisus + punos_h(rn + rx) * 0.0012 * reuna;
		float hy = (ky - 0.5) * 2.0 * syvyys * sisus + punos_h(rn + ry) * 0.0012 * reuna;
		vec3 n = normalize(NORMAL);
		vec3 vx = dFdx(VERTEX);
		vec3 vy = dFdy(VERTEX);
		vec3 r1 = cross(vy, n);
		vec3 r2 = cross(n, vx);
		float det = dot(vx, r1);
		vec3 g = sign(det) * ((hx - h0) * r1 + (hy - h0) * r2);
		NORMAL = normalize(abs(det) * n - g);
		// Tumma nahka, painanteiden patina ja kuluneet harjat.
		float ti = k.b * sisus;
		c = mix(c, tumma.rgb * (0.8 + rae * 0.4), ti * 0.9);
		c *= mix(0.55, 1.0, smoothstep(0.3, 0.5, mix(0.5, k.r, sisus)));
		c = mix(c, nahka.rgb * 1.35, 0.5 * smoothstep(0.62, 0.72, k.r) * (1.0 - smoothstep(0.1, 0.4, ti)) * sisus);
		// Punottu reuna ja sen vieressä painettu ura.
		c = mix(c, tumma.rgb * (0.45 + ph * 0.85), reuna);
		r = mix(r, 0.5, reuna);
		cc *= 1.0 - 0.6 * reuna;
		c *= 1.0 - 0.55 * (1.0 - smoothstep(0.0003, 0.0009, abs(d - 0.0088)));
		// Sivu- ja olkasauma.
		float dz = p.z - side_z;
		c *= 1.0 - 0.6 * (1.0 - smoothstep(0.0003, 0.001, abs(dz)));
		// Kulta: tikit ja kirjonta (lanka), tähdet, renkaat ja solki (metalli).
		float s = max(tikkirivi(d - tikki, rn.y), tikkirivi(abs(dz) - 0.0042, p.y + p.x) * step(tikki, d));
		s = max(s, smoothstep(0.3, 0.55, k.g) * sisus);
		float m = smoothstep(0.74, 0.92, k.g) * sisus;
		float kiilto = mix(0.55, 1.1, smoothstep(0.5, 0.85, k.r));
		c = mix(c, lanka.rgb * mix(kiilto, 0.95, step(k.g, 0.2)), s);
		r = mix(r, 0.48, s);
		met = 0.3 * s;
		c = mix(c, kulta.rgb, m);
		r = mix(r, 0.24, m);
		met = mix(met, 0.95, m);
		cc *= (1.0 - s) * (1.0 - 0.5 * ti);
	}
	ALBEDO = c;
	METALLIC = met;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	SPECULAR = part == 2 ? 0.2 : 0.5;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = 0.3;
}
