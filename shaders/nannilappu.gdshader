shader_type spatial;
// Nännilappu ja tupsun helmi (scripts/tupsut.gd): kultaiset paljetit kuusikulmaisessa ruudukossa lapun
// levykoordinaateissa (UV: -1..1, lapun säde = 1). Jokainen paljetti on hieman kallistunut ja kupera (normaalikartta),
// sävy ja kiilto vaihtelevat paljetista toiseen, välissä tummempi kangas, reunalla punottu nauha. Harvat paljetit
// välähtävät valossa (EMISSION). helmi = sileä kiiltävä nuppi.
// Hyllyntä kuten rungolla (character.gd _update_jiggle, jig_mats): sama siirto ja paino CUSTOM1:ssä.
uniform vec4 vari : source_color = vec4(1.0, 0.78, 0.32, 1.0);
uniform bool helmi = false;
uniform float paljetti = 0.06;  // paljetin säde levykoordinaateissa (lappu 35 mm -> n. 2,1 mm)
uniform float valke = 1.0;  // välähdysten voimakkuus
uniform vec3 jiggle_rinta = vec3(0.0);
uniform vec3 jiggle_rinta_ero = vec3(0.0);  // rinnat erikseen: vasen +ero, oikea -ero (character.gd _update_jiggle)
uniform vec4 jiggle_rinta_taso = vec4(1.0, 0.0, 0.0, 0.0);  // taso rintojen välissä / sulautusleveys (_set_jiggle_taso)
uniform vec3 jiggle_vatsa = vec3(0.0);
uniform vec3 jiggle_pakara = vec3(0.0);
varying vec2 disc;

void vertex() {
	VERTEX += (jiggle_rinta + jiggle_rinta_ero * clamp(dot(VERTEX, jiggle_rinta_taso.xyz) + jiggle_rinta_taso.w, -1.0, 1.0)) * CUSTOM1.r + jiggle_vatsa * CUSTOM1.g + jiggle_pakara * CUSTOM1.b;
	disc = UV;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Kuusikulmainen ruudukko: xy = paikka solun keskeltä, zw = solun tunniste.
vec4 hex_cell(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	return dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 0.5);
}

void fragment() {
	if (helmi) {
		ALBEDO = vari.rgb * 1.1;
		METALLIC = 0.75;
		ROUGHNESS = 0.15;
		SPECULAR = 0.8;
	} else {
		float r = length(disc);
		vec4 hx = hex_cell(disc / (paljetti * 2.0));
		vec2 h = hash2(hx.zw);
		vec2 h2 = hash2(hx.zw + 7.31);
		float d = length(hx.xy);  // 0 = paljetin keskus, 0,5 = viereisen paljetin reuna
		float aa = fwidth(d) * 1.5;
		float seq = 1.0 - smoothstep(0.53 - aa, 0.53 + aa, d);  // paljetit limittäin, välissä pienet kolot
		// Kallistus +-25 astetta ja kupera pinta (reunat kääntyvät ulos), pieni reikä keskellä.
		vec2 tilt = (h - 0.5) * 0.93 + hx.xy * 0.7;
		float hole = 1.0 - smoothstep(0.045, 0.07, d);
		vec3 nm = normalize(vec3(tilt * seq, 1.0));
		vec3 col = vari.rgb * (0.9 + 0.25 * h2.x);
		col = mix(col * 0.3, col, seq * (1.0 - hole * 0.7));
		float rough = mix(0.7, mix(0.18, 0.42, h2.y), seq);
		// Punottu reunanauha.
		float edge = smoothstep(0.9, 0.93, r);
		float ang = atan(disc.y, disc.x);
		float braid = 0.5 + 0.5 * sin(ang * 70.0 + (r - 0.92) * 90.0);
		vec3 edge_col = vari.rgb * mix(0.55, 1.1, braid);
		col = mix(col, edge_col, edge);
		nm = normalize(mix(nm, vec3(0.3 * (braid - 0.5) * cos(ang), 0.3 * (braid - 0.5) * sin(ang), 1.0), edge));
		rough = mix(rough, 0.35, edge);
		ALBEDO = col;
		METALLIC = mix(0.3, 0.8, seq);
		ROUGHNESS = rough;
		SPECULAR = 0.9;
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
		// Harvat paljetit välähtävät (kuin valo osuisi juuri sopivassa kulmassa).
		float tw = step(0.93, h2.x) * pow(max(sin(TIME * (2.0 + 3.0 * h.y) + h.x * 40.0), 0.0), 24.0);
		EMISSION = vari.rgb * tw * seq * 1.2 * valke;
	}
}
