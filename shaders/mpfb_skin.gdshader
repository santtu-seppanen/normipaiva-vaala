shader_type spatial;
// MPFB-iho (character.gd _mpfb_skin): ihotekstuuri kerrottuna sävyllä ja maltillinen karvoitus. Karvojen tiheys tulee
// ihon UV-avaruuteen paistetusta maskista (mpfb_rig.gd hair_mask: häpykarvat, ohut vana, harva rinta, sääret ja
// kyynärvarret); itse karvat piirretään lyhyinä viivoina UV-soluihin (3 × 3 naapuria), joten ne eivät suttaannu.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 0.62;
uniform sampler2D hair_mask : hint_default_black, filter_linear;
uniform vec3 hair_color : source_color = vec3(0.2, 0.14, 0.09);
uniform sampler2D tone_fix : hint_default_white, filter_linear;  // jalkaterien sävy nilkan mukaan (Mpfb.foot_tone)
uniform float hair_amt = 0.0;  // 0 = ei karvoja, 1 = maltillinen (naisilla maski antaa vain häpykarvat)
const float CELLS = 650.0;  // karvasoluja UV-yksikköä kohden (karva ~2 solua)

// Hyllyntä (character.gd _update_jiggle, V-307): siirto verkon avaruudessa, paino CUSTOM1 kuten character.gdshaderissa
// (r rinta, g vatsa, b pakara). MPFB:llä vain rinnat (character.gd _mpfb_jiggle_mesh); jalkaterillä ja häpyosalla ei ole
// CUSTOM1:tä, joten paino on 0.
uniform vec3 jiggle_rinta = vec3(0.0);
uniform vec3 jiggle_rinta_ero = vec3(0.0);  // rinnat erikseen: vasen +ero, oikea -ero (character.gd _update_jiggle)
uniform vec4 jiggle_rinta_taso = vec4(1.0, 0.0, 0.0, 0.0);  // taso rintojen välissä / sulautusleveys (_set_jiggle_taso)
uniform vec3 jiggle_vatsa = vec3(0.0);
uniform vec3 jiggle_pakara = vec3(0.0);
// Vaatteen alle jäävä iho sisään (m, scripts/mekko.gd): CUSTOM2.r = paino, 0 = ei vaatetta. Iho ei tule kankaan läpi.
uniform float peitto = 0.0;
// Paidan alla iho vedetään olkapäästä sisään (m, character.gd PAITA_PEITTO): paita on ihon kopio 17 mm irti, ja käden noustessa
// se painuu olkanivelen taitteessa ihon sisään. Paino UV-maskista (tools/paita_peitto.py), koska pistekanavia on vain osalla vartaloista.
uniform sampler2D paita_maski : hint_default_black, filter_linear, repeat_disable;
uniform float peitto_olka = 0.0;
// Kinnas (toppatakki.gd kintaat): käden iho kintaan väriseksi UV-maskista (tools/paita_peitto.py), a = 1 päällä.
uniform sampler2D kinnas_maski : hint_default_black, filter_linear, repeat_disable;
uniform vec4 kinnas : source_color = vec4(0.0);
uniform bool peitto_debug = false;  // testi (hahmotarkistus.gd): vaatteen alle kuuluva iho hohtaa magentana, vuoto näkyy kuvasta
varying float peitto_w;
// Pisamat (look.pisamat, character.gd _mpfb_skin): CUSTOM2.b = alueen paino (nenänvarsi, posket, otsa, hartiat;
// character.gd _mpfb_pisama_w), CUSTOM2.a = 1 vartalolla (UV-tiheys noin puolet kasvojen tiheydestä: solut tiheämmin).
uniform float pisamat = 0.0;
// Meikki (scripts/meikki.gd): maski rungon UV-avaruudessa, r huulet, g luomiväri, b kynnet, a kulmakynä; värin alfa = voimakkuus.
uniform sampler2D meikki_mask : hint_default_black, filter_linear;
uniform vec4 meikki_huulet : source_color = vec4(0.0);
uniform vec4 meikki_luomi : source_color = vec4(0.0);
uniform vec4 meikki_kynnet : source_color = vec4(0.0);
uniform vec4 meikki_kulmat : source_color = vec4(0.0);
varying vec2 pisama_w;
uniform bool jiggle_debug = false;  // painot väreinä: magenta rinta, syaani vatsa, vihreä pakara
varying vec3 jig_w;
// Suun sisäpinta (ilmeet.gd): CUSTOM3.r = 1 suuontelon pisteissä. Kanavasta saa käyttää vain r:ää: OpenGL-piirrolla
// (selainversio) puuttuvan kanavan alfa on 1, Vulkanilla 0 (V-601, testi iho_opengl). Ihotekstuurin punainen sisäpinta tummennetaan, koska
// suun sisään ei tule varjoa (ilman tätä avoin suu loistaa punaisena).
varying float suu_sisa;
const float SUU_TAKSE = 0.012;  // 0,006 ei riittänyt vanhalle miehelle: naurussa nenä-suupoimussa näkyi tumma läikkä

