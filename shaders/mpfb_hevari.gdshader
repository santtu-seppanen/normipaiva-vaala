shader_type spatial;
render_mode cull_disabled;  // kankaan nurja puoli näkyy lahkeen suusta ja kädenteistä (muuten aukosta näkyisi läpi)
// Hevariasu (scripts/hevariasu.gd; Katja): laji 0 = hihaton lyhyeksi leikattu bändipaita, laji 1 = kivipestyt revityt farkut.
// Kuviot lasketaan lepoasennon paikasta (CUSTOM0.xyz: rungon verkon avaruus, +Y ylös, +Z eteen, metrit; T-asento, kädet
// +-X), joten leikkaukset, painatus, saumat ja repeämät pysyvät kankaassa, kun hahmo liikkuu. Leikatut kohdat (hihat,
// kaula-aukko, helma, repeämät) jätetään piirtämättä: alla näkyy iho, koska vaate on vartalon pinnan paisutettu kopio.
uniform int laji = 0;
uniform vec4 color : source_color = vec4(0.05, 0.05, 0.055, 1.0);
uniform float rough = 0.9;
// Paita.
uniform sampler2D painatus : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 painatus_alue = vec4(0.0, 1.3, 0.25, 0.25);  // keski-x, yläreunan y, leveys, korkeus (m)
uniform float etu_z = 0.0;  // vartalon keskitaso: painatus vain etupuolella
uniform vec2 olka = vec2(0.17, 1.4);  // olkanivelen |x| ja y: hiha leikataan tästä
uniform vec3 kaula = vec3(0.0, 1.45, 0.0);  // kaula-aukon keskipiste (kaulan tyvi)
uniform float helma_y = 1.1;  // paita on leikattu tältä korkeudelta
// Farkut.
uniform vec3 jalka = vec3(0.09, 0.5, 0.0);  // reiden akselin |x|, polven y, akselin z
uniform float vyotaro_y = 1.0;  // housujen yläreuna
uniform float haara_y = 0.8;
uniform float lahje_y = -1.0;  // lahkeen suu (saappaan varren päällä): päärme ja tikkaus
// Hyllyntä kuten mpfb_cloth.gdshader (samat uniformit, character.gd _set_jiggle): pidä vertex() samana.
uniform vec3 jiggle_rinta = vec3(0.0);
uniform vec3 jiggle_rinta_ero = vec3(0.0);
uniform vec4 jiggle_rinta_taso = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec3 jiggle_vatsa = vec3(0.0);
uniform vec3 jiggle_pakara = vec3(0.0);
uniform float kutistus = 0.0;
varying vec3 rp;

