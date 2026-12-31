shader_type spatial;
render_mode cull_disabled;
// Kaukopuu kuvakorttina (forest.gd, yli near_end m): lähipuusta otettu kuva (assets/puut/kaukopuut.png, tools/kaukopuut.gd).
// Pystykortti kääntyy katsojaan pystyakselin ympäri. Ylhäältä katsottaessa (drooni, harju, torni) latvuksen korkeudella on lisäksi
// vaakakortti, jossa on kuva puusta ylhäältä. VERTEX.xy = paikka kortilla (-0,5..0,5 ja 0..1), VERTEX.z = 1: vaakakortti.
// Normaali lasketaan pyöreän latvuksen mukaan, joten aurinko valaisee puun sivulta kuten lähipuun.

uniform sampler2D kuva : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D tree_a : filter_nearest, repeat_disable;
uniform sampler2D tree_b : filter_nearest, repeat_disable;
uniform float ref_h = 10.0;
uniform float ref_r = 2.0;
global uniform vec3 lod_eye;
uniform float lod_min = 0.0;
uniform float lod_max = 100000.0;
uniform float laji = 0.0;
uniform vec2 koko = vec2(8.0, 10.0);  // pystykortin leveys ja korkeus viitepuussa (m)
uniform float latvus = 0.6;  // vaakakortin korkeus (osuus pituudesta)
uniform float suunta = 1.0;  // valon suuntaherkkyys: 1 = umpinainen kartio (kuusi), 0 = itseään varjostava latvus, alle 0 = valo paistaa läpi (mänty)
uniform vec3 savytys = vec3(1.0);  // kortin lehtien väri lähipuun väriksi maan tasolta katsottuna (mitattu: puut_kuvat.gd)
uniform vec3 savytys_yla = vec3(1.0);  // sama yläviistosta (yli YLA): latvuksen aurinkoinen päällys näkyy
uniform vec3 runko = vec3(1.0);  // rungon sävy: lähipuun kaarna heijastaa taivasta, kortti ei kiillä
uniform vec2 solu = vec2(0.1, 0.5714);  // kuvan sarakkeen leveys ja ylärivin osuus korkeudesta

const float ITSEVARJO = 3.0;  // m
const float YLA = 0.57;  // katsojan korkeuskulman sini (35 astetta), jolla savytys_yla on täysi

varying vec2 ruutu;
varying vec3 oikea;
varying vec3 kohti;
varying float vaaka;
varying float savy;
varying vec3 paikka;
varying float yla;

// OpenGL (selain) antaa kuvan värin ja ottaa ALBEDOn sRGB:nä: sävyt lasketaan lineaarisina kuten Vulkanilla.
vec3 lineaariseksi(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(c, vec3(2.2)) : c;
}

vec3 ulos(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c;
}

