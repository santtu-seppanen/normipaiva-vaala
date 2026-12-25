shader_type spatial;
// Öljyvärimaalaus 1800-luvulta (kartanosali.gd): aihe lasketaan funktiossa ja maalataan siveltimenvedoiksi samoin kuin taidemuseon
// tauluissa (maalaus.gdshader). aihe 0: muotokuva (seed > 5: rouva pitsimyssyssä, muuten herra), 1: maisema (virta, luoto ja
// rauniolinna, etualalla koivu).
uniform float seed = 1.0;
uniform int aihe = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Rintakuva: tumma tausta, valo vasemmalta ylhäältä, kasvot kolmeneljäsosassa, valkoinen kaulaliina tai pitsikaulus.
float soikea(vec2 p, vec2 c, vec2 r, float peh) {
	return 1.0 - smoothstep(1.0 - peh, 1.0 + peh, length((p - c) / r));
}

vec3 muotokuva(vec2 uv) {
	vec2 p = (uv - 0.5) * vec2(0.78, 1.0);
	bool rouva = seed > 5.0;
	vec3 col = mix(vec3(0.22, 0.2, 0.15), vec3(0.52, 0.46, 0.33), soikea(p, vec2(0.12, -0.12), vec2(0.42, 0.5), 0.9));
	col *= 0.85 + 0.3 * noise(uv * 9.0 + seed);
	vec3 takki = rouva ? vec3(0.5, 0.12, 0.15) : vec3(0.1, 0.15, 0.32);
	float olka = soikea(p, vec2(0.0, 0.52), vec2(0.34, 0.36), 0.03);
	float valo = clamp(0.95 - p.x * 1.6, 0.55, 1.4);
	col = mix(col, takki * valo, olka);
	// Käänteet tai pääntie
	float kaanne = smoothstep(0.012, 0.0, abs(abs(p.x) - (0.035 + (p.y - 0.2) * 0.42))) * step(0.2, p.y);
	col = mix(col, takki * valo * 1.9 + 0.02, kaanne * olka * 0.8);
	vec3 iho = vec3(0.88, 0.74, 0.65);  // vaalea ja viileä: salin lämmin valo punertaa sen
	col = mix(col, iho * 0.72, soikea(p, vec2(0.0, 0.12), vec2(0.065, 0.12), 0.1));
	if (rouva) {
		float kaulus = soikea(p, vec2(0.0, 0.225), vec2(0.21, 0.075), 0.05);
		col = mix(col, vec3(0.86, 0.83, 0.76) * (0.8 + 0.25 * step(0.5, fract(atan(p.y - 0.2, p.x) * 7.0))), kaulus);
		col = mix(col, iho * 0.8, soikea(p, vec2(0.0, 0.175), vec2(0.075, 0.05), 0.12));
		col = mix(col, vec3(0.8, 0.62, 0.22), soikea(p, vec2(0.0, 0.265), vec2(0.018, 0.018), 0.2));
	} else {
		col = mix(col, vec3(0.88, 0.86, 0.8) * (0.78 + 0.3 * noise(uv * 30.0)), soikea(p, vec2(0.0, 0.165), vec2(0.085, 0.05), 0.1));
		col = mix(col, vec3(0.86, 0.84, 0.78) * (0.7 + 0.35 * step(0.5, fract(p.x * 38.0))), soikea(p, vec2(0.0, 0.25), vec2(0.045, 0.1), 0.12));
	}
	// Hiukset ja kasvot: varjo oikealla, posken puna, silmät, nenän varjo ja suu.
	vec3 tukka = rouva ? vec3(0.36, 0.22, 0.12) : vec3(0.62, 0.6, 0.56);
	col = mix(col, tukka * valo, soikea(p, vec2(0.0, -0.075), vec2(0.142, 0.16), 0.05));
	if (rouva) {
		col = mix(col, vec3(0.88, 0.86, 0.8) * valo * 0.95, soikea(p, vec2(0.0, -0.16), vec2(0.15, 0.09), 0.06));
	} else {
		col = mix(col, tukka * valo, soikea(p, vec2(-0.115, 0.01), vec2(0.03, 0.07), 0.15));
		col = mix(col, tukka * valo * 0.7, soikea(p, vec2(0.115, 0.01), vec2(0.03, 0.07), 0.15));
	}
	col = mix(col, iho * 0.7, soikea(p, vec2(-0.108, -0.005), vec2(0.022, 0.036), 0.15) * (rouva ? 0.0 : 1.0));
	col = mix(col, iho * 0.55, soikea(p, vec2(0.108, -0.005), vec2(0.02, 0.036), 0.15) * (rouva ? 0.0 : 1.0));
	float kasvo = soikea(p, vec2(-0.004, -0.02), vec2(0.108, 0.142), 0.05);
	vec3 k = iho * clamp(1.08 - p.x * 2.2, 0.7, 1.2);
	k = mix(k, vec3(0.78, 0.36, 0.27), (soikea(p, vec2(-0.06, 0.03), vec2(0.035, 0.028), 0.7) + soikea(p, vec2(0.055, 0.03), vec2(0.03, 0.028), 0.7)) * 0.4);
	for (int i = 0; i < 2; i++) {
		vec2 c = vec2(i == 0 ? -0.045 : 0.04, -0.03);
		k = mix(k, iho * 0.55, soikea(p, c + vec2(0.0, -0.004), vec2(0.03, 0.017), 0.4) * 0.7);
		k = mix(k, vec3(0.8, 0.76, 0.7), soikea(p, c, vec2(0.018, 0.008), 0.2));
		k = mix(k, vec3(0.08, 0.06, 0.05), soikea(p, c, vec2(0.0075, 0.0085), 0.2));
		k = mix(k, tukka * 0.8, soikea(p, c + vec2(0.0, -0.026), vec2(0.028, 0.006), 0.4) * 0.8);
	}
	k = mix(k, iho * 0.62, soikea(p, vec2(0.013, 0.012), vec2(0.009, 0.035), 0.5) * 0.7);
	k = mix(k, iho * 0.5, soikea(p, vec2(0.0, 0.04), vec2(0.02, 0.006), 0.4) * 0.7);
	k = mix(k, vec3(0.58, 0.22, 0.17), soikea(p, vec2(-0.002, 0.071), vec2(0.03, 0.0075), 0.3) * 0.9);
	k = mix(k, iho * 0.6, soikea(p, vec2(0.0, 0.088), vec2(0.022, 0.005), 0.5) * 0.5);
	return mix(col, k, kasvo);
}