void vertex() {
	jig_w = CUSTOM1.rgb;
	suu_sisa = CUSTOM3.r;
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;
	VERTEX -= NORMAL * (peitto * CUSTOM2.r);
	if (peitto_olka > 0.0) {
		VERTEX -= NORMAL * (peitto_olka * textureLod(paita_maski, UV, 0.0).r);
	}
	peitto_w = CUSTOM2.g;  // tiukka alue: ei saa näkyä mistään suunnasta
	pisama_w = CUSTOM2.ba;
	// Suun sisäpinta SUU_TAKSE metriä taaemmas katselusuunnassa: paikka ruudulla ei muutu, mutta ohuen posken tai huulen läpi
	// työntyvä sisäpinta jää ihon taakse (muuten leveässä hymyssä ja nauravassa puheessa suupielen vieressä näkyi tummia viiruja).
	if (suu_sisa > 0.001) {
		mat3 mv = mat3(MODELVIEW_MATRIX);
		vec3 katse = normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += transpose(mv) * katse * (SUU_TAKSE * suu_sisa / dot(mv[0], mv[0]));
	}
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return smoothstep(w, w * 0.35, length(pa - ba * t));
}

// Pisamat: solussa pyöreä täplä todennäköisyydellä d, koko ja paikka solun satunnaisluvuista.
float freckles(vec2 uv, float d, float cells) {
	vec2 f = uv * cells;
	vec2 g = floor(f);
	float amt = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 id = g + vec2(float(i), float(j));
			vec2 h = hash2(id + 41.7);
			if (h.x > d) {
				continue;
			}
			vec2 h2 = hash2(id + 5.1);
			float r = mix(0.15, 0.36, h.y * h.y);
			amt = max(amt, smoothstep(r, r * 0.4, length(f - (id + 0.15 + h2 * 0.7))) * mix(0.5, 1.0, h2.x));
		}
	}
	return amt;
}

// Ohut karva: tyvi paksuin, kärki suippo; pikseliä ohuempi viiva piirretään pikselin levyisenä ja vastaavasti haaleampana.
float hieno(vec2 p, vec2 a, vec2 b, float w, float pehm) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	float lev = w * (1.0 - 0.75 * t);
	float e = max(lev, pehm * 0.5);
	return (1.0 - smoothstep(e * 0.5, e * 1.5, length(p - a - ab * t))) * min(1.0, lev / e * 2.6);
}

