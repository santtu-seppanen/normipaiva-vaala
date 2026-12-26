shader_type spatial;
render_mode cull_disabled;
// Uintikilpailun lähivesi (uinti_game.gd): jokivesi, jonka läpi näkyy ruskeaan humukseen himmenevä pohja ja uimari.
// Pinnassa ovat virran väreet, uimareiden vanavesi ja molskahdusten renkaat vaahtoineen. Reunoilla kuvio muuttuu samaksi
// kuin ympäröivä vesi (water.gdshader), joten aukon raja ei näy.

uniform vec3 deep : source_color = vec3(0.06, 0.16, 0.24);
uniform vec3 shallow : source_color = vec3(0.3, 0.46, 0.55);
uniform vec3 humus : source_color = vec3(0.075, 0.115, 0.105);
uniform vec3 taivas : source_color = vec3(0.36, 0.5, 0.6);
uniform vec3 himmennys = vec3(0.95, 1.2, 1.9);  // valon vaimeneminen metrillä: sininen katoaa ensin
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruutu : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D syvyys : hint_depth_texture, filter_nearest;
uniform vec2 puoli = vec2(38.0, 13.0);
uniform float reuna = 6.0;
uniform vec2 keski = vec2(0.0);  // laatan keskikohta pelin kehyksessä
uniform vec4 uimari[3];  // x, z, vauhti, vaahto
uniform vec4 rengas[8];  // x, z, ikä, voima (0 = ei ole)

varying vec3 wpos;
varying vec2 lp;  // pelin kehyksessä (x uintisuuntaan)
varying vec2 mp;  // laatan omassa kehyksessä

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mp = VERTEX.xz;
	lp = VERTEX.xz + keski;
}

float waves(vec2 p) {
	return texture(noise_tex, p * 0.06 + vec2(TIME * 0.012, TIME * 0.007)).r
		+ texture(noise_tex, p * 0.11 - vec2(TIME * 0.009, -TIME * 0.013)).r;
}

// Virran väreet: pitkä maininki ja kaksi pienempää kerrosta, jotka valuvat myötävirtaan.
float vire(vec2 p) {
	vec2 v = vec2(TIME * 0.11, 0.0);
	return texture(noise_tex, (p - v) * vec2(0.055, 0.1)).r * 0.055
		+ texture(noise_tex, (p - v * 1.7).yx * vec2(0.27, 0.17) + 0.37).r * 0.022
		+ texture(noise_tex, (p - v * 2.4) * vec2(0.52, 0.8) + 0.71).r * 0.0085;
}

float jalki(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		vec4 u = uimari[i];
		if (u.z < 0.05) {
			continue;
		}
		float dx = u.x - p.x;
		float w = abs(p.y - u.y);
		h += 0.016 * u.z * exp(-dx * dx * 5.0 - w * w * 9.0);  // keulakumpu
		float t = max(dx, 0.0);
		float on = smoothstep(-0.3, 0.35, dx);
		float g = (w - 0.12 - 0.3 * t) / (0.1 + 0.045 * t);
		h += on * u.z * 0.013 * exp(-t * 0.24) * exp(-g * g) * cos(g * 2.6);
		float s = w / (0.22 + 0.24 * t);
		h += on * u.z * 0.006 * exp(-t * 0.4) * exp(-s * s) * cos(dx * 7.0);
	}
	for (int i = 0; i < 8; i++) {
		vec4 k = rengas[i];
		if (k.w <= 0.0) {
			continue;
		}
		float r = distance(p, k.xy);
		float f = (r - 0.2 - k.z * 1.15) / (0.22 + k.z * 0.16);
		h += k.w * 0.03 * exp(-k.z * 1.1) * exp(-f * f) * cos(f * 4.5);
	}
	return h;
}