float h13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h13(i), h13(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h13(i + vec3(0.0, 1.0, 0.0)), h13(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h13(i + vec3(0.0, 0.0, 1.0)), h13(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h13(i + vec3(0.0, 1.0, 1.0)), h13(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

// Repeämän kenttä: < 1 = reikä. q = (kaari reiden ympäri etupinnan keskeltä, y), rosa = reunan repaleisuus.
float reika(vec2 q, vec2 keski, vec2 koko, float rosa) {
	vec2 d = (q - keski) / koko;
	return dot(d, d) + rosa;
}

// Tikkaus: viiva etäisyydellä d (m) keskilinjasta, katkoviivana matkan s (m) mukaan.
float tikki(float d, float s) {
	return (1.0 - smoothstep(0.0007, 0.0014, abs(d))) * step(0.3, fract(s * 240.0));
}

void vertex() {
	rp = CUSTOM0.xyz;
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;
	VERTEX -= NORMAL * kutistus;
}

void fragment() {
	vec3 c = color.rgb;
	float karheus = rough;
	if (laji == 0) {
		float ax = abs(rp.x);
		float rosa = vn(rp * 170.0) - 0.5;  // leikatun reunan epätasaisuus (saksilla leikattu, n. 6 mm aallot)
		// Hihat pois olkanivelestä ulospäin; kädentie kaartuu kainalon alle.
		// T-asennossa hiha on vaakasuora putki olkapään korkeudella: leikkaus koskee vain sitä, ei kylkeä kainalon alla
		// (rinnan sivu voi olla olkaniveltä leveämmällä).
		vec2 kt = vec2((ax - (olka.x + 0.012)) / 0.04, (rp.y - (olka.y - 0.045)) / 0.07);
		if ((ax > olka.x - 0.004 + rosa * 0.006 && rp.y > olka.y - 0.1) || dot(kt, kt) < 1.0 + rosa * 0.12) {
			discard;
		}
		// Kaula-aukko leikattu väljäksi: edessä syvä, takana matala.
		vec2 ka = vec2(rp.x / 0.088, (rp.y - kaula.y) / (rp.z > kaula.z ? 0.092 : 0.04));
		if (rp.y > kaula.y - 0.11 && dot(ka, ka) < 1.0 + rosa * 0.1) {
			discard;
		}
		if (rp.y < helma_y + rosa * 0.009) {
			discard;
		}
		// Pesussa haalistunut musta: laikut ja hieman vaaleampi helman ja kädenteiden reunassa.
		float laikku = vn(rp * 30.0) * 0.6 + vn(rp * 110.0) * 0.4;
		c = color.rgb * (0.8 + 0.6 * laikku);
		float reuna = max(1.0 - smoothstep(0.0, 0.012, rp.y - helma_y), (1.0 - smoothstep(0.0, 0.01, olka.x - 0.004 - ax)) * step(olka.y - 0.1, rp.y));
		c = mix(c, c * 1.6 + vec3(0.012), reuna * 0.6);
		// Painatus edessä: kuva lepoasennon etuprojektiona, muste halkeillut pesussa.
		vec2 pu = vec2((rp.x - painatus_alue.x) / painatus_alue.z + 0.5, (painatus_alue.y - rp.y) / painatus_alue.w);
		if (rp.z > etu_z && pu.x > 0.0 && pu.x < 1.0 && pu.y > 0.0 && pu.y < 1.0) {
			vec4 pk = texture(painatus, pu);
			float halkeilu = smoothstep(0.16, 0.3, vn(rp * 380.0)) * (0.72 + 0.28 * smoothstep(0.28, 0.5, vn(rp * 85.0)));
			halkeilu = mix(halkeilu, 0.85, smoothstep(0.5, 1.5, fwidth(rp.x) * 380.0));  // kaukaa tasainen
			c = mix(c, pk.rgb, pk.a * halkeilu * 0.94);
		}
		karheus = 0.93;
	} else {
		float s = sign(rp.x);
		vec2 d = vec2(abs(rp.x) - jalka.x, rp.z - jalka.z);
		float kulma = atan(d.x, d.y);  // 0 = eteen, +90° = ulkosivu, 180° = taakse
		float kaari = kulma * 0.075;  // m reiden ympäri (säde n. 7,5 cm)
		bool lahje = rp.y < haara_y;
		float etu = smoothstep(0.25, 0.95, cos(kulma));
		float taka = smoothstep(0.25, 0.95, -cos(kulma));
		// Kivipesu: loimilankojen pystyjuovat, laikut ja kulumat (reiden etupinta, polvet, takamus).
		float juova = vn(vec3(rp.x * 850.0, rp.y * 40.0, rp.z * 850.0));
		juova = mix(juova, 0.5, smoothstep(0.5, 1.5, fwidth(rp.x) * 850.0));
		float laikku = vn(rp * 26.0) * 0.55 + vn(rp * 70.0) * 0.45;
		float reisi = smoothstep(jalka.y + 0.03, jalka.y + 0.16, rp.y) * (1.0 - smoothstep(haara_y - 0.02, haara_y + 0.1, rp.y));
		float polvi = 1.0 - smoothstep(0.02, 0.1, abs(rp.y - jalka.y));
		float istuin = smoothstep(haara_y - 0.01, haara_y + 0.07, rp.y) * (1.0 - smoothstep(haara_y + 0.13, haara_y + 0.22, rp.y));
		float kulunut = max(etu * max(reisi * 0.85, polvi), taka * istuin * 0.75);
		c = color.rgb * (0.74 + 0.34 * laikku + 0.14 * juova);
		c = mix(c, color.rgb * 1.75 + vec3(0.06, 0.07, 0.08), kulunut * (0.3 + 0.35 * laikku));
		// Saumat: ulkosivun ja sisäsivun sauma (tumma uurre, vaaleaksi hankautuneet reunat, ulkosaumassa tikkaus).
		vec3 lanka_c = vec3(0.72, 0.5, 0.2);
		if (lahje || abs(rp.x) > jalka.x) {
			float sd = d.y;  // etäisyys sivutasosta
			float ulko = step(0.0, d.x);
			if (lahje || ulko > 0.5) {
				float uurre = 1.0 - smoothstep(0.0008, 0.002, abs(sd));
				float harja = (1.0 - smoothstep(0.002, 0.006, abs(abs(sd) - 0.005))) * 0.5;
				c = mix(c, c * 1.35 + vec3(0.03), harja);
				c = mix(c, c * 0.45, uurre * 0.8);
				c = mix(c, lanka_c, tikki(sd - 0.006, rp.y) * ulko * 0.9);
			}
		}
		// Lahkeen päärme: taite ja tikkaus, suu kulunut vaaleaksi.
		float pa = rp.y - lahje_y;
		c = mix(c, c * 0.55, (1.0 - smoothstep(0.0008, 0.002, abs(pa - 0.016))) * 0.7);
		c = mix(c, lanka_c, tikki(pa - 0.012, kaari) * 0.9);
		c = mix(c, c * 1.4 + vec3(0.04), (1.0 - smoothstep(0.0, 0.005, pa)) * 0.6);
		// Vyötärökaitale, etusauma ja sepalus, etutaskut ja takataskut.
		float vk = vyotaro_y - 0.038;
		c = mix(c, c * 0.5, (1.0 - smoothstep(0.0006, 0.0018, abs(rp.y - vk))) * 0.8);
		c = mix(c, lanka_c, tikki(rp.y - vk - 0.004, rp.x + rp.z) * 0.9);
		if (rp.z > jalka.z && rp.y > haara_y + 0.02 && rp.y < vk) {
			c = mix(c, c * 0.45, (1.0 - smoothstep(0.0008, 0.002, abs(rp.x))) * 0.8);
			c = mix(c, lanka_c, tikki(rp.x - 0.024, rp.y) * step(haara_y + 0.075, rp.y) * 0.9);
			// Etutasku: kaari vyötäröltä sivusaumaan.
			vec2 tk = vec2(abs(rp.x) - (jalka.x + 0.075), rp.y - vk);
			float kaari_d = length(tk * vec2(1.0, 0.85)) - 0.085;
			if (tk.x < 0.0 && tk.y < 0.0) {
				c = mix(c, c * 0.5, (1.0 - smoothstep(0.0008, 0.002, abs(kaari_d))) * 0.7);
				c = mix(c, lanka_c, tikki(kaari_d - 0.005, atan(tk.y, tk.x) * 0.085) * 0.9);
			}
		}
		if (rp.z < jalka.z && rp.y > haara_y) {
			// Takatasku: suorakaide, jonka alareuna on kärjellään.
			vec2 tq = vec2(abs(rp.x) - jalka.x * 0.98, rp.y - mix(haara_y, vyotaro_y, 0.56));
			tq.y += max(0.0, 0.02 - abs(tq.x) * 0.33) * step(tq.y, 0.0);
			vec2 e = abs(tq) - vec2(0.064, 0.07);
			float sd2 = length(max(e, vec2(0.0))) + min(max(e.x, e.y), 0.0);
			c = mix(c, c * 0.55, (1.0 - smoothstep(0.0008, 0.002, abs(sd2))) * 0.7);
			c = mix(c, lanka_c, tikki(sd2 + 0.005, tq.x + tq.y) * 0.9);
			c = mix(c, c * 1.2 + vec3(0.02), (1.0 - smoothstep(0.0, 0.006, abs(sd2 + 0.012))) * 0.3 * step(sd2, 0.0));
		}
		// Repeämät etupinnalla: vasemmassa polvessa iso repeämä ja reidessä viilto, oikeassa kolme viiltoa.
		if (lahje) {
			vec2 q = vec2(kaari, rp.y);
			float rosa = (vn(rp * 240.0) - 0.5) * 0.5 + (vn(rp * 80.0) - 0.5) * 0.35;
			float f = 9.0;
			if (s > 0.0) {
				f = min(f, reika(q, vec2(0.0, jalka.y + 0.012), vec2(0.05, 0.027), rosa));
				f = min(f, reika(q, vec2(0.012, mix(jalka.y, haara_y, 0.6)), vec2(0.036, 0.009), rosa));
			} else {
				f = min(f, reika(q, vec2(-0.006, jalka.y + 0.032), vec2(0.04, 0.011), rosa));
				f = min(f, reika(q, vec2(0.004, jalka.y - 0.01), vec2(0.036, 0.009), rosa));
				f = min(f, reika(q, vec2(-0.01, mix(jalka.y, haara_y, 0.42)), vec2(0.03, 0.012), rosa));
			}
			if (f < 1.0) {
				// Reiän yli jääneet vaakasuorat kudelangat: reunoilla tiheässä, keskellä harvassa. Kaukaa pelkkä reikä.
				float kaukana = smoothstep(0.5, 1.4, fwidth(rp.y) * 1000.0);
				float lanka = vn(vec3(kaari * 28.0, rp.y * 1000.0, 3.7));
				float kynnys = mix(0.74, 0.46, smoothstep(0.2, 1.0, f));
				bool on_lanka = mix(step(kynnys, lanka), step(0.78, f), kaukana) > 0.5;
				if (!on_lanka) {
					discard;
				}
				c = vec3(0.8, 0.83, 0.88) * (0.72 + 0.4 * vn(rp * 520.0));
			} else {
				c = mix(c, vec3(0.78, 0.82, 0.88), (1.0 - smoothstep(1.0, 2.4, f)) * 0.6);  // repeämän haalistunut, nukkainen reuna
			}
		}
		karheus = 0.86;
	}
	if (!FRONT_FACING) {
		c = (laji == 0 ? color.rgb : color.rgb * 1.15) * 0.6;  // nurja puoli: ei painatusta, vaaleampi ja varjossa
	}
	ALBEDO = c;
	ROUGHNESS = karheus;
	SPECULAR = 0.3;
}