// Karvaviivat: solussa karva todennäköisyydellä d; tiheissä (häpy) kiharampi suunta, harvoissa alaspäin kallistuva.
// w = karvan puolileveys soluina, pehm = reunan pehmennys (pikselin koko soluina).
float strands(vec2 uv, float d, float curl, float w, float pehm) {
	float cell = 1.0 / CELLS;
	vec2 g = floor(uv / cell);
	vec2 f = uv / cell;
	float amt = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 id = g + vec2(float(i), float(j));
			vec2 h = hash2(id);
			if (h.x > d) {
				continue;
			}
			vec2 h2 = hash2(id + 17.3);
			vec2 a = id + h2;
			float ang = mix(-1.9 + (h.y - 0.5) * 0.9, h.y * 6.283, curl);
			float len = mix(1.3, 2.4, h2.y);
			vec2 b = a + vec2(cos(ang), sin(ang)) * len;
			amt = max(amt, (pehm > 0.0 ? hieno(f, a, b, w, pehm) : seg(f, a, b, w)) * mix(0.6, 1.0, h2.x));
		}
	}
	return amt;
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb * tint.rgb * texture(tone_fix, UV).rgb;
	if (pisamat > 0.0 && pisama_w.x > 0.02) {
		float cells = mix(190.0, 380.0, step(0.5, pisama_w.y));
		float d = pisama_w.x * pisamat;
		float fr = max(freckles(UV, d * 0.6, cells), freckles(UV + 0.37, d * 0.45, cells * 1.7) * 0.75);
		// Kaukaa täplä on alle pikselin: keskimääräinen sävy (ei pistekohinaa).
		fr = mix(fr, d * 0.1, smoothstep(0.7, 1.6, length(fwidth(UV)) * cells));
		base = mix(base, base * vec3(0.74, 0.5, 0.36), fr * 0.8);
	}
	float kiilto = 0.0;  // huulipuna ja kynsilakka kiiltävät
	if (meikki_huulet.a + meikki_luomi.a + meikki_kynnet.a + meikki_kulmat.a > 0.0) {
		vec4 mk = texture(meikki_mask, UV);
		// Huulipuna sävyttää: huulen oma vaaleusvaihtelu (uurteet, valo) säilyy värin alla.
		float valo = clamp(dot(base, vec3(0.3, 0.5, 0.2)) * 1.6, 0.45, 1.15);
		base = mix(base, meikki_huulet.rgb * valo, mk.r * meikki_huulet.a);
		base = mix(base, meikki_luomi.rgb, mk.g * meikki_luomi.a);
		base = mix(base, meikki_kynnet.rgb, mk.b * meikki_kynnet.a);
		base = mix(base, meikki_kulmat.rgb, mk.a * meikki_kulmat.a);
		kiilto = max(mk.r * meikki_huulet.a * 0.7, mk.b * meikki_kynnet.a);
	}
	ALBEDO = base;
	ROUGHNESS = mix(rough, 0.22, kiilto);
	vec4 m = texture(hair_mask, UV);
	// Naisen häpy (maskin b ja a, mpfb_rig.gd): muoto tulee verkosta (luo_hahmot.py make_vulva: ulkohäpyhuulet ja uurre);
	// tässä vain uurteen pohjan varjo, jota pehmeä kokonaisvalo ei anna. b = 0,5 + x / 5,2 cm, a = verho.
	if (m.a > 0.02) {
		float ax = abs(m.b - 0.5) * 0.052;
		float half_w = 0.0012 * smoothstep(0.15, 0.6, m.a);
		float fw = max(fwidth(ax), 0.0002);
		float cleft = (1.0 - smoothstep(half_w - fw, half_w + fw, ax)) * step(0.1, m.a);
		base = mix(base, base * vec3(0.55, 0.42, 0.42), cleft * 0.7);
		ALBEDO = base;
	}
	if (hair_amt > 0.0) {
		float d = m.r * hair_amt;
		if (d > 0.01) {
			float curl = m.g;
			float px = length(fwidth(UV)) * CELLS;  // pikseli soluina
			float s = 0.0;
			if (curl > 0.5) {
				s = strands(UV, d, curl, 0.2, 0.0);
			} else {
				// Harvat ihokarvat (käsivarret, sääret, rinta): solu on 3–5 mm, joten leveä viiva näyttäisi tikulta. Kolme
				// limittäistä kerrosta ohuita karvoja (tyvi noin 0,4 mm); alle pikselin levyinen karva haalenee eikä katkeile.
				float w = 0.06;
				s = strands(UV, d, curl, w, px);
				s = max(s, strands(UV * 1.13 + vec2(0.371, 0.113), d, curl, w, px * 1.13));
				s = max(s, strands(UV * 0.91 + vec2(0.137, 0.719), d, curl, w, px * 0.91));
			}
			// Kaukaa karvasolu on alle pikselin: viivojen sijaan keskimääräinen sävy (ei pistekohinaa).
			float far = smoothstep(0.7, 1.6, px);
			s = mix(s, d * 0.22, far);
			// Tiheällä alueella ihon pohjasävy tummuu hieman (karvat peittävät ihoa myös piirrettyjen viivojen välissä).
			vec3 under = mix(base, hair_color, 0.28 * d * curl);
			ALBEDO = mix(under, hair_color, s * 0.85);
			ROUGHNESS = mix(rough, 0.8, s);
		}
	}
	if (suu_sisa > 0.001) {
		float ss = smoothstep(0.0, 0.6, suu_sisa);
		ALBEDO = mix(ALBEDO, vec3(0.085, 0.022, 0.022), ss);
		ROUGHNESS = mix(ROUGHNESS, 0.75, ss);
		SPECULAR = mix(0.5, 0.1, ss);
	}
	if (kinnas.a > 0.0) {
		float k = texture(kinnas_maski, UV).r * kinnas.a;
		ALBEDO = mix(ALBEDO, kinnas.rgb * 0.75, k);
		ROUGHNESS = mix(ROUGHNESS, 0.95, k);
		SPECULAR = mix(SPECULAR, 0.2, k);
	}
	if (jiggle_debug) {
		ALBEDO = mix(vec3(0.5), vec3(1.0, 0.0, 1.0), jig_w.r) * (1.0 - jig_w.g) + vec3(0.0, 1.0, 1.0) * jig_w.g;
		ALBEDO = mix(ALBEDO, vec3(0.0, 1.0, 0.0), jig_w.b);
	}
	if (peitto_debug && peitto_w > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = vec3(4.0, 0.0, 4.0);
	}
}
