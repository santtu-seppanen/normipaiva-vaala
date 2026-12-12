## Kalusteet ja huoneiden pinnat (luku 6: oma kämppä ja muuttopäivä). Staattiset rakentajat palauttavat Node3D:n.
## Sopimus kaikille: juuri on lattian tasolla (y = 0) ja keskellä vaakatasossa; paikallinen +Z on kalusteen etupuoli
## (istujan polvet, jääkaapin ovi, puhelimen näppäimet, julisteen kuva). Pitkät kalusteet (sänky, patja) ovat
## X-akselin suuntaisia: tyyny- tai pääty on puolella `tyyny` (-1 = -X, +1 = +X), etureuna +Z.
## Istuttavat kalusteet (nojatuoli, sänky, patja) kertovat istumapaikkansa Seat.spot:lla (scripts/seat.gd), joten
## Pose.sit laskee asennon kalusteen mitoista. Kallistuvat osat johdetaan yhdestä kulmasta (NT_KALLISTUS, TU_KALLISTUS,
## JK_HAJONTA), ei erikseen arvatuista etumerkeistä.
## Käyttö: const K := preload("res://scripts/kalusteet.gd"); var tuoli := K.nojatuoli(); add_child(tuoli)

const B := preload("res://scripts/build.gd")
const Seat := preload("res://scripts/seat.gd")

# --- Mitat, joihin istuminen ja sijoittelu nojaavat ----------------------------------------------------------------

const NT_ISTUIN := 0.38  # nojatuolin istuintyynyn yläpinta: matala lepotuoli, reidet vaakasuorassa jalat ojossa (Pose RENTO)
const NT_KALLISTUS := 0.27  # selkänojan kallistus taaksepäin (rad): selkätyyny, selkälevy, pystypuut ja liina tästä
const NT_P0 := Vector3(0, 0.25, -0.27)  # selkätyynyn etualareuna (selkänojan kiertopiste)
const NT_ETU := 0.23  # istuintyynyn etureuna (z): istuinsyvyys selkätyynystä n. 0,46 m, polvi jää reunan yli
const SK_PATJA := 0.44  # sängyn patjan yläpinta
const SK_ISTUIN := 0.46  # sängyn päiväpeitteen yläpinta (istuin)
const SK_PUOLI := 0.495  # sängyn puolileveys helman ulkopintaan (etureuna z = +SK_PUOLI)
const PJ_YLA := 0.14  # lattiapatjan yläpinta
const PJ_PUOLI := 0.4  # lattiapatjan puolileveys
const PY_KORKEUS := 0.72  # pöydän kansi
const TU_ISTUIN := 0.45  # keittiötuolin istuin
const TU_KALLISTUS := 0.14  # keittiötuolin selkänojan kallistus (rad): tolpat, puut ja pinnat tästä
const JK_KORKEUS := 0.47  # jakkaran istuin
const JK_HAJONTA := 0.12  # jakkaran jalkojen kallistus ulospäin (rad), kaikki neljä tästä

# --- Varjostimet ----------------------------------------------------------------------------------------------------

const NOISE := """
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
"""

## Puu: syyt kappaleen pisimmän akselin suuntaan (akseli 0 = x, 1 = y, 2 = z), vuosilustot ja hieno syykuvio.
const PUU_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 vari : source_color = vec4(0.55, 0.36, 0.2, 1.0);
uniform int akseli = 0;
uniform float tiheys = 16.0;
uniform float karheus = 0.6;
varying vec3 lp;
#NOISE
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float a = lp.x;
	vec2 q = lp.yz;
	if (akseli == 1) { a = lp.y; q = lp.xz; }
	if (akseli == 2) { a = lp.z; q = lp.xy; }
	float d = q.x * 0.7 + q.y * 1.3;
	float w = vn(vec2(a * 1.7, d * 5.0));
	float ring = fract((d + w * 0.1 + a * 0.015) * tiheys);
	float g = smoothstep(0.0, 0.2, ring) * (1.0 - smoothstep(0.5, 1.0, ring));
	float fine = vn(vec2(a * 22.0, d * 140.0));
	ALBEDO = vari.rgb * (0.8 + 0.18 * g) * (0.9 + 0.14 * fine);
	ROUGHNESS = karheus;
}
"""

## Kangas: 0 tweed (pilkullinen villa), 1 raita (patjakangas), 2 ruutu (vahakangas, peitto), 3 räsymatto (poikittaiset
## raidat X:n mukaan), 4 kukkakangas (70-luvun pyörät), 5 sileä. kulu = kulunut vaalea kohta yläpinnan keskellä.
const KANGAS_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 v1 : source_color = vec4(0.4, 0.4, 0.3, 1.0);
uniform vec4 v2 : source_color = vec4(0.8, 0.8, 0.7, 1.0);
uniform vec4 v3 : source_color = vec4(0.6, 0.3, 0.2, 1.0);
uniform int laji = 0;
uniform float koko = 0.05;
uniform float kulu = 0.0;
varying vec3 lp;
varying vec3 ln;
#NOISE
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec2 uv = lp.xy;
	if (abs(ln.y) > 0.5) { uv = lp.xz; } else if (abs(ln.x) > 0.5) { uv = lp.zy; }
	vec3 col = v1.rgb;
	if (laji == 0) {
		float f1 = vn(uv * 70.0);
		float f2 = vn(uv * 31.0 + 3.7);
		col = v1.rgb * (0.84 + 0.28 * f1);
		col = mix(col, v2.rgb, smoothstep(0.72, 0.9, f2) * 0.45);
		col = mix(col, v3.rgb, smoothstep(0.75, 0.92, vn(uv * 47.0 + 9.1)) * 0.35);
	} else if (laji == 1) {
		float s = fract(uv.y / koko);
		col = mix(v1.rgb, v2.rgb, step(0.55, s));
		col = mix(col, v3.rgb, step(0.9, s));
		col *= 0.93 + 0.1 * vn(uv * 50.0);
	} else if (laji == 2) {
		float a = step(0.5, fract(uv.x / koko));
		float b = step(0.5, fract(uv.y / koko));
		col = mix(v1.rgb, v2.rgb, (a + b) * 0.5);
		col *= 0.95 + 0.07 * vn(uv * 40.0);
	} else if (laji == 3) {
		float s = uv.x / koko;
		float id = floor(s);
		float r = h21(vec2(id, 1.3));
		col = r < 0.33 ? v1.rgb : (r < 0.66 ? v2.rgb : v3.rgb);
		col *= 0.78 + 0.3 * vn(vec2(s * 2.0, uv.y * 40.0));
		col *= 0.9 + 0.1 * step(0.5, fract(uv.y * 60.0 + s * 0.5));
	} else if (laji == 4) {
		vec2 c = uv / koko;
		c.x += mod(floor(c.y), 2.0) * 0.5;
		vec2 f = fract(c) - 0.5;
		float r = length(f);
		col = mix(col, v2.rgb, 1.0 - smoothstep(0.36, 0.40, r));
		col = mix(col, v3.rgb, 1.0 - smoothstep(0.2, 0.23, r));
		col = mix(col, v1.rgb, 1.0 - smoothstep(0.07, 0.09, r));
		col *= 0.95 + 0.07 * vn(uv * 30.0);
	} else {
		col = v1.rgb * (0.93 + 0.1 * vn(uv * 25.0));
	}
	if (kulu > 0.0 && ln.y > 0.5) {
		float w = 1.0 - smoothstep(0.05, 0.28, length(lp.xz));
		col = mix(col, col * 1.22 + vec3(0.04), w * kulu);
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""

## Pitsi (verho, liina): reiät alfaleikkauksella, molemmat puolet näkyvät.
const PITSI_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 vari : source_color = vec4(0.96, 0.95, 0.9, 1.0);
uniform float koko = 0.06;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec2 uv = lp.xy;
	if (abs(ln.x) > 0.5) { uv = lp.zy; } else if (abs(ln.y) > 0.5) { uv = lp.xz; }
	vec2 c = uv / koko;
	c.x += mod(floor(c.y), 2.0) * 0.5;
	vec2 f = fract(c) - 0.5;
	float r = length(f);
	float ring = smoothstep(0.17, 0.21, r) * (1.0 - smoothstep(0.29, 0.33, r));
	float verkko = step(0.43, abs(f.x)) + step(0.43, abs(f.y));
	float keski = 1.0 - smoothstep(0.06, 0.09, r);
	float a = clamp(ring + verkko + keski, 0.0, 1.0);
	ALBEDO = vari.rgb;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.9;
}
"""

