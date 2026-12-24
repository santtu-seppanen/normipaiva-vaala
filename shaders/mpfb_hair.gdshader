shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// MPFB-hiukset ja kulmat: alfa tekstuurista, väri look-arvosta ja tekstuurin kirkkaus suortuvien vaihteluna.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(0.25, 0.18, 0.12, 1.0);
uniform float karheus = 0.55;
uniform vec3 hohde : source_color = vec3(0.0);  // suortuvien kiilto mustassa tukassa (väri * kirkkaus ei erotu, kun väri on musta)
uniform float metalli = 0.0;  // patsas (looks.gd pronssiksi)
uniform float hehku = 0.0;  // vaalean tukan läpikuultavuus
uniform float katko_y = -10.0;  // kampauksen pituus: lepokorkeus (m, rungon avaruus; CUSTOM0 = lepopaikka), jonka alapuolta ei piirretä; -10 = ei leikata
uniform float katko_aalto = 1.0;  // leikkausreunan aaltoilu
uniform float katko_ripsu = 0.0;  // latvojen epätasaisuus (m): suortuvakaistat eri pituisia
uniform float katko_kaari = 0.0;  // latvan kaari (1/m): reunat lyhyemmät kuin keskikohta (U-muoto)
uniform float kiilto = 0.4;  // heijastus
uniform float kirkkain = 1.5;  // tekstuurin vaaleiden suortuvien kirkkaus enintään (vaalea tukka paloisi keltaiseksi)
// Kampaus (kampaus.gd): suortuvakuvio tekstuurin pituussuunnassa (UV.y juuresta latvaan) ja laineiden varjostus.
uniform float suortuvat = 0.0;  // 0 = pelkkä tekstuuri; 1 = kimput ja hiukset erottuvat, tekstuurin maalatut kiillot tasataan
uniform float laine_varjo = 0.0;  // laineen pohjat tummemmiksi ja harjat vaaleammiksi (CUSTOM0.a = laineen vaihe -1..1)
// 1 = normaalit osoittavat tukan sisältä ulospäin riippumatta kolmion suunnasta (kampaus.gd _ulos): sisäpinta (normaali
// poispäin kamerasta) jää varjoon, muuten taivas heijastuu siitä ja latvat näyttävät sinertäviltä.
uniform float sisus = 0.0;

// Vanhan miehen harveneva tukka (vanhuus.gd): 1 = CUSTOM0.r on pisteen kaljuus, jonka mukaan suortuvia jätetään pois.
uniform float kalju = 0.0;
uniform vec2 katko_ylos = vec2(0.0);  // leikkausreunan nousu ohimoilla (m) ja kallon keskikohdan z
// Pitkän tukan heilunta (scripts/heilunta.gd, docs/heilunta.md): x = lepokorkeus, josta alaspäin tukka heiluu, y = heiluvan
// osan pituus (0 = ei heilu), z = vartalon akselin z, w = 1 poninhännässä ja letissä. Siirtymät luurangon avaruudessa.
uniform vec4 heilu = vec4(0.0);
uniform vec3 heilu_keski = vec3(0.0);  // siirto tukan puolivälissä
uniform vec3 heilu_latva = vec3(0.0);  // siirto latvassa
uniform vec2 heilu_kierto = vec2(0.0);  // jälkeenjäänti kierrossa (rad) ja leviäminen (m)
uniform mat3 heilu_kanta = mat3(1.0);  // selän kierto lepoasennosta
varying vec3 lepo;
varying float laine_v;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Pehmeä yksiulotteinen kohina: vierekkäiset suortuvat eri sävyisiä.
float juova(float x) {
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(floor(x)), hash(floor(x) + 1.0), f);
}

// Sama kaava kuin heilunta.gd siirto. t = matka tukkaa pitkin (0 tyvi, 1 latva): käyrä kulkee tyvestä puolivälin ja latvan
// siirtymien kautta. Irtotukasta poistetaan vartaloon päin osoittava osa ja lisätään hieman ulospäin (tukka kulkee
// hartioiden yli), ja latva nousee, ettei hius veny.
vec3 heilahdus(vec3 p, float irti) {
	float t = clamp((heilu.x - p.y) / heilu.y, 0.0, 1.0);
	vec3 s = heilu_keski * (8.0 * t * t * (1.0 - t)) + heilu_latva * (t * t * (2.0 * t - 1.0));
	vec3 ylos = heilu_kanta[1];
	if (heilu.w < 0.5) {
		vec3 o = vec3(p.x, 0.0, p.z - heilu.z - 0.06 * t);
		float r = length(o);
		o = heilu_kanta * (o / max(r, 0.001));
		s *= 1.0 + 0.22 * t * sin(p.x * 43.0 + p.z * 29.0);
		s += (cross(ylos, o) * (heilu_kierto.x * r) + o * heilu_kierto.y) * (t * t);
		s += o * (0.24 * length(s) - min(dot(s, o), 0.0));
	}
	vec3 sivu = s - ylos * dot(s, ylos);
	return (s + ylos * min(dot(sivu, sivu) * 0.6 / (t * heilu.y + 0.001), 0.5 * length(sivu))) * irti;
}

