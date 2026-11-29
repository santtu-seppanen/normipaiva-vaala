shader_type spatial;
// Kajaanin linnan sekaladottu luonnonkivi ja sen sukulaiset (kajaani.gd _build_ruins, _build_linnansilta):
// harmaa, tumma ja punertava graniitti ohuin vaalein saumoin (muurit), hakatut graniittilohkot (sillan pilarit,
// rannan laiturimuuri) ja mukulakiveys (vaakapinnat). Pinnan koordinaatit UV:ssä metreinä: pystypinnoilla
// (vaakasuunta pinnan suuntaan tai kaaren pituus, korkeus), vaakapinnoilla (x, z); näin kivet eivät veny ja jatkuvat
// tornin kaarella. irregular 0 = hakatut lohkot suorissa riveissä, 1 = luonnonkivi (vaihtelevat rivit ja pituudet).
// Saumojen kohokuvio pinnan normaaliin ruudun derivaatoista; kaukana sävy tasoittuu keskiarvoon.

uniform vec3 stone_a : source_color = vec3(0.54, 0.54, 0.53);  // harmaa graniitti
uniform vec3 stone_b : source_color = vec3(0.67, 0.56, 0.48);  // punertava graniitti
uniform vec3 stone_c : source_color = vec3(0.40, 0.41, 0.42);  // tumma kivi
uniform float b_share = 0.28;
uniform float c_share = 0.2;
uniform vec3 mortar : source_color = vec3(0.66, 0.63, 0.58);
uniform float row_h = 0.4;
uniform float stone_len = 0.6;
uniform float irregular = 1.0;
uniform float joint_w = 0.03;
uniform float tone_var = 0.12;
uniform float rim = 0.14;  // kiven reunan tummuminen saumaa kohti
uniform float bump = 1.0;
uniform bool use_vcol = true;
uniform float vcol_scale = 1.12;  // pistevärit ovat 0..1: sävy 0,82–0,92 ja vaalea kivipalkki 1,0
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 wnrm;

void vertex() {
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Väli [k, k+1] siirretyin rajoin: palauttaa (solu, osuus solussa 0..1, solun leveys yksikköinä).
vec3 cell(float x, float row, float jit) {
	float k = floor(x);
	float f = x - k;
	float b0 = jit * (hash(vec2(k, row)) - 0.5);
	float b1 = jit * (hash(vec2(k + 1.0, row)) - 0.5);
	float c = k;
	float x0 = b0;
	float x1 = 1.0 + b1;
	if (f < b0) {
		c = k - 1.0;
		x0 = jit * (hash(vec2(k - 1.0, row)) - 0.5) - 1.0;
		x1 = b0;
	} else if (f > 1.0 + b1) {
		c = k + 1.0;
		x0 = 1.0 + b1;
		x1 = 2.0 + jit * (hash(vec2(k + 2.0, row)) - 0.5);
	}
	return vec3(c, clamp((f - x0) / max(x1 - x0, 0.05), 0.0, 1.0), x1 - x0);
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec2 p = UV;
	float big = texture(noise_tex, p * 0.031).r - 0.5;
	// Rivit: luonnonkivessä eri korkuisia ja aaltoilevia.
	float yy = p.y / row_h + irregular * (0.18 * sin(p.x * 0.7 + big * 3.0) + 0.5 * big);
	vec3 ry = cell(yy, 17.3, 0.55 * irregular);
	float r = ry.x;
	float fy = ry.y;
	float rh = ry.z * row_h;
	float slen = stone_len * (1.0 + irregular * (hash(vec2(r, 9.1)) - 0.5) * 0.9);
	float xx = p.x / slen + hash(vec2(r, 3.7)) * 7.0 + (irregular < 0.5 ? mod(r, 2.0) * 0.5 : 0.0);
	vec3 cx = cell(xx, r, 0.7 * irregular + 0.06);
	float c = cx.x;
	float sx = cx.y;
	float w_m = cx.z * slen;
	float dx = min(sx, 1.0 - sx) * w_m;
	float dy = min(fy, 1.0 - fy) * rh;
	float rr = mix(0.015, 0.08, irregular);
	float edge = min(dx, dy);
	if (dx < rr && dy < rr) {
		edge = rr - length(vec2(rr - dx, rr - dy));
	}
	float jw = joint_w * (0.7 + 0.6 * hash(vec2(c, r) + 0.31));
	float is_joint = 1.0 - smoothstep(jw * 0.5, jw, edge);
	// Kiven sävy: harmaa, tumma tai punertava graniitti, kirkkausvaihtelu ja rakeisuus.
	float hc = hash(vec2(c, r) + 7.13);
	vec3 st = stone_a;
	if (hc < c_share) {
		st = stone_c;
	} else if (hc < c_share + b_share) {
		st = stone_b;
	}
	float tone = (hash(vec2(c, r) + 1.7) - 0.5) * 2.0 * tone_var;
	float grain = texture(noise_tex, p * 0.9).r - 0.5;
	float speck = texture(noise_tex, p * 3.7 + vec2(0.37, 0.11)).r - 0.5;
	st *= 1.0 + tone + grain * 0.14 + speck * 0.18;
	// Vaalea yläreuna ja reunan varjo (kivi pullistuu saumasta).
	float vert = 1.0 - step(0.7, abs(n.y));
	float shade = 1.0 + 0.08 * (fy - 0.5) * vert;
	shade *= mix(1.0 - rim, 1.0, smoothstep(jw, jw + 0.06, edge));
	st *= shade;
	vec3 mo = mortar * (1.0 + grain * 0.2) * mix(0.8, 1.0, smoothstep(0.0, jw * 0.6, edge));
	vec3 col = mix(st, mo, is_joint);
	float fw = max(fwidth(p.x / slen), fwidth(p.y / row_h));
	float detail = 1.0 - smoothstep(0.3, 0.8, fw);
	vec3 avg = mix(mix(mix(stone_a, stone_b, b_share), stone_c, c_share), mortar, 0.1);
	col = mix(avg * (1.0 + big * 0.2), col, detail);
	if (use_vcol) {
		col *= COLOR.rgb * vcol_scale;
	}
	ALBEDO = col;
	ROUGHNESS = 0.92;
	// Kohokuvio: kivi koholla, sauma painuu (korkeus hgt, ruudun derivaatoista normaaliin).
	float hgt = smoothstep(0.0, jw + 0.05, edge) * 0.03 + speck * 0.004;
	hgt *= bump * detail;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 nn = normalize(NORMAL);
	vec3 r1 = cross(dpdy, nn);
	vec3 r2 = cross(nn, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
	NORMAL = normalize(abs(det) * nn - grad);
}
