shader_type spatial;
render_mode diffuse_burley;
// Sotilaskodin salin pinnat (scripts/sotilaskoti.gd): laji 0 puhtaaksimuurattu tiili (v1 ja v2 = tiilen sävyt, v3 = sauma),
// 1 lakattu ponttilauta (v1 = puu; seinässä laudat pystyyn, katossa Z:n suuntaan), 2 vinyylilaatta (v1 ja v2 shakkina, v3 = sauma).
// Kuviot suodatetaan pikselin koon mukaan (fwidth) kuten sali_seina.gdshaderissa: sali näkyy lisäkameroista yhdeksän metrin
// päästä ja takaseinän paneeli pelin kamerasta loivassa kulmassa, jolloin kalusteet.gd:n suodattamaton sauma ja syy väreilevät.
// Värit tulevat vain source_color-uniformeista ja kertoimista, joten sRGB-muunnosta ei tarvita (docs/kehitys.md).
// ofs = palan paikka huoneessa (sisustus.gd pinta), joten kuvio jatkuu palasta toiseen.

uniform int laji = 0;
uniform vec3 v1 : source_color = vec3(0.5, 0.2, 0.14);
uniform vec3 v2 : source_color = vec3(0.6, 0.27, 0.18);
uniform vec3 v3 : source_color = vec3(0.7, 0.68, 0.63);
uniform float koko = 0.285;     // tiilen pituus saumoineen, laudan leveys tai laatan sivu (m)
uniform float korkeus = 0.085;  // tiilen korkeus saumoineen
uniform float likaa = 0.12;
uniform float karheus = 0.9;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;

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

// Jaksollisen sauman (leveys a jaksosta 1) peitto w:n levyiseltä alueelta kohdan x ympäriltä.
float sauma(float x, float a, float w) {
	float x0 = x - w * 0.5;
	float x1 = x + w * 0.5;
	return clamp((floor(x1) * a + min(fract(x1), a) - floor(x0) * a - min(fract(x0), a)) / w, 0.0, 1.0);
}

// Limitetty tiili: tiilien sävyerot ja rakeisuus häipyvät keskiväriin, kun pikseli peittää ison osan tiilestä.
vec3 tiilet(vec2 uv, vec2 duv) {
	vec2 p = uv / vec2(koko, korkeus);
	vec2 w = duv / vec2(koko, korkeus);
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 id = floor(p);
	float d = 1.0 - smoothstep(0.3, 0.9, max(w.x, w.y));
	float s = clamp(sauma(p.x + 0.021, 0.042, w.x) + sauma(p.y + 0.07, 0.14, w.y), 0.0, 1.0);
	float d_rae = 1.0 - smoothstep(0.25, 0.9, w.x * koko * 60.0);
	float rae = mix(0.5, vn(uv * 60.0), d_rae);
	vec3 kivi = mix(v1, v2, h21(id * 1.3)) * (0.88 + 0.22 * rae);
	vec3 keski = mix(v1, v2, 0.5) * 0.99;
	return mix(mix(keski, kivi, d), v3 * (0.94 + 0.1 * rae), s);
}

// Ponttilauta: lautojen sävyerot, pitkä syy, oksat ja tumma ponttiura.
vec3 laudat(vec2 uv, vec2 duv) {
	float u = uv.x / koko;
	float w = duv.x / koko;
	float i = floor(u);
	float fx = fract(u);
	float d = 1.0 - smoothstep(0.35, 1.1, w);
	float d_syy = 1.0 - smoothstep(0.25, 0.9, w * koko * 85.0);
	float syy = mix(0.5, vn(vec2(uv.x * 85.0 + i * 5.1, uv.y * 2.4 + i * 1.7)), d_syy) * 0.65 + vn(vec2(uv.x * 23.0 + i, uv.y * 0.9)) * 0.35;
	vec3 lau = v1 * (0.86 + 0.24 * h21(vec2(i, 5.3))) * (0.86 + 0.26 * syy);
	vec2 o = vec2(fx - 0.3 - 0.4 * h21(vec2(i, 2.0)), fract(uv.y * 0.7 + h21(vec2(i, 9.0))) - 0.5) * vec2(koko, 1.43);
	float oksa = (1.0 - smoothstep(0.005, 0.013, length(o * vec2(1.0, 0.7)))) * d_syy;
	lau *= 1.0 - 0.4 * oksa;
	vec3 col = mix(v1 * 0.97, lau, d);
	col *= 1.0 - 0.5 * sauma(u + 0.035, 0.07, w);
	return col;
}

// Vinyylilaatta: kaksi sävyä shakkina, laatassa marmorijuovat vuorotellen eri suuntaan, kapea tumma sauma.
vec3 laatat(vec2 uv, vec2 duv) {
	vec2 t = uv / koko;
	vec2 w = duv / koko;
	vec2 id = floor(t);
	float fw = max(w.x, w.y);
	float d = 1.0 - smoothstep(0.4, 1.2, fw);
	float alt = mod(id.x + id.y, 2.0);
	vec2 q = alt < 0.5 ? uv : uv.yx;
	float d_m = 1.0 - smoothstep(0.25, 0.9, fw * koko * 45.0);
	float marm = mix(0.5, vn(vec2(q.x * 5.0 + id.y * 3.1, q.y * 45.0 + id.x * 1.7)) * 0.6 + vn(q * 130.0) * 0.4, d_m);
	vec3 laatta = mix(v1, v2, alt) * (0.95 + 0.07 * h21(id * 1.7)) * (0.9 + 0.2 * marm);
	vec3 col = mix(mix(v1, v2, 0.5), laatta, d);
	float s = max(sauma(t.x + 0.006, 0.012, w.x), sauma(t.y + 0.006, 0.012, w.y));
	return mix(col, v3, s * 0.85);
}

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}

void fragment() {
	bool vaaka = abs(ln.y) > 0.5;
	vec2 uv = vaaka ? lp.xz : (abs(ln.x) > 0.5 ? lp.zy : lp.xy);
	vec2 duv = max(fwidth(uv), vec2(0.00001));  // pikselin koko pinnalla (m); lasketaan ennen haarautumista
	vec3 col;
	float rough = karheus;
	if (laji == 0) {
		col = tiilet(uv, duv);
	} else if (laji == 1) {
		col = laudat(uv, duv);
	} else {
		col = laatat(uv, duv);
		// Vaha kulunut himmeäksi kulkureiteiltä.
		rough = karheus + 0.22 * smoothstep(0.35, 0.8, vn(lp.xz * 0.6 + 3.0));
		col *= 0.95 + 0.08 * vn(lp.xz * 0.8 + 11.0);
	}
	if (!vaaka) {
		// Lika: tahrat ja kulunut alareuna.
		float tahra = smoothstep(0.55, 0.9, vn(uv * 1.3 + 7.0));
		col *= 1.0 - likaa * 0.3 * tahra;
		col *= mix(1.0 - likaa * 0.6, 1.0, smoothstep(0.0, 0.3, lp.y));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
