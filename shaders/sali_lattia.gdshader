shader_type spatial;
render_mode diffuse_burley;
// Liikuntasalin lamelliparketti (mosaiikkiparketti): ruudut vuorotellen pitkittäin ja poikittain, ruudussa viisi lamellia, lakattu pinta.
// Sama kuvio kuin kalusteet.gd:n lattialajissa 1, mutta suodatettuna pikselin koon mukaan (fwidth): iso sali näkyy pelissä 20 metrin
// päästä, jolloin suodattamaton sauma ja sävyvaihtelu väreilevät kameran liikkuessa. Kaukana kuvio häipyy keskiväriin.
// ofs = palan paikka huoneessa (sisustus.gd pinta), joten kuvio jatkuu palasta toiseen.

uniform vec3 v1 : source_color = vec3(0.8, 0.6, 0.35);
uniform vec3 v2 : source_color = vec3(0.7, 0.49, 0.26);
uniform float koko = 0.16;       // ruudun sivu (m)
uniform float lamelleja = 5.0;
uniform vec3 ofs = vec3(0.0);
uniform float tayte = 0.0;        // 1 = sali lamppujen valossa: taivaan sininen täytevalo pois, lämmin tilalle (Oulujärven lava)
varying vec3 lp;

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

void vertex() {
	lp = VERTEX + ofs;
}

void fragment() {
	vec2 t = lp.xz / koko;
	vec2 w = max(fwidth(t), vec2(0.0001));
	float fw = max(w.x, w.y);
	vec2 id = floor(t);
	vec2 f = fract(t);
	float alt = mod(id.x + id.y, 2.0);
	float along = alt < 0.5 ? f.x : f.y;
	float across = alt < 0.5 ? f.y : f.x;
	float wa = (alt < 0.5 ? w.y : w.x) * lamelleja;
	float strip = floor(across * lamelleja);
	// Lamellien ja ruutujen yksityiskohdat häipyvät, kun pikseli peittää niistä ison osan.
	float d_lam = 1.0 - smoothstep(0.35, 1.1, fw * lamelleja);
	float d_ruutu = 1.0 - smoothstep(0.4, 1.2, fw);
	float tone = h21(id * 4.0 + vec2(strip, alt * 7.0));
	float d_syy = 1.0 - smoothstep(0.25, 0.9, fw * 60.0);
	float syy = mix(0.5, vn(vec2(along * 3.0 + strip * 5.3, across * 60.0 + id.x * 1.7)), d_syy);
	vec3 keski = mix(v1, v2, 0.36);
	vec3 lam = mix(v1, v2, tone * 0.72) * (0.9 + 0.2 * syy);
	// Ruutu: syyn suunta vaihtuu, joten lakka heijastaa vuororuuduista hieman eri tavalla.
	vec3 ruutu = keski * (1.0 + (alt - 0.5) * 0.07 + (h21(id * 1.7 + 3.1) - 0.5) * 0.07);
	vec3 col = mix(keski, mix(ruutu, lam, d_lam), d_ruutu);
	// Saumat: lamellien välit ja ruutujen reunat, peitto laskettu pikselin alalta.
	float s_lam = sauma(across * lamelleja + 0.035, 0.07, max(wa, 0.0001));
	float s_ruutu = max(sauma(t.x + 0.012, 0.024, w.x), sauma(t.y + 0.012, 0.024, w.y));
	col *= 1.0 - 0.3 * clamp(s_lam + s_ruutu, 0.0, 1.0);
	// Lakka: kulunut himmeämmäksi laikuittain, ja koko lattiassa loivaa sävyeroa.
	float kulu = vn(lp.xz * 0.45 + 3.0);
	col *= 0.96 + 0.07 * vn(lp.xz * 0.8 + 11.0);
	ALBEDO = col;
	AO = 1.0 - 0.7 * tayte;
	EMISSION = col * vec3(0.50, 0.38, 0.25) * tayte;
	ROUGHNESS = 0.34 + 0.14 * smoothstep(0.35, 0.8, kulu);
}
