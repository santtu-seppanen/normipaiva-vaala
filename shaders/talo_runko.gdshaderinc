// Varjostimien talo.gdshader (yksipuolinen) ja talo_kaksi.gdshader (kaksipuolinen) yhteinen runko.
// Yhdistetyt talot, ikkunat, räystäät ja kourut (B.Batch, scripts/ikkunat.gd, scripts/rakennukset.gd): yksi materiaali kaikille pinnoille,
// joten koko talo on yksi piirtokutsu. COLOR.rgb = sävy (sRGB), COLOR.a = pinta 0,08:n välein ykkösestä alaspäin (build.gd PINTA_*,
// jossa laji on yli yhden: 2 - alfa). Yksittäinen kappale (B.mesh, B.aine) antaa saman uniformilla oma.
// 1.0 maalattu tasainen, 0.92 vaakapaneeli, 0.84 pystylaudoitus, 0.76 tiili, 0.68 rappaus, 0.60 betoni, 0.52 saumapelti (pystypinnassa profiilipelti), 0.44 betonitiili,
// 0.36 huopa, 0.20 paljas harmaantunut lauta (syyt pystyyn, ei saumoja: laudat ovat omia kappaleitaan), 0.12 suomupaanu, 0.04 lauta, jonka syysuunta tulee UV:stä metreinä (x leveyteen, y pituuteen), 0.28 lasi (COLOR.r = ikkunan oma arpa, COLOR.g = 0 kodin verhot tai julkisen tilan lasin leveys / 20 m,
// UV = laatikon etutahkon kolmannes: ks. ikkunat.gd).

#include "res://shaders/talo.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 oma = vec4(-1.0);  // alfa alle 0: väri ja laji verteksistä
uniform float hehku = 0.0;  // lasin takana palaa valo (Vaalan urheilutalo illalla)

varying vec3 wpos;
varying flat vec3 wnrm;
varying flat float arpa;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	arpa = fract(dot(floor(MODEL_MATRIX[3].xyz * 7.0), vec3(0.1031, 0.1130, 0.0973)));
}

