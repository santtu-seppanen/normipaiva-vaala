shader_type spatial;
render_mode cull_disabled;  // kankaan nurja puoli näkyy lahkeen suusta ja kädenteistä (muuten aukosta näkyisi läpi)
#include "res://shaders/kangas.gdshaderinc"
// Asut (scripts/asu.gd): laji 0 = hihaton lyhyeksi leikattu bändipaita, laji 1 = kivipestyt farkut (revityt pitkät tai
// leikatut minishortsit), laji 2 = resorineule (tuubitoppi), laji 3 = kangashousut (suorat tai työhousut, perusvaate.gd).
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
uniform float yla_y = 10.0;  // housut leikattu tältä korkeudelta (vyön yläreunan takaa)
uniform float lahje_y = -10.0;  // lahkeen suu (saappaan varren päällä): päärme ja tikkaus; -10 = ei päärmettä
uniform float katko_y = -10.0;  // farkkushortsit: lahkeet leikattu tältä korkeudelta (sisäsauma), ulkosivulla ylempää
uniform float revitty = 1.0;  // repeämät polvissa ja reisissä
uniform float siisti = 0.0;  // shortsit: suora päärmätty lahje käänteellä (ei rispaantunut leikkaus)
uniform float pesu = 1.0;  // kivipesun ja kulumien voimakkuus (värjätty puuvilla: pieni)
uniform vec3 tikkaus : source_color = vec3(0.72, 0.5, 0.2);  // tikkauslangan väri (farkuissa okra)
// Perusvaatteiden housut (perusvaate.gd): lahkeen suun etäisyys UV2.x:ssä, laskokset, vyö ja kangashousujen malli.
uniform float suu_uv = 0.0;  // 1 = etäisyys lahkeen suusta on UV2.x (m), muuten rp.y - lahje_y
uniform float poimut = 0.0;  // laskosten voimakkuus
uniform vec4 vyo : source_color = vec4(0.0);  // vyön väri (a > 0,5 = vyö ja solki)
uniform vec3 keskilinja = vec3(0.0);  // lahkeen keskikohdan z haaran alla, polvessa ja pohkeessa (20 cm polven alla)
uniform float prassi = 0.0;  // suorien housujen prässi
uniform float tyo = 0.0;  // 1 = työhousut (reisitasku, tuplatikkaus), 2 = myös polvivahvikkeet, riipputaskut ja heijastin
// Neule.
uniform vec2 reunat = vec2(2.0, 0.0);  // vaatteen ylä- ja alareunan y (resorit)
uniform vec4 raita_vari : source_color = vec4(0.0);  // vaakaraitojen väri (a > 0,5 = raidallinen neule, merimiesraita)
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
	float suusta = suu_uv > 0.5 ? UV2.x : (lahje_y > -5.0 ? rp.y - lahje_y : 1.0);
	float korko = 0.0;  // kankaan korkeus (m): laskokset, prässi ja vyö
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
	} else if (laji == 1) {
		if (rp.y > yla_y) {
			discard;
		}
		float s = sign(rp.x);
		vec2 d = vec2(abs(rp.x) - jalka.x, rp.z - jalka.z);
		float kulma = atan(d.x, d.y);  // 0 = eteen, +90° = ulkosivu, 180° = taakse
		float kaari = kulma * 0.075;  // m reiden ympäri (säde n. 7,5 cm)
		bool lahje = rp.y < haara_y;
		// Farkkushortsit: leikkaus viistosti (ulkosivulla ylempänä), reunasta roikkuu irtonaisia loimilankoja ja edessä
		// taskupussin kulma pilkistää lahkeen alta.
		float katko = katko_y + mix(0.034, 0.028, siisti) * smoothstep(-0.3, 1.0, sin(kulma))
			+ (vn(vec3(kaari * 60.0, 2.0, s * 3.0)) - 0.5) * 0.008 * (1.0 - siisti);
		float hapsu = 0.0;
		float tasku = 0.0;
		if (katko_y > -5.0 && rp.y < katko && siisti > 0.5) {
			discard;
		}
		if (katko_y > -5.0 && rp.y < katko) {
			float syv = katko - rp.y;
			float kaukana_h = smoothstep(0.5, 1.4, fwidth(kaari) * 1500.0);
			float lanka_h = step(0.56, vn(vec3(kaari * 1500.0, 1.0, s * 5.0)));
			float pit = 0.006 + 0.02 * vn(vec3(kaari * 420.0, 7.0, s * 2.0));
			hapsu = mix(lanka_h * step(syv, pit), step(syv, 0.004 + 0.006 * vn(vec3(kaari * 90.0, 3.0, s))), kaukana_h);
			vec2 tp = vec2(abs(d.x - 0.012) - 0.016, syv - 0.009);
			tasku = step(0.0, d.y) * step(0.0, s) * step(length(max(tp, vec2(0.0))) + min(max(tp.x, tp.y), 0.0), 0.004);  // vain vasen lahje
			if (hapsu < 0.5 && tasku < 0.5) {
				discard;
			}
		}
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
		c = color.rgb * mix(1.0, 0.74 + 0.34 * laikku + 0.14 * juova, mix(0.35, 1.0, pesu));
		c = mix(c, color.rgb * 1.75 + vec3(0.06, 0.07, 0.08), kulunut * (0.3 + 0.35 * laikku) * pesu);
		// Saumat: ulkosivun ja sisäsivun sauma (tumma uurre, vaaleaksi hankautuneet reunat, ulkosaumassa tikkaus).
		vec3 lanka_c = tikkaus;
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
		if (lahje_y > -5.0 || suu_uv > 0.5) {
			float pa = suusta;
			c = mix(c, c * 0.55, (1.0 - smoothstep(0.0008, 0.002, abs(pa - 0.016))) * 0.7);
			c = mix(c, lanka_c, tikki(pa - 0.012, kaari) * 0.9);
			c = mix(c, c * 1.4 + vec3(0.04), (1.0 - smoothstep(0.0, 0.005, pa)) * 0.6);
		}
		// Leikattu lahje: reuna haalistunut ja nukkainen.
		if (katko_y > -5.0 && siisti < 0.5) {
			c = mix(c, vec3(0.8, 0.84, 0.9), (1.0 - smoothstep(0.0, 0.014, rp.y - katko)) * 0.55);
		}
		// Siisti lahje: 2 cm käänne (hieman vaaleampi nurja puoli), yläreunassa varjo ja alareunassa tikkaus.
		if (katko_y > -5.0 && siisti > 0.5) {
			float ka = rp.y - katko;
			c = mix(c, c * 1.22 + vec3(0.02), 1.0 - smoothstep(0.02, 0.021, ka));
			c = mix(c, c * 0.5, (1.0 - smoothstep(0.0008, 0.0022, abs(ka - 0.0215))) * 0.8);
			c = mix(c, lanka_c, tikki(ka - 0.004, kaari) * 0.8);
		}
		// Vyölenkit ja napin paikka vyötärökaitaleessa.
		{
			float vk0 = vyotaro_y - 0.038;
			float lenkki = min(abs(abs(rp.x) - jalka.x * 0.55), abs(abs(rp.x) - jalka.x * 1.75));
			if (rp.y > vk0 - 0.006 && lenkki < 0.006) {
				c = mix(c * 1.12, c * 0.5, smoothstep(0.0042, 0.006, lenkki));
			}
			float nappi = length(vec2(rp.x - 0.012, rp.y - (vk0 + 0.019)));
			if (rp.z > jalka.z && nappi < 0.0085) {
				c = mix(vec3(0.72, 0.6, 0.36), vec3(0.35, 0.28, 0.16), smoothstep(0.005, 0.0085, nappi));
				karheus = 0.35;
			}
		}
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
		if (lahje && revitty > 0.5) {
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
		karheus = karheus > 0.5 ? 0.86 : karheus;  // nappi (0.35) pysyy kiiltävänä
		if (poimut > 0.0) {
			korko = kg_housupoimut(rp, suusta, jalka.y, haara_y, taka) * poimut;
		}
		if (hapsu > 0.5) {  // irtonaiset valkoiset loimilangat
			c = mix(color.rgb * 1.5, vec3(0.82, 0.85, 0.9), 0.6) * (0.75 + 0.35 * vn(rp * 700.0));
			karheus = 0.9;
		}
		if (tasku > 0.5 && hapsu < 0.5) {  // taskupussin valkoinen puuvilla
			c = vec3(0.86, 0.85, 0.8) * (0.9 + 0.1 * vn(rp * 300.0));
			karheus = 0.9;
		}
	} else if (laji == 3) {
		// Kangashousut: suorat housut (prässi, viistotaskut, takana rakotaskut) tai työhousut (tuplatikkaukset, reisitasku).
		float s = sign(rp.x);
		float kz = rp.y > jalka.y ? mix(keskilinja.y, keskilinja.x, clamp((rp.y - jalka.y) / (haara_y - 0.06 - jalka.y), 0.0, 1.0))
			: mix(keskilinja.y, keskilinja.z, clamp((jalka.y - rp.y) / 0.2, 0.0, 1.0));
		vec2 d = vec2(abs(rp.x) - jalka.x, rp.z - kz);
		float kulma = atan(d.x, d.y);
		float kaari = kulma * 0.075;
		float taka = smoothstep(0.25, 0.95, -cos(kulma));
		bool lahje = rp.y < haara_y;
		float vk = vyotaro_y - 0.038;
		c *= 0.93 + 0.1 * kg_vn(rp * 55.0) + 0.04 * (kg_vn(vec3(rp.x * 700.0, rp.y * 60.0, rp.z * 700.0)) - 0.5) * (1.0 - smoothstep(0.4, 1.2, fwidth(rp.x) * 700.0));
		vec3 lanka = mix(c * 0.6, c * 1.5 + vec3(0.03), step(0.5, tyo));
		// Ulko- ja sisäsauma.
		if (lahje || d.x > 0.0) {
			float sd = d.y;
			c = mix(c, c * 0.5, kg_viiva(sd, 0.0009) * 0.8);
			if (tyo > 0.5 && d.x > 0.0) {
				c = mix(c, lanka, max(kg_tikki(sd - 0.004, rp.y), kg_tikki(sd - 0.011, rp.y)) * 0.8);
			}
		}
		// Prässi edessä ja takana.
		float pe = min(abs(kaari), abs(abs(kulma) - 3.14159) * 0.075);
		float pr = prassi * smoothstep(0.0, 0.05, suusta + 0.05) * smoothstep(haara_y + 0.08, haara_y - 0.05, rp.y);
		korko += 0.0045 * (1.0 - smoothstep(0.0, 0.014, pe)) * pr;
		c = mix(c, c * 1.12, (1.0 - smoothstep(0.0, 0.003, pe)) * pr * 0.6);
		// Lahkeen päärme.
		c = mix(c, tyo > 0.5 ? lanka : c * 0.8, kg_tikki(suusta - 0.026, kaari) * (tyo > 0.5 ? 0.8 : 0.35));
		c = mix(c, c * 0.8, (1.0 - smoothstep(0.0, 0.004, suusta)) * 0.5);
		// Vyötärökaitale, sepalus ja vyölenkit.
		c = mix(c, c * 0.55, kg_viiva(rp.y - vk, 0.0008) * 0.8);
		if (rp.z > jalka.z && rp.y > haara_y + 0.02 && rp.y < vk) {
			c = mix(c, c * 0.5, kg_viiva(rp.x, 0.0010) * 0.8);
			c = mix(c, lanka, kg_tikki(rp.x - 0.026, rp.y) * step(haara_y + 0.07, rp.y) * 0.6);
			// Viistotasku vyötäröltä sivusaumaan.
			vec2 a = vec2(jalka.x - 0.012, vk);
			vec2 b = vec2(jalka.x + 0.06, vk - 0.155);
			vec2 q = vec2(abs(rp.x), rp.y) - a;
			vec2 ab = b - a;
			float t = clamp(dot(q, ab) / dot(ab, ab), 0.0, 1.0);
			float td = length(q - ab * t);
			c = mix(c, c * 0.42, kg_viiva(td, 0.0011));
			c = mix(c, lanka, kg_tikki(td - 0.006, t * 0.17) * 0.6);
		}
		if (rp.z < jalka.z && rp.y > haara_y) {
			vec2 tq = vec2(abs(rp.x) - jalka.x * 0.95, rp.y - mix(haara_y, vyotaro_y, 0.66));
			if (tyo > 0.5) {
				float sd2 = kg_laatikko(tq + vec2(0.0, 0.055), vec2(0.062, 0.068));
				c = mix(c, c * 0.5, kg_viiva(sd2, 0.0009) * 0.8);
				c = mix(c, lanka, kg_tikki(sd2 + 0.004, tq.x + tq.y) * 0.8);
			} else {
				float sd2 = kg_laatikko(tq, vec2(0.058, 0.0035));
				c = mix(c, c * 0.45, kg_viiva(sd2, 0.0009) * 0.9);
				c = mix(c, c * 0.55, kg_viiva(length(tq + vec2(0.0, 0.013)) - 0.003, 0.002) * 0.8);
			}
		}
		if (tyo > 0.5 && tyo < 2.5 && lahje && d.x > 0.0) {
			// Reisitasku ulkosivulla (oikeassa lahkeessa mittatasku), läppä ja tikkaus.
			vec2 tq = vec2((kulma - 1.5708) * 0.085, rp.y - mix(jalka.y, haara_y, 0.5));
			float sd3 = kg_laatikko(tq, s > 0.0 ? vec2(0.062, 0.078) : vec2(0.03, 0.075));
			c = mix(c, c * 0.5, kg_viiva(sd3, 0.0010) * 0.85);
			c = mix(c, lanka, kg_tikki(sd3 + 0.004, tq.x + tq.y) * 0.8);
			c = mix(c, c * 0.5, kg_viiva(tq.y - 0.045, 0.0010) * step(sd3, 0.0) * step(0.0, s));
			korko += 0.002 * (1.0 - smoothstep(-0.003, 0.0, sd3));
		}
		if (tyo > 2.5) {
			// Erähousut: tummemmat vahvikkeet polvissa, sisäreisissä ja istuimessa, isot läpälliset reisitaskut ja kulunut kangas.
			vec3 vahva = color.rgb * vec3(0.50, 0.47, 0.44) * (0.86 + 0.26 * kg_vn(rp * 48.0));
			float pv = max(kg_laatikko(vec2(kaari, rp.y - jalka.y + 0.015), vec2(0.070, 0.125)), -cos(kulma) * 0.2);
			float ist = max(rp.y - (haara_y + 0.115 - 0.5 * abs(abs(rp.x) - jalka.x) * abs(abs(rp.x) - jalka.x) / 0.05), haara_y - 0.13 - rp.y);
			ist = max(ist, (rp.z - kz + 0.022) * 0.8);
			float sis = max(max(rp.y - haara_y - 0.01, haara_y - 0.21 - rp.y), max(abs(d.y) - 0.045, d.x));
			float va = min(pv, min(ist, sis));
			float paalla = 1.0 - smoothstep(-0.0005, 0.0005, va);
			c = mix(c, vahva, paalla);
			c = mix(c, c * 0.45, kg_viiva(va, 0.0010) * 0.85);
			c = mix(c, color.rgb * 1.9, max(kg_tikki(va + 0.004, kaari + rp.y), kg_tikki(va + 0.0095, kaari + rp.y)) * step(va, 0.0) * 0.7);
			korko += 0.0020 * (1.0 - smoothstep(-0.0020, 0.0003, va));
			if (lahje && d.x > 0.0) {
				vec2 tq = vec2((kulma - 1.5708) * 0.088, rp.y - mix(jalka.y, haara_y, 0.50));
				float sd3 = kg_laatikko(tq, vec2(0.068, 0.082));
				c = mix(c, color.rgb * (0.90 + 0.18 * kg_vn(rp * 48.0)), 1.0 - smoothstep(-0.0005, 0.0005, sd3));
				c = mix(c, c * 0.42, kg_viiva(sd3, 0.0011) * 0.9);
				c = mix(c, lanka, kg_tikki(sd3 + 0.004, tq.x + tq.y) * step(sd3, 0.0) * 0.8);
				c = mix(c, c * 0.5, kg_viiva(abs(tq.x) - 0.012, 0.0009) * step(sd3, -0.002) * step(tq.y, 0.03) * 0.8);
				korko += 0.0036 * (1.0 - smoothstep(-0.0030, 0.0004, sd3));
				float la = kg_laatikko(tq - vec2(0.0, 0.066), vec2(0.072, 0.024));
				c = mix(c, c * 0.5, (1.0 - smoothstep(0.0, 0.007, la)) * step(0.0, la) * step(tq.y, 0.05) * 0.6);
				c = mix(c, color.rgb * (0.98 + 0.16 * kg_vn(rp * 52.0)), 1.0 - smoothstep(-0.0005, 0.0005, la));
				c = mix(c, c * 0.45, kg_viiva(la, 0.0009) * 0.8);
				c = mix(c, lanka, max(kg_tikki(la + 0.004, tq.x + tq.y), kg_tikki(la + 0.0095, tq.x + tq.y)) * step(la, 0.0) * 0.8);
				korko += 0.0030 * (1.0 - smoothstep(-0.0024, 0.0004, la));
				float nd = length(vec2(abs(tq.x) - 0.046, tq.y - 0.056));
				c = mix(c, vec3(0.055, 0.045, 0.035) * (1.0 + 2.2 * kg_viiva(nd - 0.0052, 0.0007)), 1.0 - smoothstep(0.0070, 0.0076, nd));
				korko += 0.0018 * (1.0 - smoothstep(0.0060, 0.0076, nd));
			}
			// Kuluma etureisissä ja saumojen reunoissa.
			c *= 1.0 + 0.16 * smoothstep(0.5, 0.9, cos(kulma)) * smoothstep(0.45, 0.75, kg_vn(rp * vec3(26.0, 9.0, 26.0)));
			karheus = 0.93;
		} else if (tyo > 1.5) {
			// Polvivahvikkeet, tummat riipputaskut ja heijastinnauha säären ympäri.
			float pv = kg_laatikko(vec2(kaari, rp.y - jalka.y + 0.01), vec2(0.066, 0.12));
			c = mix(c, vec3(0.055, 0.055, 0.06), step(pv, 0.0) * step(0.0, cos(kulma)));
			c = mix(c, vec3(0.3), kg_tikki(pv + 0.005, kaari + rp.y) * step(0.0, cos(kulma)) * 0.8);
			float rt = kg_laatikko(vec2(abs(rp.x) - jalka.x - 0.028, rp.y - haara_y - 0.02), vec2(0.052, 0.085));
			c = mix(c, vec3(0.06, 0.06, 0.065), step(rt, 0.0) * step(0.0, d.y));
			c = mix(c, vec3(0.32), kg_tikki(rt + 0.005, rp.x + rp.y) * step(0.0, d.y) * 0.8);
			float hn = suu_uv > 0.5 ? abs(rp.y - lahje_y - 0.21) : 1.0;
			c = mix(c, vec3(0.8, 0.82, 0.8), 1.0 - smoothstep(0.024, 0.0245, hn));
			karheus = hn < 0.024 ? 0.3 : karheus;
		}
		korko += kg_housupoimut(rp, suusta, jalka.y, haara_y, taka) * poimut * mix(1.0, 0.75, prassi);
	} else {
		// Resorineule: pystyraidat vartalon ympäri (rintojen kohdalla resori venyy leveämmäksi), ylä- ja alareunassa
		// tiheämpi resorikaista. Pinta on mattaa puuvillaneuletta, ei kiiltävää.
		float kul = atan(rp.x, rp.z - etu_z + 0.02);
		float raita = sin(kul * 150.0);
		float kaukana_n = smoothstep(0.5, 1.6, fwidth(kul) * 150.0);
		float harja = mix(smoothstep(-0.5, 0.5, raita), 0.5, kaukana_n);
		c = color.rgb * (0.7 + 0.42 * harja) * (0.92 + 0.16 * vn(rp * 240.0));
		float kaista = max(1.0 - smoothstep(0.012, 0.014, reunat.x - rp.y), 1.0 - smoothstep(0.012, 0.014, rp.y - reunat.y));
		float tihea = mix(smoothstep(-0.5, 0.5, sin(kul * 300.0)), 0.5, smoothstep(0.5, 1.6, fwidth(kul) * 300.0));
		if (raita_vari.a > 0.5) {  // merimiesraita: 9 mm raita 24 mm välein, neulottu (reuna seuraa silmukoita)
			float ry = (reunat.x - 0.02 - rp.y) / 0.024;
			float rv = abs(fract(ry) - 0.5);
			float rw = max(fwidth(ry), 0.0005);
			float on = (1.0 - smoothstep(0.19 - rw, 0.19 + rw, rv)) * step(0.0, ry);
			c = mix(c, raita_vari.rgb * (0.75 + 0.4 * harja) * (0.92 + 0.16 * vn(rp * 240.0)), on);
		}
		c = mix(c, color.rgb * (0.62 + 0.36 * tihea), kaista);
		c = mix(c, c * 0.6, (1.0 - smoothstep(0.0006, 0.0018, abs(reunat.x - rp.y - 0.014))) * 0.6);
		karheus = 0.88;
	}
	if (vyo.a > 0.5 && (laji == 1 || laji == 3) && rp.y > vyotaro_y - 0.039) {
		// Vyö: nahka lenkkien alla, reunatikkaus ja neliösolki edessä.
		float vy = rp.y - vyotaro_y + 0.0195;
		float lenkki = min(abs(abs(rp.x) - jalka.x * 0.62), abs(abs(rp.x) - jalka.x * 1.5));
		if (abs(vy) < 0.0165 && lenkki > 0.0055) {
			c = vyo.rgb * (0.85 + 0.25 * kg_vn(rp * 160.0));
			c = mix(c, c * 1.7 + vec3(0.02), kg_tikki(abs(vy) - 0.0135, rp.x + rp.z) * 0.6);
			karheus = 0.45;
			korko += 0.0025;
			float so = kg_laatikko(vec2(rp.x, vy), vec2(0.023, 0.0165));
			if (rp.z > jalka.z && so < 0.0) {
				float runko = step(-0.0052, so) + step(abs(vy), 0.0016) * step(-0.004, rp.x);
				c = mix(c, vec3(0.78, 0.74, 0.62), min(runko, 1.0));
				karheus = mix(karheus, 0.22, min(runko, 1.0));
				METALLIC = 0.7 * min(runko, 1.0);
			}
		}
	}
	if (korko != 0.0) {
		NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	}
	if (!FRONT_FACING) {
		c = (laji == 1 ? color.rgb * 1.15 : color.rgb) * 0.6;  // nurja puoli: ei painatusta, vaaleampi ja varjossa
	}
	ALBEDO = c;
	ROUGHNESS = karheus;
	SPECULAR = 0.3;
}
