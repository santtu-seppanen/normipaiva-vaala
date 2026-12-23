shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Hiukset (kiharat.gd): pinta piirretään vierekkäisinä hiuskimppuina, ei sileänä nauhana. Kimput päättyvät latvassa eri
// kohtiin, suortuvan reunat ja hiusraja harvenevat rasterina (pehmeä reuna, ei leikattua nauhaa) ja jokaisella kimpulla
// on oma sävynsä. Kaukaa kimput sulautuvat yhtenäiseksi pinnaksi (ei välkettä).
// UV.x poikki suortuvan (massalla pään ympäri), UV.y juuresta (0) latvaan (1), UV2.y laji (0 suortuva, 2 hiusmassa),
// UV2.x massalla 1 = reuna on hiusraja (kasvojen kohta: tukka harvenee reunaa kohti), 0 = verhon alareuna,
// COLOR.rgb sävy (sRGB), COLOR.a suortuvan satunnaisluku (vakio suortuvalla).
uniform float karheus = 0.5;
uniform float kiilto = 0.3;  // heijastus: mustalla tukalla pieni, muuten taivas heijastuu ja tukka näyttää harmaalta
uniform float kimppuja = 14.0;  // suortuvan leveydellä
uniform float kimppuja_massa = 640.0;  // pään ympäri
uniform float kontrasti = 1.0;  // kimppujen sävyero ja reunavarjo: vaaleassa tukassa pienempi (muuten pinta näyttää vakosametilta)
uniform float hehku = 0.0;  // vaalean tukan läpikuultavuus: valo tulee tukan läpi, varjon puoli ei harmaannu (BACKLIGHT: riippuu valosta, hämärässä ei hehku)
// Hattu (kiharat.gd liita): tason (verkon avaruus, normaali ylös) yläpuolinen tukka jää hatun sisään eikä sitä piirretä.
uniform vec4 hattu_taso = vec4(0.0, 1.0, 0.0, -10.0);
varying float hatun_alla;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	hatun_alla = -(dot(hattu_taso.xyz, VERTEX) + hattu_taso.w);
}

void fragment() {
	if (hatun_alla < 0.0) {
		discard;
	}
	bool massa = UV2.y > 1.5;
	float x = UV.x * (massa ? kimppuja_massa : kimppuja);
	float id = floor(x) + floor(COLOR.a * 255.0 + 0.5) * 17.0;
	float f = abs(fract(x) - 0.5) * 2.0;  // 0 kimpun keskellä, 1 reunalla
	float r1 = hash(id);
	float r2 = hash(id + 7.31);
	float lahella = 1.0 - smoothstep(0.3, 0.8, fwidth(x));
	// Reunat harvenevat rasterina (ei teräviä leikattuja reunoja): massalla hiusraja (UV2.x = 1), suortuvalla sivureunat
	// ja latva. Latvassa kimput päättyvät lisäksi hieman eri kohtiin.
	float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float tiheys = 1.0;
	if (massa) {
		tiheys = mix(1.0, clamp((1.0 - UV.y) / 0.12, 0.0, 1.0), UV2.x);
		tiheys *= tiheys;
	} else {
		float latva = 1.0 - 0.1 * r1 * r1 * lahella;
		tiheys = min(clamp((1.0 - abs(UV.x - 0.5) * 2.0) / 0.2, 0.0, 1.0), clamp((latva - UV.y) / 0.07, 0.0, 1.0));
	}
	if (tiheys < 1.0 && ign > tiheys) {
		discard;
	}
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	c *= mix(1.0, mix(1.0 - 0.2 * kontrasti, 1.0 + 0.14 * kontrasti, r1), lahella);
	c *= mix(1.0, 1.0 - 0.32 * kontrasti * f * f, lahella);  // kimpun reunat varjossa: pyöreä kimppu
	ALBEDO = c;
	BACKLIGHT = c * (hehku * 3.0);
	ROUGHNESS = karheus;
	SPECULAR = kiilto;
}