void vertex() {
	int w = textureSize(tree_a, 0).x;
	int i = int(INSTANCE_CUSTOM.x + 0.5) + int(INSTANCE_CUSTOM.y + 0.5) * 2048 + INSTANCE_ID;
	ivec2 c = ivec2(i % w, i / w);
	vec4 a = texelFetch(tree_a, c, 0);
	vec4 b = texelFetch(tree_b, c, 0);
	float sy = a.w / ref_h;
	float sx = clamp(b.x * 255.0 / 40.0 / ref_r, sy * 0.55, sy * 1.6);
	vec3 tyvi = (MODEL_MATRIX * vec4(a.xyz, 1.0)).xyz;
	float d = distance(tyvi.xz, lod_eye.xz);
	vec3 e = lod_eye - tyvi - vec3(0.0, a.w * 0.5, 0.0);
	float nousu = e.y / max(length(e), 0.01);  // katsojan korkeuskulman sini
	yla = clamp(nousu / YLA, 0.0, 1.0);
	vaaka = VERTEX.z;
	bool pois = d < lod_min || d >= lod_max || (vaaka > 0.5 ? nousu < 0.55 : nousu > 0.94);
	vec2 k = d > 0.01 ? e.xz / max(length(e.xz), 0.001) : vec2(0.0, 1.0);
	kohti = vec3(k.x, 0.0, k.y);
	oikea = vec3(k.y, 0.0, -k.x);
	float muunnelma = step(0.5, fract(b.z * 7.0));
	float peili = fract(b.z * 23.0) < 0.5 ? -1.0 : 1.0;
	vec3 v = vec3(0.0);
	if (!pois) {
		mat3 m = transpose(mat3(MODEL_MATRIX));  // solmu on enintään kierretty: maailman suunta solmun kehykseen
		if (vaaka > 0.5) {
			float kulma = b.z * 6.2831853;
			vec2 q = vec2(VERTEX.x, VERTEX.y - 0.5) * koko.x * sx;
			v = a.xyz + vec3(cos(kulma) * q.x - sin(kulma) * q.y, latvus * a.w, sin(kulma) * q.x + cos(kulma) * q.y);
		} else {
			v = a.xyz + m * (oikea * VERTEX.x * koko.x * sx * peili) + vec3(0.0, VERTEX.y * koko.y * sy, 0.0);
		}
	}
	oikea *= peili;
	if (IN_SHADOW_PASS && !pois) {
		// Kortti ei saa varjostaa itseään: varjon heittäjä siirtyy valonsäteen suuntaan taaksepäin, jolloin varjo maassa pysyy paikallaan.
		v -= transpose(mat3(MODEL_MATRIX)) * normalize(INV_VIEW_MATRIX[2].xyz) * ITSEVARJO;
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 1.0, 0.0);
	ruutu = UV;
	float y = vaaka > 0.5 ? solu.y + UV.y * (1.0 - solu.y) : UV.y * solu.y;
	UV = vec2((laji * 2.0 + muunnelma + UV.x) * solu.x, y);
	savy = b.w - 0.5;
	paikka = tyvi;
}

void fragment() {
	vec4 t = texture(kuva, UV);
	// Pienennetyn kuvan peitto harvenee: alfaa vahvistetaan mipmap-tason mukaan, muuten kaukainen latvus ohenee.
	vec2 px = UV * vec2(textureSize(kuva, 0));
	vec2 dx = dFdx(px);
	vec2 dy = dFdy(px);
	float taso = max(0.0, 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1.0)));
	float nz = texture(noise_tex, paikka.xz * 0.15 + vec2(ruutu.y * 0.6, ruutu.x * 0.4)).r;
	t.rgb = lineaariseksi(t.rgb);
	// Latvus on vihreä, runko (kaarna, tuohi) ei: rungossa vihreän osuus on alle 0, lehdissä yli 0,2. Ilman rajaa runko sai lehtien
	// sävytyksen ja muuttui violetiksi, ja koivun tuohi sinersi latvuksen aukoissa.
	float lehti = smoothstep(0.02, 0.15, (t.g - max(t.r, t.b)) / max(t.g, 0.001));
	vec3 c = t.rgb * mix(runko, mix(savytys, savytys_yla, yla), lehti);
	// Rungon ja lehden rajalla pisteessä on kumpaakin, ja lehtien kerroin värjäsi koivun tuohen siniseksi: lehti tai tuohi ei ole
	// vihreää sinisempi eikä punaisempi kuin kuvassa.
	c.rb = min(c.rb, max(vec2(c.g), t.rb * runko.rb));
	c *= (1.0 + savy * 0.35) * (0.8 + nz * 0.4);
	float sivu = (ruutu.x - 0.5) * 2.6;
	vec3 n;
	if (vaaka > 0.5) {
		n = normalize(vec3(sivu * 0.5, 1.0, (ruutu.y - 0.5) * 1.3));
	} else {
		float su = mix(1.0, suunta, lehti);
		float s = max(su, 0.0);
		n = normalize(oikea * sivu * mix(0.25, 1.0, s) + vec3(0.0, mix(1.2, 0.45, s), 0.0) + kohti * 0.7 * su);
	}
	ALBEDO = ulos(c);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = clamp(t.a * (1.0 + taso * 0.25), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;  // kiilto harmaannuttaisi kortin vastavalossa (normaali on sama koko latvuksessa)
	BACKLIGHT = c * 0.4;
}