// Maisema: iltapäivän taivas, vaarat, virta ja rauniolinna luodollaan, etualalla ranta ja koivu. y kasvaa ylöspäin.
vec3 maisema(vec2 uv) {
	float x = uv.x;
	float y = 1.0 - uv.y;
	vec3 col = mix(vec3(0.86, 0.72, 0.48), vec3(0.34, 0.45, 0.6), smoothstep(0.45, 1.0, y));
	col = mix(col, vec3(0.92, 0.87, 0.76), smoothstep(0.5, 0.8, noise(vec2(x * 3.0 + seed, y * 9.0))) * 0.65 * step(0.52, y));
	col = mix(col, vec3(0.3, 0.38, 0.42), step(y, 0.5 + 0.07 * noise(vec2(x * 3.0 + seed, 1.0))));
	col = mix(col, vec3(0.14, 0.2, 0.13), step(y, 0.44 + 0.04 * noise(vec2(x * 14.0, 2.0))));
	if (y < 0.4) {
		col = mix(vec3(0.2, 0.27, 0.3), vec3(0.55, 0.56, 0.5), smoothstep(0.05, 0.4, y));
		col += 0.12 * step(0.62, noise(vec2(x * 8.0, y * 70.0)));
	}
	col = mix(col, vec3(0.2, 0.22, 0.14), soikea(vec2(x, y), vec2(0.6, 0.38), vec2(0.27, 0.035), 0.1));
	float harja = 0.47 + 0.035 * step(0.5, fract(x * 9.0)) + 0.06 * step(abs(x - 0.5), 0.035);
	float muuri = step(abs(x - 0.6), 0.17) * step(0.39, y) * step(y, harja);
	col = mix(col, vec3(0.52, 0.46, 0.38) * (0.75 + 0.35 * noise(uv * 40.0)), muuri);
	col = mix(col, vec3(0.16, 0.19, 0.1), step(y, 0.1 + 0.05 * noise(vec2(x * 6.0, 7.0))));
	float runko = step(abs(x - 0.14 - (y - 0.1) * 0.06), 0.012) * step(0.08, y) * step(y, 0.8);
	col = mix(col, vec3(0.85, 0.83, 0.76), runko);
	float latvus = soikea(vec2(x, y), vec2(0.17, 0.78), vec2(0.16, 0.17), 0.35) * step(0.4, noise(uv * 22.0 + 3.0));
	return mix(col, vec3(0.25, 0.33, 0.14), latvus);
}

vec3 aihe_vari(vec2 uv) {
	if (aihe == 1) {
		return maisema(uv);
	}
	return muotokuva(uv);
}

// Yksi vetokerros: jokaisessa ruudussa yksi veto, jonka väri tulee vedon keskeltä. rgb = väri, a = maalin paksuus.
void vedot(vec2 uv, vec2 tiheys, float siemen, inout vec4 maali) {
	vec2 g = uv * tiheys;
	vec2 i0 = floor(g);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 i = i0 + vec2(float(x), float(y));
			float h = hash(i + siemen);
			vec2 c = i + 0.5 + 0.7 * (vec2(h, hash(i.yx + siemen + 7.0)) - 0.5);
			float kulma = (noise(c * 0.23 + siemen) - 0.5) * 1.3;
			vec2 d = g - c;
			d = vec2(d.x * cos(kulma) + d.y * sin(kulma), -d.x * sin(kulma) + d.y * cos(kulma));
			float harjakset = noise(vec2(d.x * 1.3 + h * 40.0, d.y * 13.0 + h * 90.0));
			float peitto = 1.0 - smoothstep(0.7, 0.95, length(d * vec2(0.85, 1.55)) + 0.45 * (harjakset - 0.5));
			if (peitto > 0.01) {
				vec3 v = aihe_vari(clamp(c / tiheys, 0.0, 1.0));
				v *= 0.93 + 0.14 * h;
				maali = mix(maali, vec4(v, 0.35 + 0.65 * harjakset), peitto);
			}
		}
	}
}

void fragment() {
	vec4 maali = vec4(aihe_vari(UV), 0.3);
	vedot(UV, vec2(26.0, 30.0), 1.7 + seed, maali);
	vedot(UV, vec2(52.0, 58.0), 5.3 + seed, maali);
	float lahella = 1.0 - smoothstep(3.0, 7.0, -VERTEX.z);
	vec2 dk = vec2(dFdx(maali.a), dFdy(maali.a));
	NORMAL = normalize(NORMAL - vec3(dk.x, -dk.y, 0.0) * 0.55 * lahella);
	float kangas = 0.97 + 0.03 * sin(UV.x * 900.0) * sin(UV.y * 700.0) * lahella;
	vec3 lin = pow(maali.rgb * kangas, vec3(2.2));
	ALBEDO = lin * 0.75;
	EMISSION = lin * 0.38;  // taulun oma valo: aihe erottuu myös hämärällä seinällä
	ROUGHNESS = 0.42;
	SPECULAR = 0.35;
}