## Seinäpinta huoneeseen (paikallinen kehys ofs:n kautta, jotta kuvio jatkuu palasta toiseen): 0 70-luvun ympyrätapetti,
## 1 vanha kukkatapetti, 2 pystylaudat, 4 laatat, muu = maali. paneeli_y > 0: maalattu paneeli lattiasta sinne asti.
## Ylöspäin osoittava pinta (seinän leikkaus yläkameralle) on tumma.
const TAPETTI_SHADER := """
shader_type spatial;
render_mode diffuse_burley#CULL;
uniform vec4 pohja : source_color = vec4(0.92, 0.87, 0.74, 1.0);
uniform vec4 kuvio : source_color = vec4(0.85, 0.66, 0.42, 1.0);
uniform vec4 kuvio2 : source_color = vec4(0.72, 0.45, 0.25, 1.0);
uniform vec4 paneeli : source_color = vec4(0.55, 0.62, 0.52, 1.0);
uniform vec4 leikkaus : source_color = vec4(0.16, 0.13, 0.11, 1.0);
uniform int laji = 0;
uniform float koko = 0.3;
uniform float likaa = 0.2;
uniform float paneeli_y = 0.0;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
#NOISE
void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}
vec3 ympyrat(vec2 uv) {
	vec2 c = uv / koko;
	c.x += mod(floor(c.y), 2.0) * 0.5;
	vec2 f = fract(c) - 0.5;
	float r = length(f);
	vec3 col = pohja.rgb;
	col = mix(col, kuvio.rgb, smoothstep(0.29, 0.31, r) * (1.0 - smoothstep(0.40, 0.42, r)));
	col = mix(col, kuvio2.rgb, 1.0 - smoothstep(0.15, 0.17, r));
	col = mix(col, pohja.rgb, 1.0 - smoothstep(0.06, 0.08, r));
	vec2 g = fract(c + 0.5) - 0.5;
	col = mix(col, kuvio.rgb, (1.0 - smoothstep(0.045, 0.06, length(g))) * 0.8);
	return col;
}
vec3 kukat(vec2 uv) {
	vec2 c = uv / koko;
	c.x += mod(floor(c.y), 2.0) * 0.5;
	vec2 f = fract(c) - 0.5;
	float r = length(f);
	float a = atan(f.y, f.x);
	vec3 col = pohja.rgb;
	float sx = abs(fract(uv.x / (koko * 0.5)) - 0.5);
	col = mix(col, pohja.rgb * 0.86, smoothstep(0.455, 0.475, sx));
	vec2 l1 = f - vec2(0.16, -0.12);
	l1 = vec2(l1.x * 0.82 + l1.y * 0.57, -l1.x * 0.57 + l1.y * 0.82);
	float lf = 1.0 - smoothstep(0.9, 1.05, length(l1 * vec2(10.0, 22.0)));
	vec2 l2 = f - vec2(-0.16, 0.12);
	l2 = vec2(l2.x * 0.82 + l2.y * 0.57, -l2.x * 0.57 + l2.y * 0.82);
	lf = max(lf, 1.0 - smoothstep(0.9, 1.05, length(l2 * vec2(10.0, 22.0))));
	col = mix(col, kuvio2.rgb, lf);
	float petal = 0.11 + 0.045 * cos(a * 5.0);
	col = mix(col, kuvio.rgb, 1.0 - smoothstep(petal - 0.012, petal + 0.012, r));
	col = mix(col, kuvio.rgb * 0.7, (1.0 - smoothstep(0.055, 0.07, r)) * 0.6);
	col = mix(col, vec3(0.8, 0.66, 0.32), 1.0 - smoothstep(0.025, 0.035, r));
	return col;
}
vec3 laudat(vec2 uv) {
	float i = floor(uv.x / koko);
	float fx = fract(uv.x / koko);
	float tone = 0.8 + 0.32 * h21(vec2(i, 3.7));
	float grain = vn(vec2(uv.x * 30.0 + i * 3.1, uv.y * 2.2)) * 0.6 + vn(vec2(uv.x * 90.0, uv.y * 7.0)) * 0.4;
	vec3 col = pohja.rgb * tone * (0.8 + 0.32 * grain);
	float seam = smoothstep(0.0, 0.05, fx) * smoothstep(1.0, 0.95, fx);
	return col * mix(0.35, 1.0, seam);
}
vec3 laatat(vec2 uv) {
	vec2 t = uv / koko;
	vec2 id = floor(t);
	vec2 f = fract(t);
	float sauma = step(0.05, f.x) * step(0.05, f.y);
	vec2 g = f - 0.5;
	float alt = mod(id.x + id.y, 2.0);
	float k = alt < 0.5 ? 1.0 - smoothstep(0.29, 0.32, length(g)) : 1.0 - smoothstep(0.29, 0.32, length(abs(g) - 0.5));
	vec3 tile = mix(kuvio2.rgb, kuvio.rgb, k);
	tile *= 0.94 + 0.08 * h21(id * 3.1);
	return mix(pohja.rgb, tile, sauma);
}
vec3 paneelit(vec2 uv) {
	float fx = fract(uv.x / 0.09);
	float groove = smoothstep(0.0, 0.06, fx) * smoothstep(1.0, 0.94, fx);
	vec3 col = paneeli.rgb * (0.96 + 0.06 * vn(uv * vec2(8.0, 1.5)));
	return col * mix(0.72, 1.0, groove);
}
void fragment() {
	vec2 uv = lp.xy;
	if (abs(ln.x) > 0.5) { uv = lp.zy; }
	vec3 col;
	if (ln.y > 0.5) {
		col = leikkaus.rgb;
	} else {
		if (laji == 0) { col = ympyrat(uv); }
		else if (laji == 1) { col = kukat(uv); }
		else if (laji == 2) { col = laudat(uv); }
		else if (laji == 4) { col = laatat(uv); }
		else { col = pohja.rgb * (0.95 + 0.08 * vn(uv * 3.0)); }
		if (paneeli_y > 0.0 && lp.y < paneeli_y) { col = paneelit(uv); }
		float tahra = smoothstep(0.55, 0.9, vn(uv * 1.3 + 7.0));
		col *= 1.0 - likaa * 0.35 * tahra;
		col *= mix(1.0 - likaa * 0.6, 1.0, smoothstep(0.0, 0.35, lp.y));
	}
	ALBEDO = col;
	ROUGHNESS = laji == 4 ? 0.25 : 0.9;
}
"""

