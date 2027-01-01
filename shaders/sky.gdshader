shader_type sky;
// Taivas: liukuväri, aurinko, kumpupilvet ja ohut yläpilvi. Pilvet ovat valmiista kohinakuvasta (9 kuvahakua; ennen 10 oktaavia
// laskettua kohinaa eli 40 sinilauseketta pikselille). Pilven valoisa puoli on auringon puolella. Ei TIME-muuttujaa: se laskisi
// taivaan heijastukset uudelleen joka ruudussa.

uniform vec3 top_color : source_color = vec3(0.22, 0.42, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.8, 0.85, 0.9);
uniform vec3 ground_color : source_color = vec3(0.42, 0.48, 0.42);
uniform float cloud_coverage = 0.5;
uniform vec3 cloud_light : source_color = vec3(1.0, 1.0, 1.0);  // vuorokausirytmi: illalla ja yöllä tummempi
uniform float rusko = 0.0;  // ilta- ja aamurusko auringon puolella 0..1 (horizon_color on silloin ilman ruskoa)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float kohina(vec2 p, float taso) {
	return textureLod(noise_tex, p, taso).r;
}

// Kumpupilven paksuus: iso muoto ja sen reunoja rikkovat pienemmät kerrokset.
float pilvi(vec2 p, float taso) {
	return kohina(p * 0.055, taso) * 0.62 + kohina(p * 0.17 + 0.31, taso) * 0.24 + kohina(p * 0.47 + 0.73, taso) * 0.14;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 aur = LIGHT0_DIRECTION;
	// Matala aurinko värjää taivaanrannan vain omalla puolellaan; vastapuoli on viileän sinertävä.
	vec2 dv = normalize(d.xz + vec2(1e-4, 0.0));
	float puoli = dot(dv, normalize(aur.xz + vec2(1e-4, 0.0))) * 0.5 + 0.5;
	float valmis = clamp((horizon_color.r - horizon_color.b) * 3.0, 0.0, 1.0);  // horizon_color on jo oranssi (minipelit)
	vec3 viilea = mix(vec3(dot(horizon_color, vec3(0.3, 0.45, 0.25))) * vec3(0.82, 0.92, 1.1), top_color, 0.25);
	vec3 ranta = mix(horizon_color, viilea, valmis * (1.0 - puoli * puoli * puoli) * 0.9);
	// Rusko: aivan rannassa oranssi, ylempänä vaaleankeltainen, sitten taivaan sininen.
	vec3 hehku = mix(vec3(0.98, 0.56, 0.30), vec3(0.96, 0.82, 0.58), smoothstep(0.0, 0.16, h));
	ranta = mix(ranta, hehku, rusko * mix(0.12, 1.0, puoli * puoli * puoli) * (1.0 - smoothstep(0.05, 0.5, h)));
	vec3 col = mix(ranta, top_color, pow(clamp(h, 0.0, 1.0), 0.55));
	if (h < 0.0) {
		col = mix(ranta, ground_color, clamp(-h * 4.0, 0.0, 1.0));
	}
	float sd = max(dot(d, aur), 0.0);
	col += LIGHT0_COLOR * (pow(sd, 900.0) * 10.0 + pow(sd, 10.0) * 0.18);
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.12) * 1.3;
		float taso = clamp(-log2(h + 0.12) * 1.1, 0.0, 3.5);
		// Yläpilvi: harvoja venyneitä kuituja, vain poutasäällä.
		float kuitu = smoothstep(0.5, 0.85, kohina(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * vec2(0.045, 0.085) + 0.17, taso)) * smoothstep(0.35, 0.75, kohina(uv.yx * vec2(0.21, 0.12), taso));
		col = mix(col, cloud_light * 0.96, kuitu * 0.28 * smoothstep(0.02, 0.3, h) * (1.0 - smoothstep(0.6, 0.95, cloud_coverage)));
		float c = pilvi(uv, taso);
		float raja = mix(0.88, 0.16, cloud_coverage);
		float umpi = smoothstep(0.7, 1.0, cloud_coverage);  // sadepilvi: tasaisempi ja harmaampi
		float peitto = smoothstep(raja, raja + 0.10, c);
		if (peitto > 0.0) {
			// Paksuus kohti aurinkoa: ohenee = valoisa reuna, paksunee = varjopuoli.
			float c2 = pilvi(uv + normalize(aur.xz + vec2(1e-4, 0.0)) * 0.9, taso + 0.5);
			float paksu = smoothstep(raja, raja + 0.34, c);
			float valo = clamp(0.62 + (c - c2) * 3.2 - paksu * 0.42, 0.0, 1.0);
			vec3 ccol = mix(mix(vec3(0.60, 0.65, 0.74), vec3(0.72, 0.74, 0.77), umpi), vec3(1.0, 0.985, 0.96), mix(valo, 0.25 + valo * 0.4, umpi)) * cloud_light;
			ccol += LIGHT0_COLOR * pow(sd, 6.0) * 0.3 * (1.0 - paksu * 0.6);
			col = mix(col, ccol, peitto * (0.80 + 0.20 * paksu) * smoothstep(0.0, 0.16, h));
		}
	}
	COLOR = col;
}
