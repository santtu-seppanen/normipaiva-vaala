// Puun sijoitus datatekstuurista (forest.gd, ONP3): indeksi = lohkon alku (custom data x + y * 2048) + INSTANCE_ID.
// tree_a: x, y, z, pituus (solmun paikallinen kehys); tree_b: latvuksen säde x40, laji, kaksi satunnaislukua.
// Malli on viitepituudelle ref_h ja latvuksen säteelle ref_r. Tarkkuustaso puukohtaisesti: puu piirretään,
// kun sen etäisyys katsojasta (globaali lod_eye maailmassa) on välillä [lod_min, lod_max).
// Saman mallin puut eroavat toisistaan: kiertokulma, peilikuva (latvus), kallistuva latva ja latvuksen alkukorkeus. Arvot tulevat
// satunnaisluvusta b.z, ja b.z = 0 (kaukopuiden kuvaus, forest.gd lahipuu) antaa suoran puun.

uniform sampler2D tree_a : filter_nearest, repeat_disable;
uniform sampler2D tree_b : filter_nearest, repeat_disable;
uniform float ref_h = 10.0;
uniform float ref_r = 2.0;
global uniform vec3 lod_eye;
uniform float lod_min = 0.0;
uniform float lod_max = 100000.0;
uniform bool trunk = false;
uniform float latvus_k = 0.0;  // latvuksen alkukorkeuden vaihtelu puusta toiseen (0,2 = +-10 % latvuksen pituudesta)

varying vec3 wpos;
varying float tint;

// Sävyt lasketaan lineaarisina. OpenGL (selain) antaa kuvan värin ja ottaa ALBEDOn sRGB:nä: kerroin suoraan siihen tummentaisi
// latvukset lähes mustiksi.
vec3 lineaariseksi(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(c, vec3(2.2)) : c;
}

vec3 ulos(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c;
}

void place_tree(inout vec3 v, inout vec3 n, int iid, vec2 base, mat4 model, out float tn) {
	int w = textureSize(tree_a, 0).x;
	int i = int(base.x + 0.5) + int(base.y + 0.5) * 2048 + iid;
	ivec2 c = ivec2(i % w, i / w);
	vec4 a = texelFetch(tree_a, c, 0);
	vec4 b = texelFetch(tree_b, c, 0);
	float r = b.x * 255.0 / 40.0;
	float sy = a.w / ref_h;
	float sx = trunk ? sy * 0.85 : clamp(r / ref_r, sy * 0.55, sy * 1.6);
	vec3 world = (model * vec4(a.xyz, 1.0)).xyz;
	float d = distance(world.xz, lod_eye.xz);
	if (d < lod_min || d >= lod_max) {
		v = vec3(0.0);
		tn = 0.0;
		return;
	}
	if (!trunk) {
		v.y = ref_h - (ref_h - v.y) * (1.0 + (fract(b.z * 17.0 + 0.5) - 0.5) * latvus_k);
		if (fract(b.z * 23.0) >= 0.5) {
			v.x = -v.x;
			n.x = -n.x;
		}
	}
	float ang = b.z * 6.2831853;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 xz = vec2(ca * v.x - sa * v.z, sa * v.x + ca * v.z) * sx;
	float t = max(v.y, 0.0) / ref_h;
	xz += vec2(cos(ang * 5.0), sin(ang * 5.0)) * t * t * a.w * 0.045 * fract(b.z * 29.0);
	v = vec3(xz.x, v.y * sy, xz.y) + a.xyz;
	vec2 nxz = vec2(ca * n.x - sa * n.z, sa * n.x + ca * n.z) / sx;
	n = normalize(vec3(nxz.x, n.y / sy, nxz.y));
	tn = b.w - 0.5;
}