## Lattia (paikallinen kehys ofs:n kautta): 0 ruskea linoleumi, 1 lamelliparketti, 2 maalatut ja kuluneet laudat,
## 3 pölyiset raakalaudat. Laudat kulkevat X-suuntaan.
const LATTIA_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 v1 : source_color = vec4(0.42, 0.27, 0.16, 1.0);
uniform vec4 v2 : source_color = vec4(0.55, 0.38, 0.22, 1.0);
uniform int laji = 0;
uniform float koko = 0.2;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
#NOISE
void vertex() {
	lp = VERTEX + ofs;
}
void fragment() {
	vec2 uv = lp.xz;
	vec3 col;
	float rough = 0.6;
	if (laji == 0) {
		float n = vn(uv * 3.0) * 0.6 + vn(uv * 11.0) * 0.4;
		col = mix(v1.rgb, v2.rgb, smoothstep(0.35, 0.75, n));
		col *= 0.92 + 0.12 * vn(uv * 37.0);
		vec2 f = fract(uv / koko);
		col *= mix(0.82, 1.0, step(0.012, f.x) * step(0.012, f.y));
		rough = 0.4;
	} else if (laji == 1) {
		vec2 t = uv / koko;
		vec2 id = floor(t);
		vec2 f = fract(t);
		float alt = mod(id.x + id.y, 2.0);
		float along = alt < 0.5 ? f.x : f.y;
		float across = alt < 0.5 ? f.y : f.x;
		float strip = floor(across * 4.0);
		float sf = fract(across * 4.0);
		float tone = h21(id * 4.0 + vec2(strip, alt * 7.0));
		col = mix(v1.rgb, v2.rgb, tone * 0.7);
		col *= 0.86 + 0.24 * vn(vec2(along * 3.0 + strip * 5.3, across * 60.0 + id.x * 1.7));
		float seam = smoothstep(0.0, 0.07, sf) * smoothstep(1.0, 0.93, sf);
		float edge = smoothstep(0.0, 0.02, f.x) * smoothstep(1.0, 0.98, f.x) * smoothstep(0.0, 0.02, f.y) * smoothstep(1.0, 0.98, f.y);
		col *= mix(0.68, 1.0, seam * edge);
		rough = 0.38;
	} else {
		float row = floor(uv.y / koko);
		float fz = fract(uv.y / koko);
		float lofs = h21(vec2(row, 1.7)) * 3.0;
		float seg = floor((uv.x + lofs) / 2.4);
		float fx = fract((uv.x + lofs) / 2.4);
		float tone = h21(vec2(row, seg));
		float grain = vn(vec2(uv.x * 2.5 + tone * 9.0, uv.y * 45.0));
		vec3 wood = v2.rgb * (0.8 + 0.3 * tone) * (0.85 + 0.25 * grain);
		if (laji == 2) {
			float wear = smoothstep(0.35, 0.8, vn(uv * 1.3)) * (1.0 - smoothstep(0.6, 1.8, length(uv)));
			col = mix(v1.rgb * (0.93 + 0.12 * grain), wood, clamp(wear * 0.8 + smoothstep(0.7, 0.95, vn(uv * 9.0)) * 0.3, 0.0, 1.0));
			rough = 0.55;
		} else {
			col = wood;
			// Pöly: harmaa, himmeä ja hienojakoinen nukka. Isot vaaleat läikät näyttivät päivällä jauhoilta.
			float dust = smoothstep(0.5, 0.95, vn(uv * 3.3 + 3.0)) * 0.6 + smoothstep(0.55, 0.95, vn(uv * 11.0 + 7.0)) * 0.4;
			col = mix(col, vec3(0.47, 0.45, 0.41), dust * 0.34);
			rough = 0.92;
		}
		float seam = smoothstep(0.0, 0.04, fz) * smoothstep(1.0, 0.96, fz) * smoothstep(0.0, 0.004, fx) * smoothstep(1.0, 0.996, fx);
		col *= mix(0.42, 1.0, seam);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
"""

static var _shaderit := {}
static var _materiaalit := {}


static func _shader(nimi: String) -> Shader:
	if not _shaderit.has(nimi):
		var s := Shader.new()
		var code := ""
		match nimi:
			"puu":
				code = PUU_SHADER
			"kangas":
				code = KANGAS_SHADER
			"pitsi":
				code = PITSI_SHADER
			"tapetti2":
				code = TAPETTI_SHADER.replace("#CULL", ", cull_disabled")
			"tapetti1":
				code = TAPETTI_SHADER.replace("#CULL", "")
			"lattia":
				code = LATTIA_SHADER
		s.code = code.replace("#NOISE", NOISE)
		_shaderit[nimi] = s
	return _shaderit[nimi]


## Puu (syyt akselin suuntaan: 0 = x, 1 = y, 2 = z).
static func puu(c: Color, akseli := 0, karheus := 0.6) -> ShaderMaterial:
	var key := "puu|%s|%d|%.2f" % [c.to_html(), akseli, karheus]
	if not _materiaalit.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("puu")
		m.set_shader_parameter("vari", c)
		m.set_shader_parameter("akseli", akseli)
		m.set_shader_parameter("karheus", karheus)
		_materiaalit[key] = m
	return _materiaalit[key]


static func kangas(v1: Color, laji := 0, v2 := Color.WHITE, v3 := Color.BLACK, koko := 0.05, kulu := 0.0) -> ShaderMaterial:
	var key := "kangas|%s|%d|%s|%s|%.3f|%.2f" % [v1.to_html(), laji, v2.to_html(), v3.to_html(), koko, kulu]
	if not _materiaalit.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("kangas")
		m.set_shader_parameter("v1", v1)
		m.set_shader_parameter("v2", v2)
		m.set_shader_parameter("v3", v3)
		m.set_shader_parameter("laji", laji)
		m.set_shader_parameter("koko", koko)
		m.set_shader_parameter("kulu", kulu)
		_materiaalit[key] = m
	return _materiaalit[key]


static func pitsi(c := Color(0.96, 0.95, 0.9), koko := 0.06) -> ShaderMaterial:
	var key := "pitsi|%s|%.3f" % [c.to_html(), koko]
	if not _materiaalit.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("pitsi")
		m.set_shader_parameter("vari", c)
		m.set_shader_parameter("koko", koko)
		_materiaalit[key] = m
	return _materiaalit[key]


## Seinäpinta (ks. TAPETTI_SHADER). Uusi materiaali joka kutsulla: huone asettaa jokaiselle palalle oman ofs:n.
## kaksipuolinen = false: vain etupuoli (ullakon vinokatot, jotka eivät saa näkyä yläkameralle).
static func tapetti(pohja: Color, kuvio: Color, kuvio2: Color, laji := 0, koko := 0.3, likaa := 0.2,
		paneeli_y := 0.0, paneeli := Color(0.55, 0.62, 0.52), kaksipuolinen := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("tapetti2" if kaksipuolinen else "tapetti1")
	m.set_shader_parameter("pohja", pohja)
	m.set_shader_parameter("kuvio", kuvio)
	m.set_shader_parameter("kuvio2", kuvio2)
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("koko", koko)
	m.set_shader_parameter("likaa", likaa)
	m.set_shader_parameter("paneeli_y", paneeli_y)
	m.set_shader_parameter("paneeli", paneeli)
	return m


static func lattia(laji: int, v1: Color, v2: Color, koko := 0.2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("lattia")
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("v1", v1)
	m.set_shader_parameter("v2", v2)
	m.set_shader_parameter("koko", koko)
	return m


## Kiiltävä emali tai muovi (jääkaappi, liesi, puhelin).
static func emali(c: Color) -> StandardMaterial3D:
	var key := "emali|" + c.to_html()
	if not _materiaalit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.3
		m.clearcoat_enabled = true
		m.clearcoat = 0.4
		_materiaalit[key] = m
	return _materiaalit[key]


static func kromi() -> StandardMaterial3D:
	if not _materiaalit.has("kromi"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.8, 0.8, 0.82)
		m.metallic = 0.95
		m.roughness = 0.18
		_materiaalit["kromi"] = m
	return _materiaalit["kromi"]


static func rosteri(c := Color(0.7, 0.71, 0.72)) -> StandardMaterial3D:
	var key := "rosteri|" + c.to_html()
	if not _materiaalit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = 0.75
		m.roughness = 0.38
		_materiaalit[key] = m
	return _materiaalit[key]


static func lasi(c: Color, alpha := 0.35) -> StandardMaterial3D:
	var key := "lasi|%s|%.2f" % [c.to_html(), alpha]
	if not _materiaalit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r, c.g, c.b, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic = 0.2
		_materiaalit[key] = m
	return _materiaalit[key]


static func hehku(c: Color, energia := 2.0) -> StandardMaterial3D:
	var key := "hehku|%s|%.2f" % [c.to_html(), energia]
	if not _materiaalit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energia
		_materiaalit[key] = m
	return _materiaalit[key]


static func pahvi(c: Color) -> StandardMaterial3D:
	var key := "pahvi|" + c.to_html()
	if not _materiaalit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		_materiaalit[key] = m
	return _materiaalit[key]


static func teippi() -> StandardMaterial3D:
	if not _materiaalit.has("teippi"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.74, 0.56, 0.3)
		m.roughness = 0.3
		m.clearcoat_enabled = true
		m.clearcoat = 0.6
		_materiaalit["teippi"] = m
	return _materiaalit["teippi"]


static func peili() -> StandardMaterial3D:
	if not _materiaalit.has("peili"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.78, 0.84, 0.88)
		m.metallic = 1.0
		m.roughness = 0.05
		_materiaalit["peili"] = m
	return _materiaalit["peili"]


# --- Apurit ---------------------------------------------------------------------------------------------------------

static func _osa(p: Node3D, m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi


static func _laatikko(p: Node3D, koko: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return _osa(p, B.boxm(koko), pos, mat, rot)


## Puupala: syyt pisimmän sivun suuntaan.
static func _puu(p: Node3D, koko: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var ax := 0
	if koko.y >= koko.x and koko.y >= koko.z:
		ax = 1
	elif koko.z >= koko.x:
		ax = 2
	return _osa(p, B.boxm(koko), pos, puu(c, ax), rot)


## Putki kahden pisteen välille omalla materiaalilla (kromi, muovi).
static func putki(p: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sivut := 8) -> MeshInstance3D:
	var mi := _osa(p, B.cyl(r, r, a.distance_to(b), sivut), (a + b) / 2.0, mat)
	var d := (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Vector3.UP.cross(d).normalized(), Vector3.UP.angle_to(d))
	return mi


## Putkiketju pisteiden läpi: pallo jokaisessa taitteessa, ettei kulmiin jää rakoja (kahvat, hihnat, johdot).
static func putkiketju(p: Node3D, pts: Array, r: float, mat: Material, sivut := 8) -> void:
	for i in pts.size() - 1:
		putki(p, pts[i], pts[i + 1], r, mat, sivut)
		if i > 0:
			_osa(p, B.sphere(r, sivut), pts[i], mat)


static func _tormays(p: Node3D, koko: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(B.box_shape(koko))
	p.add_child(body)
	return body


static func _polku_kohta(polku: PackedVector3Array, kum: PackedFloat32Array, s: float) -> Vector3:
	for i in range(1, polku.size()):
		if s <= kum[i] or i == polku.size() - 1:
			var seg := kum[i] - kum[i - 1]
			var t := 0.0 if seg <= 0.0 else clampf((s - kum[i - 1]) / seg, 0.0, 1.0)
			return polku[i - 1].lerp(polku[i], t)
	return polku[polku.size() - 1]


## Kierrejohto: lanka kiertyy polun ympäri (puhelimen johto). Yksi verkko, ei satoja palasia.
static func kierrejohto(polku: PackedVector3Array, r_kierre: float, r_lanka: float, kierrosta_m: float, c: Color) -> MeshInstance3D:
	var pit := 0.0
	var kum := PackedFloat32Array([0.0])
	for i in range(1, polku.size()):
		pit += polku[i].distance_to(polku[i - 1])
		kum.append(pit)
	var kierrokset := pit * kierrosta_m
	var n := maxi(int(kierrokset * 10.0), 8)
	var heliksi := PackedVector3Array()
	for k in n + 1:
		var s := pit * float(k) / float(n)
		var p := _polku_kohta(polku, kum, s)
		var t := (_polku_kohta(polku, kum, minf(s + 0.003, pit)) - _polku_kohta(polku, kum, maxf(s - 0.003, 0.0))).normalized()
		var u := t.cross(Vector3.UP)
		if u.length() < 0.1:
			u = t.cross(Vector3.RIGHT)
		u = u.normalized()
		var v := t.cross(u)
		var a := TAU * kierrokset * float(k) / float(n)
		heliksi.append(p + (u * cos(a) + v * sin(a)) * r_kierre)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sivut := 5
	for k in heliksi.size():
		var t2 := (heliksi[mini(k + 1, heliksi.size() - 1)] - heliksi[maxi(k - 1, 0)]).normalized()
		var u2 := t2.cross(Vector3.UP)
		if u2.length() < 0.1:
			u2 = t2.cross(Vector3.RIGHT)
		u2 = u2.normalized()
		var v2 := t2.cross(u2)
		for j in sivut:
			var a2 := TAU * float(j) / float(sivut)
			var nrm := u2 * cos(a2) + v2 * sin(a2)
			st.set_normal(nrm)
			st.add_vertex(heliksi[k] + nrm * r_lanka)
	for k in heliksi.size() - 1:
		for j in sivut:
			var a0 := k * sivut + j
			var a1 := k * sivut + (j + 1) % sivut
			st.add_index(a0)
			st.add_index(a0 + sivut)
			st.add_index(a1)
			st.add_index(a1)
			st.add_index(a0 + sivut)
			st.add_index(a1 + sivut)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := emali(c).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.name = "Kierrejohto"
	return mi


# --- Kalusteet ------------------------------------------------------------------------------------------------------

## Santun mummon vanha nojatuoli: kulunut vihreä tweed, puiset käsinojat ja jalat, pitsiliina selkänojalla.
## Etu +Z, selkänoja -Z; istumapaikka Seat.spot (RENTO: selkä selkätyynyä vasten).
static func nojatuoli(kv := Color(0.33, 0.38, 0.22), pv := Color(0.42, 0.26, 0.14), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Nojatuoli"
	var km := kangas(kv, 0, kv.lightened(0.3), kv.darkened(0.35), 0.05, 0.55)
	var km_selka := kangas(kv, 0, kv.lightened(0.3), kv.darkened(0.35), 0.05, 0.0)
	var runko_y := NT_ISTUIN - 0.15  # istuintyynyn alapinta = istuinkehyksen yläpinta
	for sx in [-1.0, 1.0]:
		for z in [NT_ETU - 0.01, -0.30]:
			_osa(root, B.cyl(0.024, 0.016, runko_y - 0.08, 10), Vector3(0.31 * sx, (runko_y - 0.08) / 2.0, z), puu(pv, 1))
	_puu(root, Vector3(0.70, 0.08, NT_ETU + 0.39), Vector3(0, runko_y - 0.04, (NT_ETU - 0.35) / 2.0), pv)  # istuinkehys
	var syv := NT_ETU + 0.27
	_laatikko(root, Vector3(0.58, 0.15, syv), Vector3(0, NT_ISTUIN - 0.075, NT_ETU - syv / 2.0), km).name = "Istuintyyny"
	_osa(root, B.cyl(0.012, 0.012, 0.58, 8), Vector3(0, NT_ISTUIN - 0.012, NT_ETU), kangas(kv.darkened(0.3), 5),
		Vector3(0, 0, 90)).name = "Reunanauha"
	# Selkänoja: kaikki osat samasta kallistuksesta (lean = osien pystyakseli, n = selkätyynyn etupinnan normaali).
	var t := NT_KALLISTUS
	var lean := Vector3(0, cos(t), -sin(t))
	var n := Vector3(0, sin(t), cos(t))
	var rot := Vector3(-rad_to_deg(t), 0, 0)
	_laatikko(root, Vector3(0.58, 0.58, 0.14), NT_P0 + lean * 0.29 - n * 0.07, km_selka, rot).name = "Selkatyyny"
	_puu(root, Vector3(0.68, 0.64, 0.03), NT_P0 + lean * 0.31 - n * 0.155, pv, rot)  # selkälevy
	_puu(root, Vector3(0.72, 0.05, 0.06), NT_P0 + lean * 0.63 - n * 0.10, pv, rot)  # yläpuu
	var kn_y := NT_ISTUIN + 0.2  # käsinojan yläpinta
	for sx in [-1.0, 1.0]:
		_puu(root, Vector3(0.045, 0.66, 0.045), Vector3(0.33 * sx, 0, 0) + NT_P0 + lean * 0.31 - n * 0.12, pv, rot)
		_puu(root, Vector3(0.045, kn_y - runko_y + 0.05, 0.045), Vector3(0.33 * sx, (kn_y + runko_y - 0.05) / 2.0, NT_ETU - 0.01), pv)  # käsinojan etutolppa
		_puu(root, Vector3(0.075, 0.03, NT_ETU + 0.51), Vector3(0.33 * sx, kn_y - 0.015, (NT_ETU - 0.47) / 2.0 + 0.02), pv)  # käsinoja
		_osa(root, B.cyl(0.0375, 0.0375, 0.03, 14), Vector3(0.33 * sx, kn_y - 0.015, NT_ETU + 0.04), puu(pv, 1))  # pyöreä etupää
	# Pitsiliina selkätyynyn yläosassa. Pehmeä: pää painuu liinaan ja tyynyyn (läpimenotesti ohittaa, meta "pehmea").
	var liina := _laatikko(root, Vector3(0.36, 0.2, 0.004), NT_P0 + lean * 0.47 + n * 0.003, pitsi(Color(0.97, 0.96, 0.9), 0.05), rot)
	liina.name = "Pitsiliina"
	liina.set_meta("pehmea", true)
	# Istumapaikka: lantio selkätyynyn eteen (selkätaso istuimen korkeudella + 0,13 m), polvet etureunan yli.
	var selka_z := NT_P0.z + (NT_ISTUIN - NT_P0.y) * tan(t)
	Seat.spot(root, {"seat": Vector3(0, NT_ISTUIN, selka_z + 0.13), "front": Vector3(0, 0, 1), "ground": 0.0,
		"back": {"p": NT_P0 + lean * 0.30, "n": n}, "width": 0.58, "depth": NT_ETU - selka_z})
	if tormays:
		_tormays(root, Vector3(0.76, 0.86, 0.80), Vector3(0, 0.43, NT_ETU + 0.07 - 0.40))
	return root


## Yhden hengen sänky: puurunko (pääty, jalkopää, sivupuut), raitapatja, päiväpeite helmoineen ja tyyny peitteen alla.
## Pituus X, tyyny puolella `tyyny`, etureuna +Z (istutaan etureunalle, Seat.spot jalkopään puolella).
static func sanky(rv := Color(0.55, 0.36, 0.2), pv := Color(0.32, 0.44, 0.62), tyyny := -1.0, tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Sanky"
	var s := -1.0 if tyyny < 0.0 else 1.0
	for sz in [-1.0, 1.0]:
		_puu(root, Vector3(2.0, 0.16, 0.035), Vector3(0, 0.30, 0.465 * sz), rv)
	for e in [[s, 0.85, 0.42, 0.60], [-s, 0.55, 0.22, 0.42]]:  # [puoli, korkeus, levyn korkeus, levyn keskikohta]
		var ex: float = float(e[0]) * 1.02
		var h: float = e[1]
		for sz in [-1.0, 1.0]:
			_puu(root, Vector3(0.06, h, 0.06), Vector3(ex, h / 2.0, 0.465 * sz), rv)
			_osa(root, B.sphere(0.035, 12), Vector3(ex, h + 0.012, 0.465 * sz), puu(rv, 1))
		_puu(root, Vector3(0.03, e[2], 0.87), Vector3(ex, e[3], 0), rv)
		_puu(root, Vector3(0.05, 0.05, 0.99), Vector3(ex, h - 0.03, 0), rv)
	_laatikko(root, Vector3(1.95, 0.16, 0.86), Vector3(0, SK_PATJA - 0.08, 0),
		kangas(Color(0.86, 0.86, 0.82), 1, Color(0.62, 0.68, 0.78), Color(0.5, 0.55, 0.66), 0.035))
	var pm := kangas(pv, 4, pv.lightened(0.35), pv.darkened(0.3), 0.22)
	_laatikko(root, Vector3(1.95, 0.02, 0.99), Vector3(0, SK_ISTUIN - 0.01, 0), pm).name = "Paivapeite"
	_laatikko(root, Vector3(1.95, 0.18, 0.012), Vector3(0, SK_ISTUIN - 0.1, 0.489), pm).name = "Helma"
	var ty := _osa(root, B.capsule(0.12, 0.84), Vector3(s * 0.76, SK_ISTUIN - 0.02, 0), pm, Vector3(90, 0, 0))
	ty.scale = Vector3(1.45, 1.0, 0.75)  # kapseli makaa Z-suunnassa: leveä ja matala kumpu sängyn poikki
	ty.name = "Tyyny"
	ty.set_meta("pehmea", true)  # tyyny peitteen alla: pehmeä kumpu, ei kova kappale
	Seat.spot(root, {"seat": Vector3(-s * 0.2, SK_ISTUIN, 0.25), "front": Vector3(0, 0, 1), "ground": 0.0,
		"width": 0.6, "depth": 0.5})
	if tormays:
		_tormays(root, Vector3(2.1, 0.6, 1.0), Vector3(0, 0.3, 0))
	return root


## Patja lattialla: raitakangas, rypistynyt lakana, tyyny ja jalkopäähän myttyyn jäänyt ruutupeitto.
## Pituus X, tyyny puolella `tyyny`, etureuna +Z.
static func patja(pv := Color(0.56, 0.34, 0.2), tyyny := -1.0, tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Patja"
	var s := -1.0 if tyyny < 0.0 else 1.0
	_laatikko(root, Vector3(1.9, PJ_YLA, 0.8), Vector3(0, PJ_YLA / 2.0, 0),
		kangas(Color(0.84, 0.83, 0.76), 1, Color(0.5, 0.58, 0.72), Color(0.4, 0.45, 0.6), 0.03)).name = "Patjakangas"
	var lm := kangas(Color(0.8, 0.85, 0.9), 5)
	_laatikko(root, Vector3(1.15, 0.01, 0.72), Vector3(s * 0.3, PJ_YLA + 0.005, 0.0), lm, Vector3(0, 2.5, 0)).name = "Lakana"
	_laatikko(root, Vector3(0.6, 0.012, 0.62), Vector3(-s * 0.4, PJ_YLA + 0.006, 0.04), lm, Vector3(0, -4.0, 0))
	for r in [[0.15, 0.05, 30.0], [0.45, -0.2, -20.0], [-0.1, -0.25, 70.0]]:  # lakanan rypyt
		var ry := _osa(root, B.cyl(0.02, 0.02, 0.32, 8), Vector3(s * float(r[0]), PJ_YLA + 0.006, r[1]), lm, Vector3(0, r[2], 90))
		ry.scale = Vector3(1.0, 1.0, 0.45)
	# Tyyny: kapseli patjan poikki (Z), litistetty ja leveä kuin sängyn tyyny, pyöreät päät.
	var ty := _osa(root, B.capsule(0.15, 0.58), Vector3(s * 0.7, PJ_YLA + 0.05, -0.02), kangas(Color(0.9, 0.88, 0.8), 5),
		Vector3(90, 6.0, 0))
	ty.scale = Vector3(1.15, 1.0, 0.36)
	ty.name = "Tyyny"
	ty.set_meta("pehmea", true)
	# Ruutupeitto heitettynä jalkopäähän: levitetty osa, etureunan yli roikkuva liepeen pala ja rypyt (rullat).
	var pm := kangas(pv, 2, pv.lightened(0.45), pv, 0.09)
	var levy := _laatikko(root, Vector3(0.82, 0.022, 0.74), Vector3(-s * 0.5, PJ_YLA + 0.013, -0.02), pm, Vector3(0, s * 7.0, 0))
	levy.name = "Peitto"
	levy.set_meta("pehmea", true)
	var liepe := _laatikko(root, Vector3(0.5, 0.11, 0.02), Vector3(-s * 0.62, PJ_YLA - 0.035, 0.405), pm, Vector3(-12, s * 4.0, 0))
	liepe.name = "Peitto"
	liepe.set_meta("pehmea", true)
	for b in [[-0.32, 0.05, 0.05, 0.62, 65.0, 1.0], [-0.62, 0.04, -0.12, 0.5, 100.0, 0.85], [-0.78, 0.06, 0.16, 0.36, 40.0, 1.1],
			[-0.48, 0.035, -0.26, 0.3, 15.0, 0.7]]:  # [x, säde, z, pituus, kierto, korkeuskerroin]
		var r := _osa(root, B.capsule(float(b[1]), float(b[3])), Vector3(s * float(b[0]), PJ_YLA + 0.02 + float(b[1]) * 0.5 * float(b[5]), b[2]),
			pm, Vector3(0, s * float(b[4]), 90))
		r.scale = Vector3(float(b[5]) * 0.75, 1.0, 1.0)
		r.name = "Peitto"
		r.set_meta("pehmea", true)  # rypistynyt peitto, ei kova kappale
	Seat.spot(root, {"seat": Vector3(s * 0.15, PJ_YLA, 0.17), "front": Vector3(0, 0, 1), "ground": 0.0,
		"width": 0.6, "depth": 0.4})
	if tormays:
		_tormays(root, Vector3(1.9, 0.3, 0.8), Vector3(0, 0.15, 0))
	return root


## Pieni keittiönpöytä: kansi, laudat ja kartiojalat. liina: 0 ei, 1 punavalkoinen vahakangas, 2 virkattu liina.
## Meta "pinta_y" = pinnan korkeus (puhelin, tavarat).
static func poyta(koko := Vector2(0.8, 0.6), liina := 1, pv := Color(0.6, 0.42, 0.25), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Poyta"
	var hx := koko.x / 2.0
	var hz := koko.y / 2.0
	_puu(root, Vector3(koko.x, 0.03, koko.y), Vector3(0, PY_KORKEUS - 0.015, 0), pv)
	for sx in [-1.0, 1.0]:
		_puu(root, Vector3(0.02, 0.08, koko.y - 0.1), Vector3((hx - 0.05) * sx, PY_KORKEUS - 0.07, 0), pv.darkened(0.08))
	for sz in [-1.0, 1.0]:
		_puu(root, Vector3(koko.x - 0.1, 0.08, 0.02), Vector3(0, PY_KORKEUS - 0.07, (hz - 0.05) * sz), pv.darkened(0.08))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_osa(root, B.cyl(0.03, 0.021, PY_KORKEUS - 0.03, 4), Vector3((hx - 0.06) * sx, (PY_KORKEUS - 0.03) / 2.0,
				(hz - 0.06) * sz), puu(pv.darkened(0.05), 1), Vector3(0, 45, 0))
	var pinta := PY_KORKEUS
	if liina == 1:
		var vm := kangas(Color(0.96, 0.95, 0.92), 2, Color(0.78, 0.16, 0.12), Color.WHITE, 0.05)
		_laatikko(root, Vector3(koko.x + 0.08, 0.004, koko.y + 0.08), Vector3(0, PY_KORKEUS + 0.002, 0), vm).name = "Vahakangas"
		for sx in [-1.0, 1.0]:
			_laatikko(root, Vector3(0.004, 0.08, koko.y + 0.08), Vector3((hx + 0.042) * sx, PY_KORKEUS - 0.036, 0), vm)
		for sz in [-1.0, 1.0]:
			_laatikko(root, Vector3(koko.x + 0.088, 0.08, 0.004), Vector3(0, PY_KORKEUS - 0.036, (hz + 0.042) * sz), vm)
		pinta += 0.004
	elif liina == 2:
		_laatikko(root, Vector3(0.36, 0.003, 0.36), Vector3(0, PY_KORKEUS + 0.0015, 0), pitsi(Color(0.97, 0.96, 0.9), 0.045),
			Vector3(0, 45, 0)).name = "Pitsiliina"
		pinta += 0.003
	root.set_meta("pinta_y", pinta)
	if tormays:
		_tormays(root, Vector3(koko.x, PY_KORKEUS, koko.y), Vector3(0, PY_KORKEUS / 2.0, 0))
	return root


## Keittiön pinnatuoli: etu +Z, selkänoja -Z; takajalat jatkuvat selkätolppina (kallistus TU_KALLISTUS).
static func tuoli(pv := Color(0.6, 0.42, 0.25), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Tuoli"
	_puu(root, Vector3(0.42, 0.03, 0.40), Vector3(0, TU_ISTUIN - 0.015, 0), pv)
	var jh := TU_ISTUIN - 0.03
	for sx in [-1.0, 1.0]:
		for z in [0.16, -0.17]:
			_osa(root, B.cyl(0.017, 0.015, jh, 8), Vector3(0.17 * sx, jh / 2.0, z), puu(pv, 1))
	var t := TU_KALLISTUS
	var up := Vector3(0, cos(t), -sin(t))
	var rot := Vector3(-rad_to_deg(t), 0, 0)
	var base := Vector3(0, TU_ISTUIN, -0.17)
	for sx in [-1.0, 1.0]:
		_osa(root, B.cyl(0.016, 0.017, 0.46, 8), Vector3(0.17 * sx, 0, 0) + base + up * 0.23, puu(pv, 1), rot)
	_puu(root, Vector3(0.40, 0.07, 0.025), base + up * 0.43, pv, rot)
	_puu(root, Vector3(0.36, 0.03, 0.022), base + up * 0.10, pv, rot)
	for i in 4:
		_osa(root, B.cyl(0.008, 0.008, 0.28, 6), Vector3(-0.105 + 0.07 * i, 0, 0) + base + up * 0.255, puu(pv, 1), rot)
	for sx in [-1.0, 1.0]:
		_puu(root, Vector3(0.018, 0.018, 0.31), Vector3(0.17 * sx, 0.16, -0.005), pv)
	_puu(root, Vector3(0.32, 0.018, 0.018), Vector3(0, 0.2, 0.16), pv)
	if tormays:
		_tormays(root, Vector3(0.42, 0.9, 0.42), Vector3(0, 0.45, -0.02))
	return root


## Pyöreä jakkara: neljä ulospäin kallistuvaa jalkaa (JK_HAJONTA) ja puolarengas. Meta "pinta_y".
static func jakkara(pv := Color(0.55, 0.38, 0.22), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Jakkara"
	_osa(root, B.cyl(0.165, 0.165, 0.035, 22), Vector3(0, JK_KORKEUS - 0.0175, 0), puu(pv, 0))
	var h := JK_KORKEUS - 0.035
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var ulos := Vector3(cos(a), 0, sin(a))
		var akseli := (Vector3.UP * cos(JK_HAJONTA) - ulos * sin(JK_HAJONTA)).normalized()  # jalasta ylös istuimeen
		var yla := ulos * 0.1 + Vector3(0, h, 0)
		var pit := h / cos(JK_HAJONTA)
		var mi := _osa(root, B.cyl(0.017, 0.02, pit, 8), yla - akseli * pit / 2.0, puu(pv, 1))
		mi.basis = Basis(Vector3.UP.cross(akseli).normalized(), Vector3.UP.angle_to(akseli))
	for i in 4:
		var a0 := PI / 4.0 + i * PI / 2.0
		var a1 := a0 + PI / 2.0
		var y := 0.17
		var r := 0.1 + (h - y) * tan(JK_HAJONTA)
		putki(root, Vector3(cos(a0) * r, y, sin(a0) * r), Vector3(cos(a1) * r, y, sin(a1) * r), 0.009, puu(pv.darkened(0.1), 0))
	root.set_meta("pinta_y", JK_KORKEUS)
	if tormays:
		_tormays(root, Vector3(0.36, JK_KORKEUS, 0.36), Vector3(0, JK_KORKEUS / 2.0, 0))
	return root


## Puhelinpöytä: kansi, alahylly ja hyllyllä puhelinluettelo. Meta "pinta_y".
static func puhelinpoyta(pv := Color(0.5, 0.32, 0.18), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Puhelinpoyta"
	var h := 0.62
	_puu(root, Vector3(0.42, 0.025, 0.32), Vector3(0, h - 0.0125, 0), pv)
	_puu(root, Vector3(0.36, 0.018, 0.27), Vector3(0, 0.2, 0), pv)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_osa(root, B.cyl(0.016, 0.012, h - 0.025, 8), Vector3(0.18 * sx, (h - 0.025) / 2.0, 0.13 * sz), puu(pv, 1))
	var keltainen := B.mat(Color(0.95, 0.78, 0.15))
	_laatikko(root, Vector3(0.2, 0.06, 0.27), Vector3(-0.02, 0.239, 0), B.mat(Color(0.96, 0.95, 0.9)))  # sivut
	_laatikko(root, Vector3(0.21, 0.004, 0.28), Vector3(-0.025, 0.271, 0), keltainen)  # kannet
	_laatikko(root, Vector3(0.21, 0.004, 0.28), Vector3(-0.025, 0.207, 0), keltainen)
	_laatikko(root, Vector3(0.004, 0.068, 0.28), Vector3(-0.128, 0.239, 0), keltainen)  # selkä
	root.set_meta("pinta_y", h)
	if tormays:
		_tormays(root, Vector3(0.42, h, 0.32), Vector3(0, h / 2.0, 0))
	return root


## 1980-luvun jääkaappi (beige emali): pakastelokero ylhäällä, kromikahvat oikeassa reunassa, sokkeli ritilöineen,
## merkkilaatta ja magneetilla kiinni oleva lappu. Etu (ovet) +Z, takapinta z = -0.30.
static func jaakaappi(c := Color(0.93, 0.91, 0.84), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Jaakaappi"
	var em := emali(c)
	_laatikko(root, Vector3(0.56, 1.36, 0.58), Vector3(0, 0.73, -0.01), em)
	_laatikko(root, Vector3(0.52, 0.05, 0.52), Vector3(0, 0.025, -0.03), B.mat(Color(0.18, 0.18, 0.18)))
	for i in 3:
		_laatikko(root, Vector3(0.4, 0.006, 0.005), Vector3(0, 0.013 + i * 0.012, 0.232), B.mat(Color(0.05, 0.05, 0.05)))
	var ovi := emali(c.lightened(0.04))
	_laatikko(root, Vector3(0.548, 0.965, 0.03), Vector3(0, 0.5525, 0.285), ovi).name = "Ovi"
	_laatikko(root, Vector3(0.548, 0.345, 0.03), Vector3(0, 1.2175, 0.285), ovi).name = "Pakastinovi"
	_laatikko(root, Vector3(0.552, 0.012, 0.02), Vector3(0, 1.04, 0.278), B.mat(Color(0.32, 0.3, 0.27)))
	var kr := kromi()
	_osa(root, B.cyl(0.011, 0.011, 0.34, 12), Vector3(0.235, 0.86, 0.335), kr)
	for y in [0.7, 1.02]:
		_laatikko(root, Vector3(0.022, 0.022, 0.04), Vector3(0.235, y, 0.315), kr)
	_osa(root, B.cyl(0.011, 0.011, 0.12, 12), Vector3(0.235, 1.16, 0.335), kr)
	for y in [1.11, 1.21]:
		_laatikko(root, Vector3(0.022, 0.022, 0.04), Vector3(0.235, y, 0.315), kr)
	_laatikko(root, Vector3(0.1, 0.022, 0.003), Vector3(-0.16, 1.0, 0.3015), kr)  # merkkilaatta (ei tekstiä)
	_laatikko(root, Vector3(0.075, 0.095, 0.002), Vector3(-0.06, 0.8, 0.301), B.mat(Color(0.97, 0.96, 0.9)))  # lappu
	for i in 3:
		_laatikko(root, Vector3(0.05 - i * 0.008, 0.004, 0.001), Vector3(-0.065, 0.81 - i * 0.02, 0.3025), B.mat(Color(0.15, 0.2, 0.5)))
	_osa(root, B.cyl(0.012, 0.012, 0.012, 12), Vector3(-0.06, 0.845, 0.307), B.mat(Color(0.8, 0.12, 0.1)), Vector3(90, 0, 0))
	if tormays:
		_tormays(root, Vector3(0.58, 1.42, 0.62), Vector3(0, 0.71, 0))
	return root


## 80-luvun lankapuhelin (beige muovi): näppäinviisto edessä, haarukka ja kuuloke takana, kierrejohto pöydällä.
## Etu (näppäimet) +Z. Kuuloke on oma solmu (meta "kuuloke"): soidessa huone hytkyttää sitä.
static func puhelin(c := Color(0.84, 0.8, 0.69)) -> Node3D:
	var root := Node3D.new()
	root.name = "Puhelin"
	var m := emali(c)
	var tumma := B.mat(c.darkened(0.45))
	_laatikko(root, Vector3(0.20, 0.045, 0.21), Vector3(0, 0.0225, 0), m)
	var viisto := Node3D.new()
	viisto.name = "Viisto"
	viisto.position = Vector3(0, 0.05, 0.035)
	viisto.rotation_degrees.x = 12.0  # etureuna alempana
	root.add_child(viisto)
	_laatikko(viisto, Vector3(0.20, 0.03, 0.135), Vector3.ZERO, m)
	_laatikko(viisto, Vector3(0.105, 0.004, 0.12), Vector3(0, 0.016, 0.002), tumma)
	var nm := emali(Color(0.95, 0.94, 0.91))
	for r in 4:
		for k in 3:
			_laatikko(viisto, Vector3(0.024, 0.008, 0.02), Vector3(-0.031 + k * 0.031, 0.02, -0.042 + r * 0.028), nm)
	_laatikko(viisto, Vector3(0.05, 0.003, 0.03), Vector3(-0.075, 0.0165, 0.03), B.mat(Color(0.98, 0.98, 0.95)))  # numerolappu
	_laatikko(root, Vector3(0.20, 0.06, 0.085), Vector3(0, 0.075, -0.06), m)
	for sx in [-1.0, 1.0]:
		_laatikko(root, Vector3(0.055, 0.025, 0.075), Vector3(0.072 * sx, 0.115, -0.06), m)
		_laatikko(root, Vector3(0.014, 0.012, 0.02), Vector3(0.03 * sx, 0.111, -0.06), nm)
	var kuuloke := Node3D.new()
	kuuloke.name = "Kuuloke"
	kuuloke.position = Vector3(0, 0.13, -0.06)
	root.add_child(kuuloke)
	_laatikko(kuuloke, Vector3(0.15, 0.026, 0.046), Vector3(0, 0.012, 0), m)
	_laatikko(kuuloke, Vector3(0.12, 0.008, 0.03), Vector3(0, 0.027, 0), emali(c.lightened(0.05)))
	for sx in [-1.0, 1.0]:
		_osa(kuuloke, B.cyl(0.028, 0.026, 0.034, 16), Vector3(0.088 * sx, 0.0, 0), m)
		_osa(kuuloke, B.cyl(0.02, 0.02, 0.002, 12), Vector3(0.088 * sx, -0.0175, 0), tumma)
	root.set_meta("kuuloke", kuuloke)
	var polku := PackedVector3Array([Vector3(-0.115, 0.12, -0.05), Vector3(-0.15, 0.07, -0.01), Vector3(-0.165, 0.012, 0.06),
		Vector3(-0.13, 0.009, 0.125), Vector3(-0.1, 0.015, 0.085)])
	root.add_child(kierrejohto(polku, 0.0065, 0.0018, 140.0, c.darkened(0.12)))
	putki(root, Vector3(0, 0.012, -0.105), Vector3(0.02, 0.004, -0.22), 0.0025, B.mat(Color(0.75, 0.73, 0.68)), 6)
	return root


## Muuttolaatikko: pahvi (yläpinta vaaleampi, alareuna kulunut ja tummempi), läppien sauma, ruskea teippi saumassa
## ja päätyjen yli, kantoaukot ja tussilla piirretty nuoli. Etu +Z.
static func muuttolaatikko(koko: Vector3, tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Muuttolaatikko"
	var h := absf(sin(koko.x * 91.7 + koko.z * 13.1))
	var pv := Color(0.7, 0.54, 0.34).lerp(Color(0.6, 0.45, 0.28), h)
	_laatikko(root, koko, Vector3(0, koko.y / 2.0, 0), pahvi(pv)).name = "Pahvi"
	_laatikko(root, Vector3(koko.x - 0.004, 0.003, koko.z - 0.004), Vector3(0, koko.y + 0.0015, 0), pahvi(pv.lightened(0.1)))
	_laatikko(root, Vector3(koko.x + 0.002, 0.035, koko.z + 0.002), Vector3(0, 0.0175, 0), pahvi(pv.darkened(0.2)))
	_laatikko(root, Vector3(koko.x - 0.01, 0.0035, 0.004), Vector3(0, koko.y + 0.0033, 0), pahvi(pv.darkened(0.4)))
	var tm := teippi()
	_laatikko(root, Vector3(koko.x + 0.006, 0.0045, 0.05), Vector3(0, koko.y + 0.004, 0), tm).name = "Teippi"
	for sx in [-1.0, 1.0]:
		_laatikko(root, Vector3(0.004, 0.08, 0.05), Vector3((koko.x / 2.0 + 0.002) * sx, koko.y - 0.04, 0), tm)
		_laatikko(root, Vector3(0.004, 0.035, 0.1), Vector3((koko.x / 2.0 + 0.0025) * sx, koko.y * 0.72, 0), B.mat(Color(0.1, 0.07, 0.04)))
	var tussi := B.mat(Color(0.07, 0.07, 0.09))
	var fz := koko.z / 2.0 + 0.002
	var nx := -koko.x * 0.24
	var ny := koko.y * 0.5
	_laatikko(root, Vector3(0.012, 0.12, 0.003), Vector3(nx, ny, fz), tussi)
	_laatikko(root, Vector3(0.012, 0.06, 0.003), Vector3(nx - 0.019, ny + 0.038, fz), tussi, Vector3(0, 0, -40))
	_laatikko(root, Vector3(0.012, 0.06, 0.003), Vector3(nx + 0.019, ny + 0.038, fz), tussi, Vector3(0, 0, 40))
	_laatikko(root, Vector3(koko.x * 0.3, 0.012, 0.003), Vector3(koko.x * 0.12, ny + 0.03, fz), tussi, Vector3(0, 0, 3))
	_laatikko(root, Vector3(koko.x * 0.22, 0.012, 0.003), Vector3(koko.x * 0.08, ny - 0.02, fz), tussi, Vector3(0, 0, -2))
	if tormays:
		_tormays(root, koko, Vector3(0, koko.y / 2.0, 0))
	return root


## Urheilukassi kyljellään: kangasrunko, valkoinen raita, vetoketju, kahvat ja lattialla lojuva olkahihna. Pituus X.
static func urheilukassi(c := Color(0.13, 0.2, 0.48), tormays := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Urheilukassi"
	var km := kangas(c, 5)
	var body := _osa(root, B.capsule(0.16, 0.7), Vector3(0, 0.136, 0), km, Vector3(0, 0, 90))
	body.scale = Vector3(0.85, 1.0, 1.0)
	body.name = "Kassi"
	_laatikko(root, Vector3(0.34, 0.05, 0.004), Vector3(0, 0.13, 0.161), B.mat(Color(0.92, 0.92, 0.9)))  # raita lieriöosalla
	_laatikko(root, Vector3(0.5, 0.004, 0.02), Vector3(0, 0.273, 0), B.mat(Color(0.05, 0.05, 0.06)))  # vetoketju
	_laatikko(root, Vector3(0.025, 0.006, 0.012), Vector3(0.2, 0.277, 0.01), kromi())
	var musta := B.mat(Color(0.06, 0.06, 0.07))
	for z in [0.05, -0.05]:  # kantokahvat kaarena vetoketjun molemmin puolin
		var kaari := []
		for i in 7:
			var a := PI * float(i) / 6.0
			kaari.append(Vector3(-0.13 * cos(a), 0.262 + 0.1 * sin(a), z * (1.0 - 0.4 * sin(a))))
		putkiketju(root, kaari, 0.011, musta)
	# Olkahihna kassin päistä lattialle lenkiksi kassin eteen.
	putkiketju(root, [Vector3(-0.3, 0.2, 0.09), Vector3(-0.4, 0.06, 0.2), Vector3(-0.36, 0.008, 0.33),
		Vector3(-0.1, 0.008, 0.44), Vector3(0.2, 0.008, 0.42), Vector3(0.38, 0.008, 0.3), Vector3(0.4, 0.06, 0.2),
		Vector3(0.3, 0.2, 0.09)], 0.008, musta, 6)
	if tormays:
		_tormays(root, Vector3(1.0, 0.3, 0.32), Vector3(0, 0.15, 0))
	return root


## Tyhjä oluttölkki: tila 0 pystyssä, 1 kyljellään, 2 rutattu. Ei merkkejä, vain värinauha.
static func tolkki(c := Color(0.72, 0.74, 0.77), nauha := Color(0.15, 0.3, 0.7), tila := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Tolkki"
	var runko := Node3D.new()
	root.add_child(runko)
	var metalli := StandardMaterial3D.new()
	metalli.albedo_color = c
	metalli.metallic = 0.7
	metalli.roughness = 0.35
	_osa(runko, B.cyl(0.033, 0.033, 0.1, 14), Vector3(0, 0.058, 0), metalli)
	_osa(runko, B.cyl(0.0335, 0.0335, 0.035, 14), Vector3(0, 0.07, 0), B.mat(nauha))
	_osa(runko, B.cyl(0.027, 0.033, 0.012, 14), Vector3(0, 0.114, 0), kromi())
	_osa(runko, B.cyl(0.03, 0.026, 0.008, 14), Vector3(0, 0.004, 0), kromi())
	_osa(runko, B.cyl(0.026, 0.026, 0.002, 14), Vector3(0, 0.121, 0), kromi())
	_laatikko(runko, Vector3(0.018, 0.002, 0.01), Vector3(0, 0.123, 0.006), kromi())
	match tila:
		1:
			runko.rotation_degrees = Vector3(0, 0, 90)
			runko.position = Vector3(0.06, 0.033, 0)
		2:
			runko.scale = Vector3(1.15, 0.45, 1.0)
			runko.rotation_degrees = Vector3(8, 0, 12)
	return root


## Juliste (etu +Z, keskipiste origossa): paperi, painettu kuva ja otsikko kylttinä (B.sign_plate), nastat nurkissa.
## kuvio: 0 bändi (aurinko ja siluetit), 1 Leijonat (risti ja kultainen kilpi), 2 mopo, 3 maisemataulu kehyksineen.
static func juliste(otsikko: String, pohja: Color, teksti: Color, kuvio := 0, koko := Vector2(0.5, 0.7),
		otsikko_tausta := Color(0.1, 0.08, 0.1), reunus := Color(0.95, 0.45, 0.12)) -> Node3D:
	var root := Node3D.new()
	root.name = "Juliste"
	var w := koko.x
	var h := koko.y
	_laatikko(root, Vector3(w, h, 0.004), Vector3(0, 0, 0.002), B.mat(pohja))
	var z := 0.005
	var musta := B.mat(Color(0.06, 0.05, 0.07))
	match kuvio:
		0:
			_osa(root, B.cyl(w * 0.3, w * 0.3, 0.002, 28), Vector3(0, -h * 0.02, z), B.mat(Color(0.95, 0.42, 0.1)), Vector3(90, 0, 0))
			for i in 3:
				var x := (i - 1) * w * 0.24
				var hh := h * (0.3 if i == 1 else 0.25)
				_laatikko(root, Vector3(w * 0.09, hh, 0.002), Vector3(x, -h * 0.3 + hh / 2.0, z + 0.001), musta)
				_osa(root, B.cyl(w * 0.045, w * 0.045, 0.002, 12), Vector3(x, -h * 0.3 + hh + w * 0.045, z + 0.001), musta, Vector3(90, 0, 0))
			_laatikko(root, Vector3(w * 0.035, h * 0.22, 0.002), Vector3(w * 0.07, -h * 0.13, z + 0.002), musta, Vector3(0, 0, -50))
			_laatikko(root, Vector3(w * 0.14, w * 0.09, 0.002), Vector3(-w * 0.01, -h * 0.2, z + 0.002), musta, Vector3(0, 0, -50))
			_laatikko(root, Vector3(w * 0.9, h * 0.035, 0.002), Vector3(0, -h * 0.315, z + 0.001), musta)
		1:
			var sininen := B.mat(Color(0.1, 0.25, 0.62))
			_laatikko(root, Vector3(w, h * 0.12, 0.002), Vector3(0, -h * 0.08, z), sininen)
			_laatikko(root, Vector3(w * 0.12, h * 0.68, 0.002), Vector3(-w * 0.18, -h * 0.1, z), sininen)
			_osa(root, B.cyl(w * 0.2, w * 0.2, 0.002, 24), Vector3(w * 0.16, -h * 0.08, z + 0.001), B.mat(Color(0.9, 0.72, 0.2)), Vector3(90, 0, 0))
			_osa(root, B.cyl(w * 0.15, w * 0.15, 0.002, 24), Vector3(w * 0.16, -h * 0.08, z + 0.002), sininen, Vector3(90, 0, 0))
			_osa(root, B.cyl(w * 0.06, w * 0.06, 0.002, 3), Vector3(w * 0.16, -h * 0.07, z + 0.003), B.mat(Color(0.9, 0.72, 0.2)), Vector3(-90, 0, 0))
			_laatikko(root, Vector3(w * 0.8, h * 0.05, 0.002), Vector3(0, -h * 0.38, z), B.mat(Color(0.9, 0.72, 0.2)))
		2:
			for x in [-w * 0.22, w * 0.22]:
				_osa(root, B.cyl(w * 0.13, w * 0.13, 0.002, 20), Vector3(x, -h * 0.2, z), musta, Vector3(90, 0, 0))
				_osa(root, B.cyl(w * 0.07, w * 0.07, 0.002, 16), Vector3(x, -h * 0.2, z + 0.001), B.mat(pohja), Vector3(90, 0, 0))
			_laatikko(root, Vector3(w * 0.5, w * 0.05, 0.002), Vector3(0, -h * 0.12, z + 0.002), B.mat(Color(0.75, 0.12, 0.1)), Vector3(0, 0, 12))
			_laatikko(root, Vector3(w * 0.06, w * 0.3, 0.002), Vector3(w * 0.2, -h * 0.06, z + 0.002), musta, Vector3(0, 0, -20))
			_laatikko(root, Vector3(w * 0.2, w * 0.06, 0.002), Vector3(-w * 0.12, -h * 0.03, z + 0.003), musta)
			_laatikko(root, Vector3(w * 0.14, w * 0.03, 0.002), Vector3(w * 0.27, h * 0.06, z + 0.003), musta)
		3:
			_laatikko(root, Vector3(w * 0.84, h * 0.42, 0.002), Vector3(0, h * 0.14, z), B.mat(Color(0.62, 0.74, 0.86)))
			_laatikko(root, Vector3(w * 0.84, h * 0.2, 0.002), Vector3(0, -h * 0.17, z), B.mat(Color(0.3, 0.45, 0.62)))
			_laatikko(root, Vector3(w * 0.84, h * 0.14, 0.002), Vector3(0, -h * 0.34, z), B.mat(Color(0.35, 0.42, 0.22)))
			for i in 7:  # kuuset vastarannalla: litteät kolmiot (kärki ylös), pohja rantaviivalla
				var x := -w * 0.36 + i * w * 0.12
				var hh := h * (0.14 + 0.05 * float(i % 3))
				var kuusi := _osa(root, B.cyl(w * 0.06, w * 0.06, 0.002, 3), Vector3(x, -h * 0.07 + hh * 0.333, z + 0.001),
					B.mat(Color(0.12, 0.25, 0.14)), Vector3(-90, 0, 0))
				kuusi.scale = Vector3(1.0, 1.0, hh / (w * 0.09))
			_osa(root, B.cyl(w * 0.06, w * 0.06, 0.002, 16), Vector3(w * 0.25, h * 0.25, z + 0.001), B.mat(Color(0.98, 0.92, 0.7)), Vector3(90, 0, 0))
			var kehys := Color(0.52, 0.36, 0.16)
			for sy in [-1.0, 1.0]:
				_puu(root, Vector3(w + 0.06, 0.04, 0.025), Vector3(0, sy * (h / 2.0 + 0.01), 0.0125), kehys)
			for sx in [-1.0, 1.0]:
				_puu(root, Vector3(0.04, h + 0.06, 0.025), Vector3(sx * (w / 2.0 + 0.01), 0, 0.0125), kehys)
	if otsikko != "":
		var plate := B.sign_plate(root, otsikko, otsikko_tausta, teksti, 0.1, 30, reunus)
		var pw: float = plate.get_meta("width")
		var sc := minf(1.0, w * 0.86 / pw)
		plate.scale = Vector3(sc, sc, sc)
		plate.position = Vector3(0, h * 0.36, 0.0075 - 0.015 * sc)  # levyn etupinta 7,5 mm seinästä, takaosa seinässä
	if kuvio != 3:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				_osa(root, B.cyl(0.008, 0.008, 0.005, 8), Vector3(sx * (w / 2.0 - 0.02), sy * (h / 2.0 - 0.02), 0.006),
					B.mat(Color(0.8, 0.1, 0.1)), Vector3(90, 0, 0))
	return root


## Räsymatto: kolmen värin poikittaiset raidat (pituus X) ja hapsut päädyissä.
static func rasymatto(koko: Vector2, v1 := Color(0.62, 0.22, 0.18), v2 := Color(0.25, 0.4, 0.6), v3 := Color(0.85, 0.8, 0.65)) -> Node3D:
	var root := Node3D.new()
	root.name = "Rasymatto"
	_laatikko(root, Vector3(koko.x, 0.008, koko.y), Vector3(0, 0.004, 0), kangas(v1, 3, v2, v3, 0.06))
	for sx in [-1.0, 1.0]:
		_laatikko(root, Vector3(0.05, 0.003, koko.y * 0.96), Vector3(sx * (koko.x / 2.0 + 0.025), 0.0015, 0), pitsi(v3.darkened(0.05), 0.014))
	return root


## Patteri seinää vasten (takapinta z = 0, etu +Z): paneelipatteri rimoineen tai vanha valurautainen (vanha = true).
static func patteri(leveys := 0.9, vanha := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Patteri"
	var c := Color(0.94, 0.93, 0.89) if not vanha else Color(0.86, 0.83, 0.74)
	var m := emali(c)
	if not vanha:
		_laatikko(root, Vector3(leveys, 0.5, 0.05), Vector3(0, 0.4, 0.075), m)
		var n := int(leveys / 0.05)
		for i in n:
			_laatikko(root, Vector3(0.014, 0.46, 0.008), Vector3(-leveys / 2.0 + 0.025 + i * 0.05, 0.4, 0.103), emali(c.darkened(0.06)))
		_laatikko(root, Vector3(leveys, 0.01, 0.06), Vector3(0, 0.655, 0.075), emali(c.darkened(0.15)))
		_osa(root, B.cyl(0.02, 0.02, 0.05, 12), Vector3(leveys / 2.0 + 0.035, 0.6, 0.08), emali(Color(0.95, 0.95, 0.95)))
		putki(root, Vector3(leveys / 2.0 + 0.035, 0.57, 0.08), Vector3(leveys / 2.0 + 0.035, 0.0, 0.08), 0.01, kromi())
		for sx in [-1.0, 1.0]:
			_laatikko(root, Vector3(0.03, 0.04, 0.05), Vector3(sx * leveys * 0.35, 0.67, 0.025), m)
	else:
		var n := int(leveys / 0.065)
		for i in n:
			var x := -leveys / 2.0 + 0.0325 + i * 0.065
			for dz in [0.05, 0.1]:
				_osa(root, B.cyl(0.022, 0.022, 0.5, 10), Vector3(x, 0.43, dz), m)
		_laatikko(root, Vector3(leveys, 0.04, 0.1), Vector3(0, 0.69, 0.075), m)
		_laatikko(root, Vector3(leveys, 0.04, 0.1), Vector3(0, 0.17, 0.075), m)
		for sx in [-1.0, 1.0]:
			_laatikko(root, Vector3(0.05, 0.15, 0.07), Vector3(sx * leveys * 0.4, 0.075, 0.075), m)
		_osa(root, B.cyl(0.035, 0.035, 0.012, 12), Vector3(leveys / 2.0 + 0.05, 0.69, 0.1), B.mat(Color(0.1, 0.1, 0.1)), Vector3(90, 0, 0))
		putki(root, Vector3(leveys / 2.0 + 0.05, 0.69, 0.075), Vector3(leveys / 2.0, 0.69, 0.075), 0.015, m)
	return root


## Pesuallas ja peili seinään (takapinta z = 0, etu +Z): posliiniallas, hanat, viemäriputki, lasihylly mukeineen.
static func pesuallas() -> Node3D:
	var root := Node3D.new()
	root.name = "Pesuallas"
	var posl := emali(Color(0.95, 0.95, 0.93))
	var kr := kromi()
	var kuori := _osa(root, B.cyl(0.25, 0.19, 0.17, 26), Vector3(0, 0.76, 0.25), posl)
	kuori.scale = Vector3(1.0, 1.0, 0.8)
	var sisa := _osa(root, B.cyl(0.2, 0.2, 0.002, 26), Vector3(0, 0.846, 0.26), emali(Color(0.82, 0.84, 0.84)))
	sisa.scale = Vector3(1.0, 1.0, 0.74)
	_osa(root, B.cyl(0.02, 0.02, 0.002, 10), Vector3(0, 0.848, 0.28), kr)
	_laatikko(root, Vector3(0.5, 0.12, 0.06), Vector3(0, 0.86, 0.03), posl)
	for sx in [-1.0, 1.0]:
		_osa(root, B.cyl(0.018, 0.022, 0.035, 12), Vector3(sx * 0.11, 0.937, 0.04), kr)
		_osa(root, B.cyl(0.009, 0.009, 0.006, 8), Vector3(sx * 0.11, 0.957, 0.04), B.mat(Color(0.85, 0.12, 0.1) if sx < 0.0 else Color(0.1, 0.3, 0.85)))
	putki(root, Vector3(0, 0.92, 0.04), Vector3(0, 0.98, 0.04), 0.012, kr)
	putki(root, Vector3(0, 0.98, 0.04), Vector3(0, 0.965, 0.15), 0.009, kr)
	putki(root, Vector3(0, 0.68, 0.27), Vector3(0, 0.47, 0.2), 0.02, kr)
	putki(root, Vector3(0, 0.47, 0.2), Vector3(0, 0.47, 0.0), 0.02, kr)
	_puu(root, Vector3(0.48, 0.62, 0.02), Vector3(0, 1.5, 0.01), Color(0.45, 0.3, 0.18))
	_laatikko(root, Vector3(0.42, 0.56, 0.004), Vector3(0, 1.5, 0.022), peili()).name = "Peili"
	_laatikko(root, Vector3(0.42, 0.012, 0.11), Vector3(0, 1.14, 0.055), lasi(Color(0.75, 0.88, 0.88), 0.5))
	_osa(root, B.cyl(0.028, 0.024, 0.09, 12), Vector3(-0.11, 1.191, 0.06), lasi(Color(0.85, 0.92, 0.95), 0.45))
	_laatikko(root, Vector3(0.012, 0.15, 0.012), Vector3(-0.1, 1.24, 0.06), B.mat(Color(0.2, 0.55, 0.85)), Vector3(0, 0, -12))
	_laatikko(root, Vector3(0.075, 0.025, 0.045), Vector3(0.1, 1.159, 0.06), B.mat(Color(0.92, 0.86, 0.5)))
	return root


## Naulakko (takapinta z = 0, etu +Z): puulauta, koukut, hattuhylly ja halutessa naulassa roikkuva takki.
static func naulakko(koukkuja := 4, takki := Color(0, 0, 0, 0), pv := Color(0.5, 0.33, 0.18)) -> Node3D:
	var root := Node3D.new()
	root.name = "Naulakko"
	var w := 0.16 * koukkuja + 0.1
	_puu(root, Vector3(w, 0.09, 0.022), Vector3(0, 0, 0.011), pv)
	for i in koukkuja:
		var x := -w / 2.0 + 0.13 + i * 0.16
		_osa(root, B.cyl(0.006, 0.006, 0.07, 6), Vector3(x, 0.0, 0.055), kromi(), Vector3(90, 0, 0))
		_osa(root, B.sphere(0.011, 8), Vector3(x, 0.012, 0.09), kromi())
	_puu(root, Vector3(w, 0.018, 0.2), Vector3(0, 0.22, 0.1), pv)
	for sx in [-1.0, 1.0]:
		_puu(root, Vector3(0.02, 0.16, 0.12), Vector3(sx * (w / 2.0 - 0.03), 0.14, 0.06), pv)
	if takki.a > 0.0:
		var x0 := -w / 2.0 + 0.13
		var tk := kangas(takki, 0, takki.lightened(0.15), takki.darkened(0.25), 0.05)
		_laatikko(root, Vector3(0.42, 0.75, 0.12), Vector3(x0 + 0.05, -0.42, 0.1), tk).name = "Takki"
		_laatikko(root, Vector3(0.1, 0.6, 0.1), Vector3(x0 - 0.18, -0.38, 0.11), tk, Vector3(0, 0, -6))
		_laatikko(root, Vector3(0.1, 0.6, 0.1), Vector3(x0 + 0.28, -0.38, 0.11), tk, Vector3(0, 0, 6))
		_laatikko(root, Vector3(0.22, 0.09, 0.14), Vector3(x0 + 0.05, -0.04, 0.095), tk)
		for i in 4:
			_osa(root, B.cyl(0.01, 0.01, 0.006, 8), Vector3(x0 + 0.05, -0.18 - i * 0.14, 0.163), B.mat(Color(0.12, 0.1, 0.08)), Vector3(90, 0, 0))
	return root


## Kattolamppu (juuri = kiinnityskohta katossa, lamppu roikkuu alaspäin): 0 oranssi 70-luvun kupu, 1 vanha
## kangasvarjostin, 2 paljas hehkulamppu johdon päässä. Meta "valo_y" = lampun korkeus juuresta (negatiivinen).
static func kattolamppu(laji := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Kattolamppu"
	var johto := B.mat(Color(0.12, 0.11, 0.1))
	match laji:
		0:
			putki(root, Vector3.ZERO, Vector3(0, -0.4, 0), 0.005, johto, 6)
			_osa(root, B.cyl(0.05, 0.05, 0.03, 16), Vector3(0, -0.4, 0), emali(Color(0.92, 0.5, 0.12)))
			_osa(root, B.cyl(0.06, 0.2, 0.15, 24), Vector3(0, -0.49, 0), emali(Color(0.95, 0.52, 0.1)))
			_osa(root, B.cyl(0.19, 0.19, 0.004, 24), Vector3(0, -0.566, 0), hehku(Color(1.0, 0.86, 0.6), 1.6))
			root.set_meta("valo_y", -0.6)
		1:
			putki(root, Vector3.ZERO, Vector3(0, -0.45, 0), 0.005, johto, 6)
			_osa(root, B.cyl(0.11, 0.22, 0.2, 24), Vector3(0, -0.55, 0), kangas(Color(0.9, 0.84, 0.66), 5))
			_osa(root, B.cyl(0.222, 0.222, 0.03, 24), Vector3(0, -0.66, 0), pitsi(Color(0.92, 0.86, 0.66), 0.03))
			_osa(root, B.sphere(0.04, 12), Vector3(0, -0.6, 0), hehku(Color(1.0, 0.85, 0.6), 2.0))
			root.set_meta("valo_y", -0.62)
		_:
			putki(root, Vector3.ZERO, Vector3(0, -0.36, 0), 0.004, johto, 6)
			_osa(root, B.cyl(0.017, 0.017, 0.05, 10), Vector3(0, -0.385, 0), B.mat(Color(0.08, 0.08, 0.08)))
			_osa(root, B.sphere(0.034, 14), Vector3(0, -0.44, 0), hehku(Color(1.0, 0.82, 0.55), 3.0))
			root.set_meta("valo_y", -0.44)
	# Lamppu ei heitä varjoja: kattoa ei ole, joten päivänvalo piirsi varjon pyöreäksi läiskäksi lattiaan, ja
	# pitsireunuksen reiät heijastuivat lampun omasta valosta seinille isoina kaarina.
	for c in root.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Moccamaster-tyyppinen kahvinkeitin: jalusta, vesisäiliö, suodatinsuppilo ja lasikannu lämpölevyllä. Etu +Z.
static func kahvinkeitin() -> Node3D:
	var root := Node3D.new()
	root.name = "Kahvinkeitin"
	var musta := emali(Color(0.12, 0.12, 0.12))
	_laatikko(root, Vector3(0.18, 0.05, 0.25), Vector3(0, 0.025, 0), musta)
	_osa(root, B.cyl(0.065, 0.065, 0.26, 16), Vector3(0, 0.18, -0.07), lasi(Color(0.9, 0.9, 0.9), 0.55))
	_laatikko(root, Vector3(0.06, 0.24, 0.06), Vector3(0, 0.17, -0.08), musta)
	_osa(root, B.cyl(0.075, 0.04, 0.09, 16), Vector3(0, 0.27, 0.04), emali(Color(0.12, 0.12, 0.12)))
	_osa(root, B.cyl(0.07, 0.068, 0.13, 16), Vector3(0, 0.12, 0.04), lasi(Color(0.3, 0.18, 0.08), 0.75))
	_osa(root, B.cyl(0.072, 0.072, 0.015, 16), Vector3(0, 0.19, 0.04), musta)
	_laatikko(root, Vector3(0.02, 0.09, 0.03), Vector3(0, 0.12, 0.125), musta)
	return root


## Ruukkukasvi: terrakottaruukku, multa ja lehdet (kukat = punaiset kukinnot, pelargonia).
static func kasvi(kukat := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Kasvi"
	_osa(root, B.cyl(0.065, 0.05, 0.11, 14), Vector3(0, 0.055, 0), B.mat(Color(0.72, 0.36, 0.2)))
	_osa(root, B.cyl(0.058, 0.058, 0.01, 14), Vector3(0, 0.106, 0), B.mat(Color(0.2, 0.13, 0.08)))
	for i in 7:
		var a := i * TAU / 7.0
		var lehti := _osa(root, B.sphere(0.5, 10), Vector3(cos(a) * 0.05, 0.15 + 0.02 * float(i % 3), sin(a) * 0.05),
			B.mat(Color(0.2, 0.45, 0.18).lerp(Color(0.32, 0.55, 0.22), float(i % 2))))
		lehti.scale = Vector3(0.09, 0.025, 0.06)
		lehti.rotation = Vector3(0.0, -a, 0.35)
	if kukat:
		for i in 3:
			var a := i * TAU / 3.0 + 0.4
			_osa(root, B.sphere(0.022, 8), Vector3(cos(a) * 0.035, 0.22 + 0.015 * i, sin(a) * 0.035), B.mat(Color(0.86, 0.15, 0.18)))
	return root