float vaahto(vec2 p) {
	float v = 0.0;
	for (int i = 0; i < 3; i++) {
		vec4 u = uimari[i];
		float dx = u.x - p.x;
		float w = abs(p.y - u.y);
		float s = w / (0.2 + 0.07 * max(dx, 0.0));
		v += u.w * smoothstep(-0.5, 0.6, dx) * exp(-max(dx, 0.0) * 0.55) * exp(-s * s);
	}
	for (int i = 0; i < 8; i++) {
		vec4 k = rengas[i];
		float r = distance(p, k.xy) / (0.35 + k.z * 0.45);
		v += min(k.w, 1.6) * exp(-k.z * 1.5) * exp(-r * r) * step(0.001, k.w);
	}
	return v;
}

// Ruudulla näkyvän pisteen paikka kamerasta. Syvyys on Vulkanissa 0–1, OpenGL:ssä (selain) se muunnetaan välille -1–1.
vec4 nakyva(mat4 inv, vec2 uv) {
	float z = texture(syvyys, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	return inv * vec4(uv * 2.0 - 1.0, z, 1.0);
}

void fragment() {
	// Ympäröivä vesi.
	vec2 q = wpos.xz;
	float a = waves(q);
	vec3 nk = normalize(vec3(-(waves(q + vec2(0.15, 0.0)) - a) * 5.0, 1.0, -(waves(q + vec2(0.0, 0.15)) - a) * 5.0));
	vec2 r = puoli - abs(mp);
	float lahi = smoothstep(0.0, reuna, min(r.x, r.y));
	// Lähivesi: korkeuden kaltevuus kehyksessä, kierretään maailmaan mallin mukana.
	float e = 0.05;
	float h0 = vire(lp) + jalki(lp);
	float hx = vire(lp + vec2(e, 0.0)) + jalki(lp + vec2(e, 0.0));
	float hz = vire(lp + vec2(0.0, e)) + jalki(lp + vec2(0.0, e));
	float kauko = 1.0 / (1.0 + length(VERTEX) * 0.045);
	vec3 nl = vec3(-(hx - h0) / e * kauko, 1.0, -(hz - h0) / e * kauko);
	vec3 nlw = normalize((MODEL_MATRIX * vec4(nl, 0.0)).xyz);
	vec3 nw = normalize(mix(nk, nlw, lahi));
	vec3 n = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = n;
	float cosi = clamp(dot(n, VIEW), 0.0, 1.0);
	float fk = pow(1.0 - cosi, 4.0);
	float fres = 0.025 + 0.975 * pow(1.0 - cosi, 5.0);

	// Pinnan alla näkyvä: taittunut ruutu, joka vaimenee matkan mukaan.
	vec2 taitto = (n.xy - normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz).xy) * 0.055;
	vec2 uv = SCREEN_UV + taitto * lahi;
	vec4 s = nakyva(INV_PROJECTION_MATRIX, uv);
	float d = -s.z / s.w + VERTEX.z;
	if (d < 0.0) {  // taittunut näyte osui pinnan yläpuolella olevaan
		uv = SCREEN_UV;
		s = nakyva(INV_PROJECTION_MATRIX, uv);
		d = max(-s.z / s.w + VERTEX.z, 0.0);
	}
	d *= length(VERTEX) / max(-VERTEX.z, 0.001);
	vec3 lapi = exp(-himmennys * d) * lahi * (1.0 - fres);
	float f = vaahto(lp);
	float kuvio = texture(noise_tex, lp * vec2(1.1, 1.6) - vec2(TIME * 0.05, 0.0)).r * 0.6 + texture(noise_tex, lp.yx * 3.1).r * 0.4;
	f = smoothstep(1.02 - f, 1.3 - f, kuvio + 0.12) * clamp(f * 2.0, 0.0, 1.0);
	vec3 ymp = mix(deep, shallow, fk);
	vec3 oma = mix(humus * (1.0 - lapi), taivas, fres);
	ALBEDO = mix(mix(ymp, oma, lahi), vec3(0.88, 0.93, 0.94), f * 0.85);
	EMISSION = textureLod(ruutu, uv, 0.0).rgb * lapi * (1.0 - f * 0.85);
	ROUGHNESS = mix(mix(0.04, 0.07, lahi), 0.7, f);
	SPECULAR = mix(0.9, 0.3, f);
}
