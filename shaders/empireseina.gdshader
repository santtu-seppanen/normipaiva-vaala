shader_type spatial;
render_mode diffuse_burley;
// Empiresalin seinä 1830-luvulta (kartanosali.gd): liimamaalattu kenttä, meanderinauha rintalistan yllä, sabluunalla maalattu
// köynnösboordi kattolistan alla ja öljymaalattu peilipaneeli lattiasta paneeli_y:hyn. Kuvio jatkuu palasta toiseen samoin kuin
// K.tapetissa (ofs = palan paikka huoneessa). Ylöspäin osoittava pinta (seinän leikkaus yläkameralle) on tumma.
uniform vec4 pohja : source_color = vec4(0.78, 0.71, 0.53, 1.0);
uniform vec4 boordi : source_color = vec4(0.38, 0.44, 0.33, 1.0);
uniform vec4 boordi2 : source_color = vec4(0.56, 0.36, 0.25, 1.0);
uniform vec4 paneeli : source_color = vec4(0.8, 0.8, 0.75, 1.0);
uniform vec4 leikkaus : source_color = vec4(0.16, 0.13, 0.11, 1.0);
uniform float paneeli_y = 0.9;
uniform float korkeus = 3.6;
uniform float likaa = 0.15;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;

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

void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}

// Meanderi (kreikkalainen avain): 6 x 5 ruudun toistuva kuvio, bitti = sarake.
bool meanderi(int rivi, int sarake) {
	int rivit[5] = { 63, 1, 29, 17, 31 };
	return ((rivit[rivi] >> sarake) & 1) == 1;
}

void fragment() {
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
	float y = uv.y;
	vec3 col;
	float rough = 0.95;
	if (ln.y > 0.5) {
		col = leikkaus.rgb;
	} else if (y < paneeli_y) {
		// Peilipaneeli: kehyspuut ja viistereunainen peili. Viisteen sävy kertoo kaltevuuden (valo ylhäältä vasemmalta).
		float lev = 1.15;
		float fx = fract(uv.x / lev) * lev;
		float dx = min(fx, lev - fx) - 0.065;
		float ala = y - 0.24;
		float yla = paneeli_y - 0.1 - y;
		float dy = min(ala, yla);
		float d = min(dx, dy);
		col = paneeli.rgb * (0.96 + 0.06 * vn(uv * vec2(3.0, 16.0)));
		if (d > 0.0 && d < 0.035) {
			float s = dx < dy ? (fx < lev * 0.5 ? 0.86 : 1.06) : (ala < yla ? 1.08 : 0.84);
			col *= s;
		}
		col *= mix(0.66, 1.0, smoothstep(0.0, 0.005, abs(d)));
		col *= mix(0.8, 1.0, smoothstep(0.0, 0.004, abs(d - 0.035)));
		col *= mix(1.0 - likaa * 0.5, 1.0, smoothstep(0.0, 0.3, y));
		rough = 0.5;
	} else {
		// Liimamaali: pilvinen, himmeä pinta ja siveltimen pystyvedot.
		col = pohja.rgb * (0.93 + 0.08 * vn(uv * 2.3) + 0.04 * vn(vec2(uv.x * 46.0, uv.y * 2.0)));
		col *= 1.0 - likaa * 0.3 * smoothstep(0.55, 0.9, vn(uv * 1.1 + 7.0));
		// Meanderinauha kahden viivan välissä rintalistan yläpuolella.
		float my = (y - (paneeli_y + 0.15)) / 0.02;
		if (my >= 0.0 && my < 5.0 && meanderi(int(floor(my)), int(floor(mod(uv.x / 0.02, 6.0))))) {
			col = mix(col, boordi2.rgb, 0.85);
		}
		float v = min(abs(y - (paneeli_y + 0.11)), abs(y - (paneeli_y + 0.29)));
		col = mix(col, boordi.rgb, (1.0 - smoothstep(0.004, 0.006, v)) * 0.85);
		// Köynnösboordi: lehtiköynnös roikkuu ruusukkeesta ruusukkeeseen, ruusukkeista nauhat.
		float f0 = korkeus - 0.62;
		float f1 = korkeus - 0.2;
		if (y > f0 && y < f1) {
			col = mix(col, vec3(1.0), 0.08);
			float cw = 0.62;
			float u = fract(uv.x / cw);
			float s = u * 2.0 - 1.0;
			float top = f1 - 0.09;
			float yc = top - 0.2 * (1.0 - s * s);
			float paks = (0.014 + 0.022 * (1.0 - s * s)) * (0.72 + 0.4 * abs(sin(u * 44.0)));
			col = mix(col, boordi.rgb, (1.0 - smoothstep(paks - 0.004, paks, abs(y - yc))) * 0.9);
			col = mix(col, boordi.rgb * 0.7, (1.0 - smoothstep(0.002, 0.004, abs(y - yc))) * 0.6);
			vec2 q = vec2((fract(uv.x / cw + 0.5) - 0.5) * cw, y - top);
			float nauha = (1.0 - smoothstep(0.004, 0.006, abs(abs(q.x) - 0.012 - (top - y) * 0.16))) * step(y, top - 0.03) * step(top - 0.2, y);
			col = mix(col, boordi2.rgb, nauha * 0.85);
			float rr = length(q);
			float ruusu = 1.0 - smoothstep(0.036, 0.04, rr / (0.75 + 0.25 * cos(atan(q.y, q.x) * 8.0)));
			col = mix(col, boordi2.rgb, ruusu * 0.9);
			col = mix(col, pohja.rgb * 1.08, 1.0 - smoothstep(0.009, 0.012, rr));
		}
		v = min(abs(y - f0), abs(y - f1));
		col = mix(col, boordi2.rgb, (1.0 - smoothstep(0.006, 0.008, v)) * 0.85);
		col = mix(col, boordi.rgb, (1.0 - smoothstep(0.002, 0.004, abs(y - f0 + 0.03))) * 0.8);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