vec3 savy(vec3 c) {
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

// Ikkuna ulkoa päivällä: tumma huone, verhot kummassakin reunassa tai valokappa ylhäällä, ja lasi heijastaa taivaan.
vec3 ikkuna(vec2 q, float a) {
	float a1 = fract(a * 7.13);
	float a2 = fract(a * 17.71);
	float a3 = fract(a * 31.37);
	vec3 huone = mix(vec3(0.05, 0.055, 0.06), vec3(0.13, 0.115, 0.095), a1 * (1.0 - q.y) * 0.8);
	huone = mix(huone, vec3(0.16, 0.15, 0.13), smoothstep(0.75, 1.0, q.y) * 0.35);  // valo lattialta ja ikkunalaudalta
	float fx = fwidth(q.x) * 1.5;
	float leveys = 0.10 + 0.20 * a2;
	float reuna = min(q.x, 1.0 - q.x);
	float sivu = (1.0 - smoothstep(leveys - fx, leveys + fx, reuna + 0.02 * sin(q.y * 5.0 + a * 40.0))) * step(0.18, a3);
	float kappa = (1.0 - smoothstep(0.17 - fx, 0.17 + fx, q.y + 0.015 * sin(q.x * 50.0))) * step(a1, 0.6);
	float laskos = 0.80 + 0.20 * sin(q.x * (70.0 + 30.0 * a2) + a * 30.0);
	laskos = mix(0.82, laskos, 1.0 - smoothstep(0.004, 0.02, fx));
	vec3 kangas = mix(vec3(0.66, 0.65, 0.61), mix(vec3(0.62, 0.50, 0.36), vec3(0.46, 0.52, 0.56), step(0.5, a3)), step(0.62, a2)) * laskos;
	return mix(huone, kangas * 0.72, max(sivu, kappa));
}

// Julkinen tila päivällä (kunnantalo, koulu, liike): valaistu huone, kattovalojen rivit ja paikoin pystysälekaihtimet. lev = lasin leveys (m).
vec3 julkilasi(vec2 q, float lev, float a) {
	float a1 = fract(a * 7.13);
	float a2 = fract(a * 17.71);
	vec3 huone = mix(vec3(0.15, 0.15, 0.145), vec3(0.075, 0.078, 0.08), smoothstep(0.05, 0.45, q.y));
	huone = mix(huone, vec3(0.17, 0.16, 0.14), smoothstep(0.72, 1.0, q.y) * 0.6);
	float x = q.x * lev;
	float fx = fwidth(x);
	if (lev > 1.5) {
		float valo = smoothstep(0.42, 0.36, abs(fract(x / 2.2 + a1) - 0.5) * 2.0) * smoothstep(0.035, 0.02, abs(q.y - 0.15));
		huone += vec3(0.42, 0.42, 0.38) * valo * (1.0 - smoothstep(0.1, 0.5, fx));
	}
	if (a2 > 0.6) {
		float reuna = smoothstep(0.35 + 0.4 * a1, 0.33 + 0.4 * a1, q.x);
		float sale = mix(0.86, 0.72 + 0.28 * step(0.25, fract(x / 0.11)), 1.0 - smoothstep(0.02, 0.06, fx));
		huone = mix(huone, vec3(0.50, 0.49, 0.45) * sale, reuna * step(q.y, 0.93));
	}
	return huone;
}

void fragment() {
	vec4 vari = oma.a < 0.0 ? COLOR : oma;
	int laji = int((1.0 - vari.a) / 0.08 + 0.5);
	vec3 base = savy(vari.rgb);
	vec3 col = base;
	float rough = 0.8;
	float metal = 0.0;
	vec3 k = vec3(0.0);
	float pysty = abs(wnrm.y);
	if (laji == 9) {
		vec2 q = fract(UV * vec2(3.0, 2.0));
		float a = fract(vari.r * 3.7 + arpa);
		col = savy(vari.g > 0.0 ? julkilasi(q, vari.g * 20.0, a) : ikkuna(q, a));
		rough = 0.06;
		SPECULAR = 0.9;
		EMISSION = (col + vec3(0.12)) * vec3(1.0, 0.74, 0.42) * hehku;
	} else if (laji >= 1 && laji <= 5 && pysty < 0.7) {
		vec2 t = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-4, 0.0));
		float u = dot(wpos.xz, t);
		float kind = laji == 1 ? 1.0 : (laji == 2 ? 0.75 : (laji == 3 ? 0.5 : (laji == 4 ? 0.25 : 0.0)));
		float kalt_u;
		float kalt_v;
		vec2 lika_uv;
		seinapinta(kind, base, u, wpos.y, fwidth(vec2(u, wpos.y)), col, rough, kalt_u, kalt_v, lika_uv);
		col *= likakerroin(texture(noise_tex, lika_uv).r, 0.90, 1.03);
		k = vec3(t.x * kalt_u, kalt_v, t.y * kalt_u);
	} else if (laji == 6 && pysty < 0.3) {
		// Seinän profiilipelti (hallit): harjat 0,2 m välein, levyt metrin levyisiä. Kyljet ottavat valon, kaukana kuvio sulaa sävyyn.
		vec2 t = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-4, 0.0));
		float u = dot(wpos.xz, t);
		float q = u / 0.2;
		float w = fwidth(u) / 0.2;
		float f = fract(q);
		float detail = 1.0 - smoothstep(0.2, 0.6, w);
		float ura = smoothstep(0.50, 0.58, f) * (1.0 - smoothstep(0.92, 1.0, f));
		float levy = pinta_haja(vec2(floor(u), 3.0)) * 0.06 - 0.03;
		col = base * (1.0 + levy * detail) * mix(0.93, mix(1.0, 0.84, ura), detail);
		col *= 1.0 - 0.35 * pinta_rako(u, 0.012, fwidth(u));
		col *= likakerroin(texture(noise_tex, vec2(u * 0.16, wpos.y * 0.04)).r, 0.88, 1.03);
		k.xz = t * (smoothstep(0.46, 0.52, f) * (1.0 - smoothstep(0.56, 0.62, f)) - smoothstep(0.88, 0.94, f)) * 0.45 * detail;
		rough = 0.6;
	} else if (laji >= 6 && laji <= 8 && wnrm.y > 0.3) {
		vec2 down = length(wnrm.xz) > 0.05 ? normalize(wnrm.xz) : vec2(1.0, 0.0);
		vec2 across = vec2(-down.y, down.x);
		float u = dot(wpos.xz, across);
		float w = dot(wpos.xz, down);
		float g = texture(noise_tex, vec2(u * 0.22, w * 0.05)).r;
		float kalt_u;
		float kalt_w;
		kattopinta(laji == 6 ? 1.0 : (laji == 7 ? 0.5 : 0.0), base, u, w, fwidth(vec2(u, w)), g, col, rough, metal, kalt_u, kalt_w);
		col *= likakerroin(g, 0.88, 1.04);
		k = vec3(across.x * kalt_u + down.x * kalt_w, 0.0, across.y * kalt_u + down.y * kalt_w);
	} else if (laji == 11 && pysty < 0.7) {
		// Suomupaanu: rivit 0,2 m, suomut 0,13 m limittäin, alareuna pyöristetty; yläpuolinen suomu varjostaa seuraavaa.
		vec2 t = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-4, 0.0));
		float u = dot(wpos.xz, t);
		vec2 q = vec2(u / 0.13, wpos.y / 0.2);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		float w = max(fwidth(u) / 0.13, fwidth(wpos.y) / 0.2);
		vec2 f = fract(q);
		float kaari = 0.30 * pow(abs(f.x - 0.5) * 2.0, 2.5);  // suomun alareunan korkeus rivin pohjasta
		float raja = f.y - kaari;
		float detail = 1.0 - smoothstep(0.25, 0.8, w);
		float varjo = 1.0 - smoothstep(0.0, 0.10 + w, abs(raja + 0.05));
		float suomu = raja > 0.0 ? pinta_haja(floor(q)) : pinta_haja(floor(q) - vec2(0.0, 1.0));
		float syy = texture(pinta_tex, vec2(u * 1.3, wpos.y * 0.6)).a;
		col = base * pinta_kerroin(syy, 0.35) * mix(0.90, (0.94 + 0.10 * suomu) * (1.0 - 0.55 * varjo), detail);
		col *= likakerroin(texture(noise_tex, vec2(u, wpos.y) * 0.05).r, 0.90, 1.03);
		k = vec3(0.0, -varjo * 0.4 * detail, 0.0);
		rough = 0.75;
	} else if (laji == 10 || laji == 12) {
		vec3 p = wpos;
		vec2 q = UV;
		if (laji == 10) {
			q = vec2(pysty > 0.7 ? p.x : dot(p.xz, normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-4, 0.0))), pysty > 0.7 ? p.z : p.y);
			q.y += floor(q.x * 5.5) * 0.822;
		}
		float u = q.x;
		vec4 puu = texture(pinta_tex, vec2(u * 1.1, q.y * 0.45));
		float laikku = texture(noise_tex, vec2(u * 0.5, p.y * 0.12)).r;
		col = base * pinta_kerroin(puu.r, 0.8);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))) * vec3(1.04, 1.0, 0.93), 0.45 * smoothstep(0.35, 0.65, laikku));
		col *= likakerroin(laikku, 0.86, 1.05);
		rough = 0.95;
	} else {
		// Maalattu lista, betoninen porras tai pelti: vain säänyt sävy. Katon alapinta on räystään aluslautaa.
		if (laji >= 6 && laji <= 8 && wnrm.y < -0.3) {
			col = savy(vec3(0.60, 0.57, 0.51));
		}
		col *= likakerroin(texture(noise_tex, (wpos.xz + wpos.y * vec2(0.9, 0.7)) * 0.35).r, 0.92, 1.03);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	if (dot(k, k) > 0.0) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(k, 0.0)).xyz);
	}
}
