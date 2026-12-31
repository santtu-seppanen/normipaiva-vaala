shader_type spatial;
render_mode cull_disabled;
// Maanpinta: kaksi väriä sekoitettuna maailmankoordinaattien kohinalla ja päällä valokuvan yksityiskohdat pinnan lajin mukaan.
// laji: 0 nurmi, 1 sora ja hiekka, 2 asfaltti, 3 betoni, -1 ei kuvaa (kangas, pienoismallit). build.gd shader_mat päättelee lajin väreistä,
// jos sitä ei anneta.

uniform vec3 color_a : source_color = vec3(0.35, 0.5, 0.22);
uniform vec3 color_b : source_color = vec3(0.5, 0.62, 0.3);
uniform float scale = 0.02;
uniform float fine_scale = 0.35;
uniform float stripes = 0.0;
uniform float stripe_angle = 0.0;
uniform float roughness_v = 0.95;
uniform float bump = 0.4;
uniform float laji = -1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D kuva : filter_linear_mipmap_anisotropic, repeat_enable;  // lajin kuva: maa_nurmi, maa_sora tai pinnat
uniform sampler2D maa_normaali : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Kuopan kaltevuus enintään noin 20 astetta OpenGL:llä (selain), jossa auringosta poispäin kääntyvä pinta on lähes musta:
// muuten nurmella on matalassa auringossa mustia laikkuja. Työpöydällä arvo on ennallaan.
vec2 loivaksi(vec2 g) {
	return OUTPUT_IS_SRGB ? g / sqrt(1.0 + dot(g, g) / 0.1225) : g;
}

// Kerroin (1 = ei muutosta) värin avaruuteen: OpenGL ottaa värin sRGB:nä.
vec3 avaruuteen(vec3 k) {
	return OUTPUT_IS_SRGB ? pow(max(k, vec3(0.0)), vec3(1.0 / 2.2)) : k;
}

void fragment() {
	vec2 p = wpos.xz;
	float m = texture(noise_tex, p * scale).r;
	vec2 g = vec2(0.0);
	vec3 yks = vec3(1.0);
	float f = 0.5;
	float n;
	float karheus = roughness_v;
	vec3 nw = wnorm;
	if (laji < -0.5) {
		n = texture(noise_tex, p * scale * 0.15).r;
		f = texture(noise_tex, p * fine_scale).r;
		float e = 0.4;
		float fx = texture(noise_tex, (p + vec2(e, 0.0)) * fine_scale).r - f;
		float fz = texture(noise_tex, (p + vec2(0.0, e)) * fine_scale).r - f;
		g = loivaksi(vec2(fx, fz) * bump * 6.0);
	} else if (laji < 1.5) {
		// Nurmi ja sora: samat kuvat kuin maastossa (maa.gdshaderinc). Kuvahakuja 4 (ennen 5).
		n = texture(noise_tex, p * scale * 0.15).r;
		yks = texture(kuva, p * 0.42).rgb * 2.0;
		vec4 k = texture(maa_normaali, p * 0.42) * 2.0 - 1.0;
		g = (laji < 0.5 ? k.rg : k.ba * 0.7) * vec2(1.0, -1.0) * min(bump, 1.0);
		f = yks.g * 0.5;
	} else {
		// Asfaltti ja betoni: kiviaines kuvasta, pystypinnat (reunakivi, muuri) omassa tasossaan. Kuvahakuja 3.
		vec2 q = p;
		vec3 an = abs(wnorm);
		if (an.y < 0.6) {
			q = an.x > an.z ? wpos.zy : wpos.xy;
		}
		n = texture(noise_tex, q * scale * 0.15).r;
		vec4 k = texture(kuva, q * 0.62);
		float r = laji < 2.5 ? k.b : k.g;
		yks = vec3(mix(1.0, r * 2.0, laji < 2.5 ? 0.75 : 0.9));
		if (laji < 2.5) {
			// Kulunut asfaltti: kohinan tasa-arvokäyrä on kapea halkeama, laaja vaihtelu tekee paikat ja kuluneet ajourat.
			float l = abs(m - 0.47);
			float lev = max(fwidth(m), 0.00001);
			float halki = (1.0 - smoothstep(0.0012, 0.0012 + lev * 1.2, l)) * min(1.0, 0.0030 / lev) * smoothstep(0.50, 0.62, n);
			yks *= 1.0 - 0.55 * halki;
			karheus = mix(roughness_v, roughness_v - 0.12, smoothstep(0.4, 0.7, n));
		}
		// Rakeen muoto valoon ruudun suunnassa: ei lisälukuja kuvasta.
		float kork = r * 0.004 * smoothstep(9.0, 2.0, -VERTEX.z);
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 nn = normalize((VIEW_MATRIX * vec4(wnorm, 0.0)).xyz);
		vec3 r1 = cross(dy, nn);
		vec3 r2 = cross(nn, dx);
		float det = dot(dx, r1);
		vec3 gr = sign(det) * (dFdx(kork) * r1 + dFdy(kork) * r2);
		nw = (INV_VIEW_MATRIX * vec4(normalize(abs(det) * nn - gr), 0.0)).xyz;
	}
	float t = clamp(n * 0.6 + m * 0.4 + (f - 0.5) * 0.3, 0.0, 1.0);
	vec3 col = mix(color_a, color_b, smoothstep(0.2, 0.8, t)) * avaruuteen(yks);
	if (stripes > 0.0) {
		vec2 dir = vec2(cos(stripe_angle), sin(stripe_angle));
		col *= 0.88 + 0.12 * sin(dot(p, dir) * stripes);
	}
	ALBEDO = col;
	ROUGHNESS = karheus;
	nw = normalize(nw + vec3(-g.x, 0.0, -g.y));  // rinteen normaali + kuoppaisuus
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