void vertex() {
	lepo = CUSTOM0.xyz;
	laine_v = CUSTOM0.a;
	if (heilu.y > 0.0) {
		VERTEX += heilahdus(CUSTOM0.xyz, CUSTOM1.r);
	}
}

void fragment() {
	// Leikkaus hieman aaltoilevana, ettei reuna ole viivasuora; ripsu = suortuvakaistat (7 mm) eri pituisia.
	float kaista = fract(sin(floor(lepo.x * 140.0) * 12.9898 + floor(lepo.z * 60.0) * 4.1) * 43758.5453);
	if (katko_y > -5.0 && lepo.y < katko_y + katko_aalto * (0.012 * sin(lepo.x * 70.0) + 0.007 * sin(lepo.x * 190.0 + lepo.z * 40.0))
			+ katko_ripsu * kaista * kaista + katko_kaari * lepo.x * lepo.x + katko_ylos.x * smoothstep(-0.01, 0.06, lepo.z - katko_ylos.y)) {
		discard;
	}
	if (kalju > 0.5 && lepo.x > 0.02) {
		// Suortuva säilyy, jos sen oma satunnaisluku on kaljuutta suurempi: reuna harvenee vähitellen, ei viivana.
		float s = 0.55 * juova(UV.x * 170.0) + 0.3 * juova(UV.x * 460.0 + 9.0) + 0.15 * juova(UV.y * 40.0 + UV.x * 90.0);
		// Takapuoli pois: pään toisen puolen suortuvien sisäpinta näkyisi päälaen yllä tummina hippuina.
		if (lepo.x > 0.2 + 0.7 * s || !FRONT_FACING) {
			discard;
		}
	}
	vec4 t = texture(tex, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float hl = clamp((l - 0.05) / 0.12, 0.0, 1.0);  // vain kirkkaimmat suortuvat kiiltävät
	ALBEDO = color.rgb * clamp(0.45 + l * 2.4, 0.2, kirkkain) + hohde * (hl * hl * 0.5);
	if (suortuvat > 0.0) {
		// Kimput (n. 2 cm), suortuvat (6 mm) ja hiukset (2 mm) kulkevat tekstuurin pituussuunnassa hieman mutkitellen.
		// Hienoin taso häivytetään kaukaa (ei välkettä). Tekstuurin maalattu kiiltokaari ja vaaleat juuret tasataan:
		// ne näkyisivät päälaella läikkinä ja sahalaitana.
		float ux = UV.x + 0.003 * sin(UV.y * 31.0 + UV.x * 55.0);
		float hieno = 1.0 - smoothstep(0.25, 0.9, fwidth(ux * 900.0));
		float keski = 1.0 - smoothstep(0.25, 0.9, fwidth(ux * 330.0));
		float su = 0.42 * juova(ux * 110.0) + 0.04 + keski * 0.33 * juova(ux * 330.0 + 17.0) + hieno * 0.21 * juova(ux * 900.0 + 5.0)
				+ (1.0 - keski) * 0.165 + (1.0 - hieno) * 0.105;
		su = smoothstep(0.12, 0.88, su);
		float tasattu = clamp(0.86 + l * 0.7, 0.8, 1.05);
		vec3 kuvio = color.rgb * tasattu * mix(1.0 - 0.5 * suortuvat, 1.0 + 0.08 * suortuvat, su) + hohde * (su * su * su * 0.4);
		ALBEDO = mix(ALBEDO, kuvio, clamp(suortuvat, 0.0, 1.0));
		ANISOTROPY = 0.5;
	}
	ALBEDO *= 1.0 + laine_varjo * laine_v;
	float sisalla = 0.0;
	float sisapinta = FRONT_FACING ? 0.0 : 1.0;  // tukan sisäpinta ei kiillä: niskakärjen läpi näkyvä toinen puoli loisti auringossa harmaana
	if (sisus > 0.5) {
		sisapinta = 0.0;
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL;  // Godot kääntää takapuolen normaalin: takaisin kampauksen omaksi
		sisalla = smoothstep(0.05, 0.35, -dot(NORMAL, VIEW));
	}
	// Kamerasta poispäin osoittava normaali peilataan katselijaan päin.
	NORMAL = normalize(NORMAL - 2.0 * min(dot(NORMAL, VIEW), 0.0) * VIEW);
	// Kiillon suunta: poikki hiusten, jotka laskeutuvat pintaa pitkin alas. Mallin tangentit eivät kelpaa: normaali on
	// kampauksen oma, ja neljäsosassa long01:n kolmioista tangentti on sen suuntainen, jolloin anisotrooppinen heijastus
	// räjähtää valkoiseksi laikuksi (näkyi poskien suortuvissa).
	vec3 ylos = normalize(MODEL_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0));
	ylos = normalize((VIEW_MATRIX * vec4(ylos, 0.0)).xyz + vec3(0.0, 0.0, 0.02));
	vec3 poikki = cross(ylos, NORMAL);
	TANGENT = length(poikki) > 0.02 ? normalize(poikki) : normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0) + vec3(0.1)));
	BINORMAL = cross(NORMAL, TANGENT);
	ALBEDO *= 1.0 - 0.45 * sisalla;
	BACKLIGHT = ALBEDO * (hehku * 3.0);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = karheus;
	SPECULAR = kiilto * (1.0 - 0.9 * max(sisalla, sisapinta));
	METALLIC = metalli;
}
